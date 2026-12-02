# AI TOOLBOX SETUP GUIDE

> **TOP SECRET PROTOCOL** // VERIFIED LOCAL ARSENAL

## Start

```bash
cd /Users/randominhuman/Desktop/power-unleashed/ai-toolbox
npm install
npm start
```

Open [http://localhost:5000](http://localhost:5000). The comic dashboard is
driven directly by the launcher registry; it never displays a tool that has
not passed verification.

## Verified tools

The dashboard contains fifteen launchable local services. Each is bound to
`127.0.0.1` and is started on demand from its card.

| Tool | Local address | First-use note |
| --- | --- | --- |
| PocketBase | `http://127.0.0.1:8090/_/` | Create an admin in the PocketBase UI. |
| LibreChat | `http://127.0.0.1:3080/` | Register locally; connect a model provider when ready. |
| Langflow | `http://127.0.0.1:7860/` | Credentials: `../ai-tools/runtime/langflow-credentials.txt`. |
| Uptime Kuma | `http://127.0.0.1:3001/` | Complete its local administrator setup. |
| n8n | `http://127.0.0.1:5678/` | Complete its owner setup. |
| MinIO | `http://127.0.0.1:9001/` | Credentials: `../ai-tools/runtime/minio-credentials.txt`. |
| Gitea | `http://127.0.0.1:3002/` | Complete its local administrator setup. |
| Stirling PDF | `http://127.0.0.1:8081/` | Local-only no-login mode. |
| AnythingLLM | `http://127.0.0.1:3003/` | Complete its local setup and add a model provider as needed. |
| Authentik | `http://127.0.0.1:9002/` | Complete the initial `akadmin` password flow. |
| SearXNG | `http://127.0.0.1:8888/` | Private local metasearch; public engines may rate-limit individual searches. |
| OWASP ZAP | `http://127.0.0.1:8092/zap` | Defensive testing only; scan only systems you own or are authorized to assess. |
| ComfyUI | `http://127.0.0.1:8188/` | Uses Apple Metal and the installed SD 1.5 FP16 checkpoint. |
| Kokoro Voice | `http://127.0.0.1:8880/web` | Local voice generation; the first launch can take about two minutes. |
| SpiderFoot | `http://127.0.0.1:5001/` | OSINT automation; investigate only targets you own or are authorized to assess. |

Do not run every card simultaneously. The Docker VM has 8 GB and the Mac has
16 GB shared memory. The launcher is intentionally on-demand; close a heavy
AI tool before opening another one.

OWASP ZAP is an authorized defensive testing tool. The toolbox opens its UI
but never chooses a target or starts a scan automatically.

SpiderFoot is also restricted to localhost. The toolbox opens its interface
but never creates a target or starts an OSINT scan automatically.

## Verification

```bash
npm test
```

The launcher performs each verified tool's setup, startup, health check, and
clean shutdown lifecycle.

## Adding a tool

Do not add a card directly to the frontend. Add a reviewed lifecycle entry to
`tool-registry.js`, implement its build/start/health/stop recipe in
`smart-launcher.sh`, and prove it with a clean launch and health check first.
