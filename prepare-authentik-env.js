#!/usr/bin/env node
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const repoDir = path.resolve(__dirname, '../ai-tools/repos/authentik');
const envPath = path.join(repoDir, '.toolbox.env');

if (!fs.existsSync(path.join(repoDir, '.git'))) {
  throw new Error('Authentik source checkout is missing.');
}

if (!fs.existsSync(envPath)) {
  fs.writeFileSync(envPath, [
    'PG_DB=authentik',
    'PG_USER=authentik',
    `PG_PASS=${crypto.randomBytes(32).toString('base64url')}`,
    `AUTHENTIK_SECRET_KEY=${crypto.randomBytes(48).toString('base64url')}`,
    'COMPOSE_PORT_HTTP=9002',
    '',
  ].join('\n'), { mode: 0o600 });
  console.log('Created Authentik local configuration with generated secrets.');
} else {
  console.log('Authentik local configuration already exists; preserving it.');
}
