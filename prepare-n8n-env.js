#!/usr/bin/env node
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const repoDir = path.resolve(__dirname, '../ai-tools/repos/n8n');
const envPath = path.join(repoDir, '.toolbox.env');

if (!fs.existsSync(path.join(repoDir, '.git'))) {
  throw new Error('n8n source checkout is missing.');
}

if (!fs.existsSync(envPath)) {
  fs.writeFileSync(envPath, [
    'N8N_HOST=127.0.0.1',
    'N8N_PORT=5678',
    'N8N_PROTOCOL=http',
    'N8N_SECURE_COOKIE=false',
    `N8N_ENCRYPTION_KEY=${crypto.randomBytes(32).toString('hex')}`,
    '',
  ].join('\n'), { mode: 0o600 });
  console.log('Created n8n local configuration with a generated encryption key.');
} else {
  console.log('n8n local configuration already exists; preserving it.');
}
