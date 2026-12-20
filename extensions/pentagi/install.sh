#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
command -v docker >/dev/null || { echo "Docker required: https://docs.docker.com/get-docker/"; exit 1; }
docker compose version >/dev/null || { echo "Docker Compose v2 required"; exit 1; }
BASE=https://raw.githubusercontent.com/vxcontrol/pentagi/main
[ -f docker-compose.yml ] || curl -fsSL -o docker-compose.yml "$BASE/docker-compose.yml"
for f in example.custom.provider.yml example.ollama.provider.yml example.bedrock.provider.yml; do touch "$f"; done
if [ ! -f .env ]; then
  curl -fsSL -o .env "$BASE/.env.example"
  SALT=$(openssl rand -hex 32); PGPW=$(openssl rand -hex 16)
  sed -i.bak -E "s/^COOKIE_SIGNING_SALT=.*/COOKIE_SIGNING_SALT=$SALT/" .env
  sed -i.bak -E "s/^PENTAGI_POSTGRES_PASSWORD=.*/PENTAGI_POSTGRES_PASSWORD=$PGPW/" .env
  grep -q '^UPDATE_CHECK_INTERVAL=' .env && sed -i.bak -E 's/^UPDATE_CHECK_INTERVAL=.*/UPDATE_CHECK_INTERVAL=0/' .env || echo 'UPDATE_CHECK_INTERVAL=0' >> .env
  grep -q '^DUCKDUCKGO_ENABLED=' .env && sed -i.bak -E 's/^DUCKDUCKGO_ENABLED=.*/DUCKDUCKGO_ENABLED=false/' .env || echo 'DUCKDUCKGO_ENABLED=false' >> .env
  rm -f .env.bak; chmod 600 .env
  echo "Created .env with generated secrets. Add ONE LLM provider key, then: docker compose up -d"
else
  echo ".env exists — not overwriting. Review it, then: docker compose up -d"
fi
