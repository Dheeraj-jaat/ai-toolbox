#!/usr/bin/env node
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const repoDir = path.resolve(__dirname, '../ai-tools/repos/langflow');
const envPath = path.join(repoDir, '.toolbox.env');
const credentialsPath = path.resolve(__dirname, '../ai-tools/runtime/langflow-credentials.txt');

if (!fs.existsSync(path.join(repoDir, '.git'))) {
  throw new Error('Langflow source checkout is missing.');
}

if (!fs.existsSync(envPath)) {
  const password = crypto.randomBytes(24).toString('base64url');
  const secret = crypto.randomBytes(32).toString('base64url');
  fs.mkdirSync(path.dirname(credentialsPath), { recursive: true, mode: 0o700 });
  fs.writeFileSync(envPath, [
    'LANGFLOW_SUPERUSER=toolbox-admin',
    `LANGFLOW_SUPERUSER_PASSWORD=${password}`,
    `LANGFLOW_SECRET_KEY=${secret}`,
    'LANGFLOW_CONFIG_DIR=/var/lib/langflow',
    '',
  ].join('\n'), { mode: 0o600 });
  fs.writeFileSync(credentialsPath, [
    'Langflow local administrator credentials',
    'URL: http://127.0.0.1:7860/',
    'Username: toolbox-admin',
    `Password: ${password}`,
    '',
  ].join('\n'), { mode: 0o600 });
  console.log('Created Langflow local configuration and credentials file.');
} else {
  console.log('Langflow local configuration already exists; preserving it.');
}
