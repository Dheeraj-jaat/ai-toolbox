#!/usr/bin/env node
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const repoDir = path.resolve(__dirname, '../ai-tools/repos/minio');
const envPath = path.join(repoDir, '.toolbox.env');
const credentialsPath = path.resolve(__dirname, '../ai-tools/runtime/minio-credentials.txt');

if (!fs.existsSync(path.join(repoDir, '.git'))) {
  throw new Error('MinIO source checkout is missing.');
}

if (!fs.existsSync(envPath)) {
  const password = crypto.randomBytes(24).toString('base64url');
  fs.mkdirSync(path.dirname(credentialsPath), { recursive: true, mode: 0o700 });
  fs.writeFileSync(envPath, [
    'MINIO_ROOT_USER=toolbox-admin',
    `MINIO_ROOT_PASSWORD=${password}`,
    '',
  ].join('\n'), { mode: 0o600 });
  fs.writeFileSync(credentialsPath, [
    'MinIO local administrator credentials',
    'Console: http://127.0.0.1:9001/',
    'Username: toolbox-admin',
    `Password: ${password}`,
    '',
  ].join('\n'), { mode: 0o600 });
  console.log('Created MinIO local configuration and credentials file.');
} else {
  console.log('MinIO local configuration already exists; preserving it.');
}
