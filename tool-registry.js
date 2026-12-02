const path = require('path');

const REPOS_DIR = path.resolve(__dirname, '../ai-tools/repos');

// Only tools that have passed a local build, start, health, and stop check
// belong here. Values never come from browser requests.
const tools = {
  pocketbase: {
    name: 'PocketBase',
    category: 'backend',
    description: 'Verified local backend with an admin dashboard.',
    type: 'local_service',
    directory: 'pocketbase',
    url: 'http://127.0.0.1:8090/_/',
    healthUrl: 'http://127.0.0.1:8090/api/health',
  },
  librechat: {
    name: 'LibreChat',
    category: 'ai',
    description: 'Verified self-hosted AI chat workspace running locally.',
    type: 'local_service',
    directory: 'librechat',
    url: 'http://127.0.0.1:3080/',
    healthUrl: 'http://127.0.0.1:3080/',
  },
  langflow: {
    name: 'Langflow',
    category: 'ai',
    description: 'Verified visual builder for local AI workflows and agents.',
    type: 'local_service',
    directory: 'langflow',
    url: 'http://127.0.0.1:7860/',
    healthUrl: 'http://127.0.0.1:7860/',
  },
  uptime_kuma: {
    name: 'Uptime Kuma',
    category: 'devops',
    description: 'Verified local uptime monitoring and status dashboard.',
    type: 'local_service',
    directory: 'uptime-kuma',
    url: 'http://127.0.0.1:3001/',
    healthUrl: 'http://127.0.0.1:3001/',
  },
  n8n: {
    name: 'n8n',
    category: 'utilities',
    description: 'Verified local workflow automation with persistent encrypted settings.',
    type: 'local_service',
    directory: 'n8n',
    url: 'http://127.0.0.1:5678/',
    healthUrl: 'http://127.0.0.1:5678/',
  },
  minio: {
    name: 'MinIO',
    category: 'backend',
    description: 'Verified local S3-compatible object storage with a web console.',
    type: 'local_service',
    directory: 'minio',
    url: 'http://127.0.0.1:9001/',
    healthUrl: 'http://127.0.0.1:9000/minio/health/live',
  },
  gitea: {
    name: 'Gitea',
    category: 'utilities',
    description: 'Verified local Git hosting, issue tracking, and project workspace.',
    type: 'local_service',
    directory: 'gitea',
    url: 'http://127.0.0.1:3002/',
    healthUrl: 'http://127.0.0.1:3002/',
  },
  stirling_pdf: {
    name: 'Stirling PDF',
    category: 'utilities',
    description: 'Verified private PDF conversion, editing, and document utility suite.',
    type: 'local_service',
    directory: 'stirling-pdf',
    url: 'http://127.0.0.1:8081/',
    healthUrl: 'http://127.0.0.1:8081/',
  },
  anythingllm: {
    name: 'AnythingLLM',
    category: 'ai',
    description: 'Verified local document chat and knowledge workspace.',
    type: 'local_service',
    directory: 'anything-llm',
    url: 'http://127.0.0.1:3003/',
    healthUrl: 'http://127.0.0.1:3003/',
  },
  authentik: {
    name: 'Authentik',
    category: 'security',
    description: 'Verified localhost-only identity and single sign-on service.',
    type: 'local_service',
    directory: 'authentik',
    url: 'http://127.0.0.1:9002/',
    healthUrl: 'http://127.0.0.1:9002/',
  },
  searxng: {
    name: 'SearXNG',
    category: 'utilities',
    description: 'Verified private metasearch engine with no tracking profile.',
    type: 'local_service',
    directory: 'searxng',
    url: 'http://127.0.0.1:8888/',
    healthUrl: 'http://127.0.0.1:8888/',
  },
  zaproxy: {
    name: 'OWASP ZAP',
    category: 'security',
    description: 'Verified localhost-only defensive web testing workspace for authorized targets.',
    type: 'local_service',
    directory: 'zaproxy',
    url: 'http://127.0.0.1:8092/zap',
    healthUrl: 'http://127.0.0.1:8092/zap',
  },
  comfyui: {
    name: 'ComfyUI',
    category: 'ai',
    description: 'Verified local image generation on Apple Silicon with an installed SD 1.5 model.',
    type: 'local_service',
    directory: 'comfyui',
    url: 'http://127.0.0.1:8188/',
    healthUrl: 'http://127.0.0.1:8188/system_stats',
  },
  kokoro: {
    name: 'Kokoro Voice',
    category: 'ai',
    description: 'Verified private text-to-speech studio accelerated by Apple Silicon.',
    type: 'local_service',
    directory: 'kokoro-fastapi',
    url: 'http://127.0.0.1:8880/web',
    healthUrl: 'http://127.0.0.1:8880/v1/audio/voices',
  },
  spiderfoot: {
    name: 'SpiderFoot',
    category: 'security',
    description: 'Verified local OSINT automation for authorized investigations and attack-surface review.',
    type: 'local_service',
    directory: 'spiderfoot',
    url: 'http://127.0.0.1:5001/',
    healthUrl: 'http://127.0.0.1:5001/',
  },
};

function getTool(slug) {
  return Object.prototype.hasOwnProperty.call(tools, slug) ? { slug, ...tools[slug] } : null;
}

module.exports = { REPOS_DIR, tools, getTool };
