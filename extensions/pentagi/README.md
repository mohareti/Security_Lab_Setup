# PentAGI deployment (lab-integrated)
PentAGI (vxcontrol/pentagi, MIT, v2.3.0 Dec 2026): autonomous multi-agent
pentesting. Agents plan/research/execute in isolated Docker containers and
report. Fits this range as the **AI attacker** at attack tier `complete`,
paired with detect tiers so Wazuh/Suricata/Zeek score what it did.

## Where to deploy — recommendation
1. **Best first: dedicated local VM / mini-PC on the lab network** (attacker
   zone 10.10.10.0/24). Targets are lab nodes only. No cloud bill, no egress
   surprises, snapshot before each flow.
2. GCP lab project (03-gcp-cloud) only for burst/parallel flows: no public
   IP, IAP access, Spot, 4h auto-shutdown. LLM tokens usually cost more
   than compute — set provider budget caps first.
3. Never on your daily-driver host with home-LAN reach, never pointed at
   systems you do not own / are not explicitly authorized to test.

## Requirements (upstream)
Docker + Compose v2, 2 vCPU, 4 GB RAM, 25 GB disk, internet for images,
one LLM provider (OpenAI/Anthropic/Gemini/Bedrock/Ollama/DeepSeek/custom
OpenAI-compatible). UI https://localhost:9443 (self-signed; host port moved
off upstream's 8443 because this range's Wazuh dashboard uses 127.0.0.1:8443
— see docker-compose.override.yml, needs Compose v2.24+ for `!override`).

## Install (hardened, this folder)
```bash
cd extensions/pentagi && ./install.sh        # downloads upstream compose/.env, generates secrets
$EDITOR .env                                  # add ONE provider key; keep telemetry off
docker compose up -d && docker compose ps
# open https://127.0.0.1:9443  (change default admin password immediately)
```
install.sh refuses to overwrite an existing .env, chmod 600, sets
UPDATE_CHECK_INTERVAL=0 (upstream otherwise reports version/config summary
to update.pentagi.com) and DUCKDUCKGO_ENABLED=false by default.

## Hardening checklist (before first flow)
- [ ] UI bound to 127.0.0.1:9443 only (compose override); access via SSH/IAP tunnel
- [ ] Upstream also publishes pgvector on 127.0.0.1:5432 — if this host
      already runs Postgres, set `PGVECTOR_LISTEN_PORT` in .env first
- [ ] Default admin password changed; cookie salt + Postgres password generated
- [ ] Docker socket risk understood: PentAGI creates worker containers.
      Prefer hardened Docker-in-Docker over TLS (DOCKER_INSIDE=true, upstream
      guidance) or a dedicated VM — socket access ≈ host root.
- [ ] Firewall per docs/FIREWALL.md: pentagi -> lab targets allowed,
      pentagi -> home LAN deny, targets -> internet deny, DNS lab resolver
- [ ] LLM provider spend cap + alert set; turn limits left on (100/20 default)
- [ ] Scope written down (scope.md) and pasted into every flow prompt
- [ ] Snapshot/pause plan: `docker compose down` between sessions

## First flow (against this range)
Start range basic/basic, then prompt PentAGI with first-flow.md.
Score: findings vs known vulns, time/tokens, and what Wazuh/Suricata/Zeek
detected. That delta is the purple-team lesson.

## Cost control
Compute is minor (4GB VM); tokens dominate. Cheap model for searcher/
memorist, strong model for pentester/orchestrator, Ollama local for private
flows, one flow at a time until you know your per-flow token burn.
