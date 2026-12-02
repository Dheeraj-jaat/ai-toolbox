#!/usr/bin/env node
const express = require('express');
const { spawn } = require('child_process');
const fs = require('fs');
const path = require('path');
const cors = require('cors');
const { WebSocketServer } = require('ws');
const { getTool, tools, REPOS_DIR } = require('./tool-registry');

const app = express();
const port = Number(process.env.PORT || 5000);
const host = process.env.HOST || '127.0.0.1';
const activeProcesses = new Map();
const clients = new Set();
app.use(cors());
app.use(express.json({ limit: '16kb' }));
app.use('/vendor', express.static(path.join(__dirname, 'node_modules')));
app.use(express.static(__dirname));

function send(ws, message) { if (ws.readyState === ws.OPEN) ws.send(JSON.stringify(message)); }
function emit(tool, message) { clients.forEach((ws) => send(ws, { tool, ...message })); }
function publicTool(tool) { const { command, repoUrl, directory, ...safe } = tool; return safe; }
function launch(tool) {
  const running = activeProcesses.get(tool.slug);
  if (running) return running;
  const child = spawn('zsh', [path.join(__dirname, 'smart-launcher.sh'), tool.slug], { cwd: __dirname, env: { ...process.env, AI_TOOLBOX_REPOS_DIR: REPOS_DIR }, stdio: ['ignore', 'pipe', 'pipe'], detached: true });
  activeProcesses.set(tool.slug, child);
  const consume = (chunk, stream) => chunk.toString().split(/\r?\n/).filter(Boolean).forEach((line) => {
    if (line.startsWith('EVENT_JSON:')) { try { emit(tool.slug, JSON.parse(line.slice(11))); return; } catch {} }
    emit(tool.slug, { type: 'log', stream, message: line });
  });
  child.stdout.on('data', (data) => consume(data, 'stdout'));
  child.stderr.on('data', (data) => consume(data, 'stderr'));
  child.on('error', (error) => emit(tool.slug, { type: 'error', message: error.message }));
  child.on('close', (code, signal) => { activeProcesses.delete(tool.slug); emit(tool.slug, { type: code === 0 ? 'complete' : 'failed', code, signal, message: code === 0 ? 'Launcher finished.' : 'Launcher stopped before readiness.' }); });
  return child;
}

app.get('/api/tools', (_req, res) => res.json(Object.entries(tools).map(([slug, tool]) => publicTool({ slug, ...tool }))));
app.get('/api/tools/status', (_req, res) => res.json({ running: [...activeProcesses.keys()], count: activeProcesses.size }));
function startTool(req, res) {
  const tool = getTool(req.body?.tool);
  if (!tool) return res.status(404).json({ error: 'Unknown tool. Select a listed tool.' });
  const existing = activeProcesses.get(tool.slug);
  if (existing) return res.json({ status: 'already_running', pid: existing.pid, tool: publicTool(tool) });
  const child = launch(tool);
  return res.status(202).json({ status: 'starting', pid: child.pid, tool: publicTool(tool) });
}
app.post('/api/launch-tool', startTool);
app.post('/api/launch-repo', startTool);
app.post('/api/stop-tool', (req, res) => {
  const child = activeProcesses.get(req.body?.tool);
  if (!child) return res.status(404).json({ error: 'Tool is not running.' });
  try { process.kill(-child.pid, 'SIGTERM'); } catch { child.kill('SIGTERM'); }
  return res.json({ status: 'stopping' });
});
app.post('/api/configure-env', (req, res) => {
  const tool = getTool(req.body?.tool); const values = req.body?.values;
  if (!tool || tool.type !== 'github_repo') return res.status(404).json({ error: 'Unknown repository tool.' });
  if (!values || typeof values !== 'object' || Array.isArray(values)) return res.status(400).json({ error: 'values must be an object.' });
  const entries = Object.entries(values);
  if (!entries.length || entries.some(([key, value]) => !/^[A-Za-z_][A-Za-z0-9_]*$/.test(key) || typeof value !== 'string' || /[\r\n]/.test(value))) return res.status(400).json({ error: 'Invalid environment variable name or value.' });
  const envPath = path.join(REPOS_DIR, tool.directory, '.env');
  if (!fs.existsSync(path.dirname(envPath))) return res.status(409).json({ error: 'Clone the repository before configuring it.' });
  let next = fs.existsSync(envPath) ? fs.readFileSync(envPath, 'utf8') : '';
  for (const [key, value] of entries) {
    const escaped = key.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); const line = `${key}=${value.replace(/\\/g, '\\\\').replace(/"/g, '\\"')}`;
    next = new RegExp(`^${escaped}=.*$`, 'm').test(next) ? next.replace(new RegExp(`^${escaped}=.*$`, 'm'), line) : `${next}${next && !next.endsWith('\n') ? '\n' : ''}${line}\n`;
  }
  fs.writeFileSync(envPath, next, { mode: 0o600 });
  emit(tool.slug, { type: 'configured', message: 'Environment saved locally. Secret values were not logged.' });
  return res.status(204).end();
});
app.get('/health', (_req, res) => res.json({ status: 'ok', activeTools: activeProcesses.size }));
app.use((_req, res) => res.status(404).json({ error: 'Endpoint not found' }));

const server = app.listen(port, host, () => console.log(`AI Toolbox running at http://${host}:${port}`));
const wss = new WebSocketServer({ server, path: '/ws' });
wss.on('connection', (ws) => { clients.add(ws); send(ws, { type: 'connected', running: [...activeProcesses.keys()] }); ws.on('close', () => clients.delete(ws)); });
function shutdown() { activeProcesses.forEach((child) => { try { process.kill(-child.pid, 'SIGTERM'); } catch { child.kill('SIGTERM'); } }); server.close(() => process.exit(0)); }
process.on('SIGINT', shutdown); process.on('SIGTERM', shutdown);
