# Security Lab — Incremental Multi-Environment Cyber Range

Open-source cyber range you can start small and **upgrade in place**:
attack tiers `basic → medium → high → complete`, detection tiers
`none → basic → medium → advanced`. Deploy locally (Windows/macOS/Linux)
or on GCP. One manifest — [`config/tiers.yaml`](config/tiers.yaml) — drives
the CLI, Web UI, Docker Compose, Ansible inventory and Terraform.

> ⚠️ **Intentionally vulnerable.** Run only on an isolated lab network
> (`10.10.0.0/16`), never internet-facing, never bridged to production.
> GCP mode denies all public ingress (IAP/Tailscale only). See
> [docs/SECURITY.md](docs/SECURITY.md).

## 👉 Pick your installation

| Folder | Pick this if… | Needs | Start |
|---|---|---|---|
| **[installations/01-local-docker](installations/01-local-docker/)** | You want the fastest start, Linux/web + SOC tiers, no Windows AD yet | Docker, 8–16 GB RAM | `labctl up --env local --attack-tier basic --detect-tier basic` |
| **[installations/02-local-vm](installations/02-local-vm/)** | You want Windows workstation / AD / ADCS locally | QEMU-KVM, Hyper-V or UTM, 16–32 GB RAM, eval ISOs | `labctl build-base` → see folder README |
| **[installations/03-gcp-cloud](installations/03-gcp-cloud/)** | Your laptop is too small, or you want the full range on demand | GCP project + billing, OpenTofu/Terraform | `labctl up --env gcp --attack-tier high --detect-tier medium --spot` |
| **[installations/04-ai-range](installations/04-ai-range/)** | You only want the LLM/RAG/MCP red-team range | Docker or Python 3.11+, optional Ollama/GPU | see folder README |
| **[installations/05-proxmox-ludus](installations/05-proxmox-ludus/)** | You have a Proxmox homelab server | Proxmox + Ludus, 32–64 GB RAM | see folder README |

Most people: **01 first, add 02 for AD, move to 03 when RAM runs out.**
Tiers are additive in every installation — upgrading never rebuilds
nodes you already have.

## Quick start (5 minutes, basic + basic detection)

```bash
git clone https://github.com/mohareti/Security_Lab_Setup.git
cd Security_Lab_Setup
pip install -e .
labctl setup                      # picker: which setup for your RAM/goal?
labctl preflight --for docker --install   # check/install prerequisites
labctl gcp-init                   # GCP: asks project/region/budget env vars
labctl init                       # secrets -> config/lab-secrets.env (gitignored)
labctl tiers                      # RAM + GCP cost for every tier combo
labctl up --env local --attack-tier basic --detect-tier basic
labctl doctor                     # health checks
python3 webui/app.py             # http://127.0.0.1:8080 command center
```

Guacamole (browser RDP/VNC/SSH): http://127.0.0.1:8081 ·
Credentials: `config/credentials.json` (local only).

## Upgrade in place

```bash
labctl upgrade --attack-tier high --detect-tier medium
labctl simulate --scenario kerberoasting --dry-run   # purple-team telemetry
labctl reset --node ws01                             # clean-state rollback
labctl pause && labctl resume                        # cost control
```

## Tier matrix

| Attack tier | Adds | Local RAM |
|---|---|---|
| basic | Kali, DVWA/Juice Shop target, Guacamole | 4–6 GB |
| medium | + vulnerable Ubuntu (privesc/crAPI), Windows ws01 | 10–12 GB |
| high | + dc01 `corp.local` (ADCS ESC1/ESC8, Kerberoast, AS-REP), Caldera, Sliver | 16–24 GB |
| complete | + srv01 IIS/MSSQL, AI range (Ollama, vulnerable RAG/MCP, multi-agent) | 24–32+ GB |

| Detect tier | Adds |
|---|---|
| none | — |
| basic | Wazuh SIEM + agents, Suricata |
| medium | + Sysmon, auditd, PowerShell/4688 auditing, Cowrie/Beelzebub honeypots |
| advanced | + Velociraptor, Zeek, LLM-attack Wazuh rules + active response |

Full node/IP/cost catalogue: [`config/tiers.yaml`](config/tiers.yaml).

## Repo map

```
config/tiers.yaml          single source of truth (nodes, IPs, RAM, GCP $/hr)
cli/labctl.py              init/up/upgrade/doctor/simulate/reset/pause/destroy
webui/app.py               FastAPI+HTMX command center (127.0.0.1:8080)
installations/01-local-docker/   Compose profiles per tier
installations/02-local-vm/       QEMU/Hyper-V/UTM + Vagrant, CoW overlays
installations/03-gcp-cloud/      OpenTofu/Terraform, IAP-only, auto-shutdown
installations/04-ai-range/       vulnerable RAG/MCP + multi-agent app
ansible/                   roles: AD, ADCS-vuln, Sysmon, Wazuh agent, …
network/                   Guacamole connections, WireGuard gateway bridge
purple-team/               Atomic/Caldera scenarios + expected telemetry
blueprints/                shareable range definitions (starter/ad-light/purple-full)
extensions/                optional add-ons (Wazuh LLM detection rules + SOAR)
scripts/image-builder/     Packer golden Windows images (eval ISOs)
docs/                      architecture, security, costs, troubleshooting
tests/                     tiers.yaml contract tests
```

## Docs

[Firewall](docs/FIREWALL.md) · [Cost reduction](docs/COST-REDUCTION.md) · [Progression](docs/PROGRESSION.md) · [Prerequisites](docs/PREREQUISITES.md) · [References review](docs/REFERENCES.md) · [Learning path 2027](docs/LEARNING-PATH-2027.md) · [Hardware 2027](docs/HARDWARE-2027.md) · [Architecture](docs/ARCHITECTURE.md) · [Security & isolation](docs/SECURITY.md) ·
[Costs](docs/COSTS.md) · [Troubleshooting](docs/TROUBLESHOOTING.md)

Windows images are **Microsoft Evaluation** builds only (180-day eval) —
download from the Microsoft Evaluation Center, verify checksums; no
licence keys are included or needed for the eval period.

The original 2018 lab design PDF (`pentest_lab_configuration_2018.pdf`)
is kept in this repo for reference.
