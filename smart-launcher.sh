#!/usr/bin/env zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
REPOS_DIR="${AI_TOOLBOX_REPOS_DIR:-${SCRIPT_DIR:h}/ai-tools/repos}"
tool="${1:-}"

emit() {
  local payload="${2-}"
  [[ -n "$payload" ]] || payload='{}'
  node -e 'const [type,payload]=process.argv.slice(1);console.log(`EVENT_JSON:${JSON.stringify({type,...JSON.parse(payload),timestamp:new Date().toISOString()})}`)' "$1" "$payload"
}
fail() { emit error "$(node -p 'JSON.stringify({message:process.argv[1]})' "$1")"; exit 1; }

case "$tool" in
  pocketbase)
    repo_dir="$REPOS_DIR/pocketbase"
    binary="$repo_dir/bin/pocketbase"
    [[ -d "$repo_dir/.git" ]] || fail 'PocketBase repository is missing.'

    if [[ ! -x "$binary" ]]; then
      command -v go >/dev/null || fail 'Go is required to build PocketBase.'
      emit building '{"step":"building","message":"Building PocketBase from the verified source."}'
      (cd "$repo_dir/examples/base" && CGO_ENABLED=0 go build -o ../../bin/pocketbase ./) || fail 'PocketBase build failed.'
    fi

    emit launching '{"step":"launching","message":"Starting PocketBase on 127.0.0.1:8090."}'
    "$binary" serve --http 127.0.0.1:8090 &
    service_pid=$!
    cleanup() { kill "$service_pid" 2>/dev/null || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..30}; do
      if curl -fsS http://127.0.0.1:8090/api/health >/dev/null 2>&1; then
        emit running '{"step":"running","message":"PocketBase is ready.","url":"http://127.0.0.1:8090/_/"}'
        wait "$service_pid"
        exit $?
      fi
      sleep 1
    done
    fail 'PocketBase did not become healthy within 30 seconds.'
    ;;
  librechat)
    repo_dir="$REPOS_DIR/librechat"
    [[ -d "$repo_dir/.git" ]] || fail 'LibreChat repository is missing.'
    command -v docker-compose >/dev/null || fail 'Docker Compose is required to launch LibreChat.'
    emit building '{"step":"building","message":"Preparing LibreChat local configuration."}'
    node "$SCRIPT_DIR/prepare-librechat-env.js" || fail 'LibreChat local configuration failed.'
    emit launching '{"step":"launching","message":"Starting LibreChat on 127.0.0.1:3080."}'
    (cd "$repo_dir" && docker-compose up -d) || fail 'LibreChat containers could not start.'
    cleanup() { (cd "$repo_dir" && docker-compose down) >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..45}; do
      if curl -fsS http://127.0.0.1:3080/ >/dev/null 2>&1; then
        emit running '{"step":"running","message":"LibreChat is ready.","url":"http://127.0.0.1:3080/"}'
        while curl -fsS http://127.0.0.1:3080/ >/dev/null 2>&1; do sleep 5; done
        fail 'LibreChat stopped responding.'
      fi
      sleep 1
    done
    fail 'LibreChat did not become healthy within 45 seconds.'
    ;;
  langflow)
    repo_dir="$REPOS_DIR/langflow"
    [[ -d "$repo_dir/.git" ]] || fail 'Langflow repository is missing.'
    command -v docker >/dev/null || fail 'Docker is required to launch Langflow.'
    emit building '{"step":"building","message":"Preparing Langflow local configuration."}'
    node "$SCRIPT_DIR/prepare-langflow-env.js" || fail 'Langflow local configuration failed.'
    docker volume create ai-toolbox-langflow-data >/dev/null
    docker run --rm --user 0 -v ai-toolbox-langflow-data:/var/lib/langflow busybox:1.37 chown -R 1000:0 /var/lib/langflow >/dev/null
    emit launching '{"step":"launching","message":"Starting Langflow on 127.0.0.1:7860."}'
    if docker container inspect ai-toolbox-langflow >/dev/null 2>&1; then
      if [[ "$(docker container inspect -f '{{.State.Running}}' ai-toolbox-langflow)" != 'true' ]]; then
        docker start ai-toolbox-langflow >/dev/null
      fi
    else
      docker run --name ai-toolbox-langflow -d --env-file "$repo_dir/.toolbox.env" -v ai-toolbox-langflow-data:/var/lib/langflow -p 127.0.0.1:7860:7860 langflowai/langflow:latest >/dev/null
    fi
    cleanup() { docker stop ai-toolbox-langflow >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..45}; do
      if curl -fsS http://127.0.0.1:7860/ >/dev/null 2>&1; then
        emit running '{"step":"running","message":"Langflow is ready.","url":"http://127.0.0.1:7860/"}'
        while curl -fsS http://127.0.0.1:7860/ >/dev/null 2>&1; do sleep 5; done
        fail 'Langflow stopped responding.'
      fi
      sleep 1
    done
    fail 'Langflow did not become healthy within 45 seconds.'
    ;;
  uptime_kuma)
    repo_dir="$REPOS_DIR/uptime-kuma"
    [[ -d "$repo_dir/.git" ]] || fail 'Uptime Kuma repository is missing.'
    command -v docker >/dev/null || fail 'Docker is required to launch Uptime Kuma.'
    emit launching '{"step":"launching","message":"Starting Uptime Kuma on 127.0.0.1:3001."}'
    if docker container inspect ai-toolbox-uptime-kuma >/dev/null 2>&1; then
      if [[ "$(docker container inspect -f '{{.State.Running}}' ai-toolbox-uptime-kuma)" != 'true' ]]; then
        docker start ai-toolbox-uptime-kuma >/dev/null
      fi
    else
      docker run --name ai-toolbox-uptime-kuma -d -p 127.0.0.1:3001:3001 -v ai-toolbox-uptime-kuma-data:/app/data louislam/uptime-kuma:1 >/dev/null
    fi
    cleanup() { docker stop ai-toolbox-uptime-kuma >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..30}; do
      if curl -fsS http://127.0.0.1:3001/ >/dev/null 2>&1; then
        emit running '{"step":"running","message":"Uptime Kuma is ready.","url":"http://127.0.0.1:3001/"}'
        while curl -fsS http://127.0.0.1:3001/ >/dev/null 2>&1; do sleep 5; done
        fail 'Uptime Kuma stopped responding.'
      fi
      sleep 1
    done
    fail 'Uptime Kuma did not become healthy within 30 seconds.'
    ;;
  n8n)
    repo_dir="$REPOS_DIR/n8n"
    [[ -d "$repo_dir/.git" ]] || fail 'n8n repository is missing.'
    command -v docker >/dev/null || fail 'Docker is required to launch n8n.'
    emit building '{"step":"building","message":"Preparing n8n local configuration."}'
    node "$SCRIPT_DIR/prepare-n8n-env.js" || fail 'n8n local configuration failed.'
    emit launching '{"step":"launching","message":"Starting n8n on 127.0.0.1:5678."}'
    if docker container inspect ai-toolbox-n8n >/dev/null 2>&1; then
      if [[ "$(docker container inspect -f '{{.State.Running}}' ai-toolbox-n8n)" != 'true' ]]; then
        docker start ai-toolbox-n8n >/dev/null
      fi
    else
      docker run --name ai-toolbox-n8n -d --env-file "$repo_dir/.toolbox.env" -p 127.0.0.1:5678:5678 -v ai-toolbox-n8n-data:/home/node/.n8n docker.n8n.io/n8nio/n8n:latest >/dev/null
    fi
    cleanup() { docker stop ai-toolbox-n8n >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..30}; do
      if curl -fsS http://127.0.0.1:5678/ >/dev/null 2>&1; then
        emit running '{"step":"running","message":"n8n is ready.","url":"http://127.0.0.1:5678/"}'
        while curl -fsS http://127.0.0.1:5678/ >/dev/null 2>&1; do sleep 5; done
        fail 'n8n stopped responding.'
      fi
      sleep 1
    done
    fail 'n8n did not become healthy within 30 seconds.'
    ;;
  minio)
    repo_dir="$REPOS_DIR/minio"
    [[ -d "$repo_dir/.git" ]] || fail 'MinIO repository is missing.'
    command -v docker >/dev/null || fail 'Docker is required to launch MinIO.'
    emit building '{"step":"building","message":"Preparing MinIO local configuration."}'
    node "$SCRIPT_DIR/prepare-minio-env.js" || fail 'MinIO local configuration failed.'
    emit launching '{"step":"launching","message":"Starting MinIO on 127.0.0.1:9001."}'
    if docker container inspect ai-toolbox-minio >/dev/null 2>&1; then
      if [[ "$(docker container inspect -f '{{.State.Running}}' ai-toolbox-minio)" != 'true' ]]; then
        docker start ai-toolbox-minio >/dev/null
      fi
    else
      docker run --name ai-toolbox-minio -d --env-file "$repo_dir/.toolbox.env" -p 127.0.0.1:9000:9000 -p 127.0.0.1:9001:9001 -v ai-toolbox-minio-data:/data minio/minio:latest server /data --console-address ':9001' >/dev/null
    fi
    cleanup() { docker stop ai-toolbox-minio >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..30}; do
      if curl -fsS http://127.0.0.1:9000/minio/health/live >/dev/null 2>&1; then
        emit running '{"step":"running","message":"MinIO is ready.","url":"http://127.0.0.1:9001/"}'
        while curl -fsS http://127.0.0.1:9000/minio/health/live >/dev/null 2>&1; do sleep 5; done
        fail 'MinIO stopped responding.'
      fi
      sleep 1
    done
    fail 'MinIO did not become healthy within 30 seconds.'
    ;;
  gitea)
    repo_dir="$REPOS_DIR/gitea"
    [[ -d "$repo_dir/.git" ]] || fail 'Gitea repository is missing.'
    command -v docker >/dev/null || fail 'Docker is required to launch Gitea.'
    emit launching '{"step":"launching","message":"Starting Gitea on 127.0.0.1:3002."}'
    if docker container inspect ai-toolbox-gitea >/dev/null 2>&1; then
      if [[ "$(docker container inspect -f '{{.State.Running}}' ai-toolbox-gitea)" != 'true' ]]; then
        docker start ai-toolbox-gitea >/dev/null
      fi
    else
      docker run --name ai-toolbox-gitea -d -p 127.0.0.1:3002:3000 -v ai-toolbox-gitea-data:/data gitea/gitea:latest >/dev/null
    fi
    cleanup() { docker stop ai-toolbox-gitea >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..30}; do
      if curl -fsS http://127.0.0.1:3002/ >/dev/null 2>&1; then
        emit running '{"step":"running","message":"Gitea is ready.","url":"http://127.0.0.1:3002/"}'
        while curl -fsS http://127.0.0.1:3002/ >/dev/null 2>&1; do sleep 5; done
        fail 'Gitea stopped responding.'
      fi
      sleep 1
    done
    fail 'Gitea did not become healthy within 30 seconds.'
    ;;
  stirling_pdf)
    repo_dir="$REPOS_DIR/stirling-pdf"
    [[ -d "$repo_dir/.git" ]] || fail 'Stirling PDF repository is missing.'
    command -v docker >/dev/null || fail 'Docker is required to launch Stirling PDF.'
    emit launching '{"step":"launching","message":"Starting Stirling PDF on 127.0.0.1:8081."}'
    if docker container inspect ai-toolbox-stirling-pdf >/dev/null 2>&1; then
      if [[ "$(docker container inspect -f '{{.State.Running}}' ai-toolbox-stirling-pdf)" != 'true' ]]; then
        docker start ai-toolbox-stirling-pdf >/dev/null
      fi
    else
      docker run --name ai-toolbox-stirling-pdf -d -e SECURITY_ENABLELOGIN=false -p 127.0.0.1:8081:8080 -v ai-toolbox-stirling-data:/configs stirlingtools/stirling-pdf:latest >/dev/null
    fi
    cleanup() { docker stop ai-toolbox-stirling-pdf >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..45}; do
      if curl -fsS http://127.0.0.1:8081/ >/dev/null 2>&1; then
        emit running '{"step":"running","message":"Stirling PDF is ready.","url":"http://127.0.0.1:8081/"}'
        while curl -fsS http://127.0.0.1:8081/ >/dev/null 2>&1; do sleep 5; done
        fail 'Stirling PDF stopped responding.'
      fi
      sleep 1
    done
    fail 'Stirling PDF did not become healthy within 45 seconds.'
    ;;
  anythingllm)
    repo_dir="$REPOS_DIR/anything-llm"
    [[ -d "$repo_dir/.git" ]] || fail 'AnythingLLM repository is missing.'
    command -v docker >/dev/null || fail 'Docker is required to launch AnythingLLM.'
    emit launching '{"step":"launching","message":"Starting AnythingLLM on 127.0.0.1:3003."}'
    if docker container inspect ai-toolbox-anythingllm >/dev/null 2>&1; then
      if [[ "$(docker container inspect -f '{{.State.Running}}' ai-toolbox-anythingllm)" != 'true' ]]; then
        docker start ai-toolbox-anythingllm >/dev/null
      fi
    else
      docker run --name ai-toolbox-anythingllm -d -e STORAGE_DIR=/app/server/storage -p 127.0.0.1:3003:3001 -v ai-toolbox-anythingllm-storage:/app/server/storage mintplexlabs/anythingllm:latest >/dev/null
    fi
    cleanup() { docker stop ai-toolbox-anythingllm >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..45}; do
      if curl -fsS http://127.0.0.1:3003/ >/dev/null 2>&1; then
        emit running '{"step":"running","message":"AnythingLLM is ready.","url":"http://127.0.0.1:3003/"}'
        while curl -fsS http://127.0.0.1:3003/ >/dev/null 2>&1; do sleep 5; done
        fail 'AnythingLLM stopped responding.'
      fi
      sleep 1
    done
    fail 'AnythingLLM did not become healthy within 45 seconds.'
    ;;
  authentik)
    repo_dir="$REPOS_DIR/authentik"
    compose_file="$SCRIPT_DIR/authentik-compose.yml"
    [[ -d "$repo_dir/.git" ]] || fail 'Authentik repository is missing.'
    [[ -f "$compose_file" ]] || fail 'Authentik launcher configuration is missing.'
    command -v docker-compose >/dev/null || fail 'Docker Compose is required to launch Authentik.'
    emit building '{"step":"building","message":"Preparing Authentik local configuration."}'
    node "$SCRIPT_DIR/prepare-authentik-env.js" || fail 'Authentik local configuration failed.'
    emit launching '{"step":"launching","message":"Starting Authentik on 127.0.0.1:9002."}'
    docker-compose --env-file "$repo_dir/.toolbox.env" -p ai-toolbox-authentik -f "$compose_file" up -d || fail 'Authentik containers could not start.'
    cleanup() { docker-compose --env-file "$repo_dir/.toolbox.env" -p ai-toolbox-authentik -f "$compose_file" stop >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..60}; do
      if curl -fsS http://127.0.0.1:9002/ >/dev/null 2>&1; then
        emit running '{"step":"running","message":"Authentik is ready.","url":"http://127.0.0.1:9002/"}'
        while curl -fsS http://127.0.0.1:9002/ >/dev/null 2>&1; do sleep 5; done
        fail 'Authentik stopped responding.'
      fi
      sleep 1
    done
    fail 'Authentik did not become healthy within 60 seconds.'
    ;;
  searxng)
    repo_dir="$REPOS_DIR/searxng"
    [[ -d "$repo_dir/.git" ]] || fail 'SearXNG repository is missing.'
    command -v docker >/dev/null || fail 'Docker is required to launch SearXNG.'
    emit launching '{"step":"launching","message":"Starting SearXNG on 127.0.0.1:8888."}'
    if docker container inspect ai-toolbox-searxng >/dev/null 2>&1; then
      if [[ "$(docker container inspect -f '{{.State.Running}}' ai-toolbox-searxng)" != 'true' ]]; then
        docker start ai-toolbox-searxng >/dev/null
      fi
    else
      docker run --name ai-toolbox-searxng -d -p 127.0.0.1:8888:8080 -v ai-toolbox-searxng-config:/etc/searxng searxng/searxng:latest >/dev/null
    fi
    cleanup() { docker stop ai-toolbox-searxng >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..30}; do
      if curl -fsS http://127.0.0.1:8888/ >/dev/null 2>&1; then
        emit running '{"step":"running","message":"SearXNG is ready.","url":"http://127.0.0.1:8888/"}'
        while curl -fsS http://127.0.0.1:8888/ >/dev/null 2>&1; do sleep 5; done
        fail 'SearXNG stopped responding.'
      fi
      sleep 1
    done
    fail 'SearXNG did not become healthy within 30 seconds.'
    ;;
  zaproxy)
    repo_dir="$REPOS_DIR/zaproxy"
    [[ -d "$repo_dir/.git" ]] || fail 'OWASP ZAP repository is missing.'
    command -v docker >/dev/null || fail 'Docker is required to launch OWASP ZAP.'
    emit launching '{"step":"launching","message":"Starting OWASP ZAP locally. Use only on systems you are authorized to test."}'
    if docker container inspect ai-toolbox-zap >/dev/null 2>&1; then
      if [[ "$(docker container inspect -f '{{.State.Running}}' ai-toolbox-zap)" != 'true' ]]; then
        docker start ai-toolbox-zap >/dev/null
      fi
    else
      docker run --name ai-toolbox-zap -d -u zap -p 127.0.0.1:8092:8080 -p 127.0.0.1:8093:8090 ghcr.io/zaproxy/zaproxy:stable zap-webswing.sh >/dev/null
    fi
    cleanup() { docker stop ai-toolbox-zap >/dev/null 2>&1 || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..60}; do
      if curl -fsS http://127.0.0.1:8092/zap >/dev/null 2>&1; then
        emit running '{"step":"running","message":"OWASP ZAP is ready for authorized defensive testing.","url":"http://127.0.0.1:8092/zap"}'
        while curl -fsS http://127.0.0.1:8092/zap >/dev/null 2>&1; do sleep 5; done
        fail 'OWASP ZAP stopped responding.'
      fi
      sleep 1
    done
    fail 'OWASP ZAP did not become healthy within 60 seconds.'
    ;;
  comfyui)
    repo_dir="$REPOS_DIR/comfyui"
    python_bin="$repo_dir/.venv/bin/python"
    model_file="$repo_dir/models/checkpoints/v1-5-pruned-emaonly-fp16.safetensors"
    [[ -d "$repo_dir/.git" ]] || fail 'ComfyUI repository is missing.'
    [[ -x "$python_bin" ]] || fail 'ComfyUI Python environment is missing.'
    [[ -f "$model_file" ]] || fail 'ComfyUI image model is missing.'
    emit launching '{"step":"launching","message":"Starting ComfyUI with Apple Metal acceleration on 127.0.0.1:8188."}'
    (cd "$repo_dir" && PYTORCH_ENABLE_MPS_FALLBACK=1 "$python_bin" main.py --listen 127.0.0.1 --port 8188 --disable-auto-launch) &
    service_pid=$!
    cleanup() { kill "$service_pid" 2>/dev/null || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..90}; do
      if curl -fsS http://127.0.0.1:8188/system_stats >/dev/null 2>&1; then
        emit running '{"step":"running","message":"ComfyUI is ready with local image generation.","url":"http://127.0.0.1:8188/"}'
        wait "$service_pid"
        exit $?
      fi
      sleep 1
    done
    fail 'ComfyUI did not become healthy within 90 seconds.'
    ;;
  kokoro)
    repo_dir="$REPOS_DIR/kokoro-fastapi"
    uvicorn_bin="$repo_dir/.venv/bin/uvicorn"
    [[ -d "$repo_dir/.git" ]] || fail 'Kokoro repository is missing.'
    [[ -x "$uvicorn_bin" ]] || fail 'Kokoro Python environment is missing.'
    [[ -f "$repo_dir/api/src/models/v1_0/kokoro-v1_0.pth" ]] || fail 'Kokoro voice model is missing.'
    emit launching '{"step":"launching","message":"Starting Kokoro Voice with Apple Metal acceleration on 127.0.0.1:8880."}'
    (cd "$repo_dir" && USE_GPU=true PYTHONPATH="$repo_dir:$repo_dir/api" MODEL_DIR=src/models VOICES_DIR=src/voices/v1_0 WEB_PLAYER_PATH="$repo_dir/web" DEVICE_TYPE=mps PYTORCH_ENABLE_MPS_FALLBACK=1 "$uvicorn_bin" api.src.main:app --host 127.0.0.1 --port 8880) &
    service_pid=$!
    cleanup() { kill "$service_pid" 2>/dev/null || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..120}; do
      if curl -fsS http://127.0.0.1:8880/v1/audio/voices >/dev/null 2>&1; then
        emit running '{"step":"running","message":"Kokoro Voice is ready.","url":"http://127.0.0.1:8880/web"}'
        wait "$service_pid"
        exit $?
      fi
      sleep 1
    done
    fail 'Kokoro Voice did not become healthy within 120 seconds.'
    ;;
  spiderfoot)
    repo_dir="$REPOS_DIR/spiderfoot"
    python_bin="$repo_dir/.venv/bin/python"
    [[ -d "$repo_dir/.git" ]] || fail 'SpiderFoot repository is missing.'
    [[ -x "$python_bin" ]] || fail 'SpiderFoot Python environment is missing.'
    emit launching '{"step":"launching","message":"Starting SpiderFoot locally. Investigate only targets you own or are authorized to assess."}'
    (cd "$repo_dir" && "$python_bin" sf.py -l 127.0.0.1:5001) &
    service_pid=$!
    cleanup() { kill "$service_pid" 2>/dev/null || true; }
    trap cleanup EXIT INT TERM

    for _ in {1..60}; do
      if curl -fsS http://127.0.0.1:5001/ >/dev/null 2>&1; then
        emit running '{"step":"running","message":"SpiderFoot is ready for authorized OSINT work.","url":"http://127.0.0.1:5001/"}'
        wait "$service_pid"
        exit $?
      fi
      sleep 1
    done
    fail 'SpiderFoot did not become healthy within 60 seconds.'
    ;;
  *) fail 'Unknown verified tool.' ;;
esac
