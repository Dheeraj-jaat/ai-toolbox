#!/usr/bin/env node
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const repo = path.resolve(__dirname, '../ai-tools/repos/librechat');
const envPath = path.join(repo, '.env');

if (!fs.existsSync(path.join(repo, 'docker-compose.yml'))) {
  throw new Error('LibreChat repository is missing.');
}
if (!fs.existsSync(envPath)) {
  const value = (bytes) => crypto.randomBytes(bytes).toString('hex');
  const content = [
    'HOST=localhost',
    'PORT=3080',
    'DOMAIN_CLIENT=http://localhost:3080',
    'DOMAIN_SERVER=http://localhost:3080',
    `UID=${process.getuid?.() ?? 1000}`,
    `GID=${process.getgid?.() ?? 1000}`,
    `MEILI_MASTER_KEY=${value(32)}`,
    `CREDS_KEY=${value(32)}`,
    `CREDS_IV=${value(16)}`,
    `JWT_SECRET=${value(32)}`,
    `ADMIN_PANEL_SESSION_SECRET=${value(32)}`,
    'ALLOW_REGISTRATION=true',
    'ALLOW_EMAIL_LOGIN=true',
    'ALLOW_SOCIAL_LOGIN=false',
    '',
  ].join('\n');
  fs.writeFileSync(envPath, content, { mode: 0o600 });
  console.log('Created a local LibreChat .env with generated secrets.');
} else {
  console.log('LibreChat .env already exists; preserving it.');
}
