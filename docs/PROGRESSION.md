# How to progress — which setup, in which order (2027)

## 30-second picker
Run `labctl setup` (asks RAM/OS/goal/budget) or use this table:

| You have | Goal | Start here | Then progress to |
|---|---|---|---|
| Any laptop, <16GB RAM, beginner | Foundations | Browser labs + `01-local-docker` basic/none | basic/basic (add Wazuh) |
| Laptop 16GB | Web + SOC | `01-local-docker` basic/basic (`blueprint starter`) | medium/medium |
| Laptop/PC 32GB | AD attacks | `01` + `02-local-vm` ws01/dc01 (`blueprint ad-light`) | high/medium -> complete |
| Mini-PC/server 64GB | Full purple team | `05-proxmox-ludus` purple-full | extensions, multi-forest |
| Weak laptop, cloud budget | AD/AI without hardware | `03-gcp-cloud` high/medium Spot (~$0.77/hr) | complete/advanced, pause when idle |
| AI security focus | LLM/MCP red team | `04-ai-range` alone | complete/advanced + Wazuh LLM rules |

Rule: **add one tier at a time, write it up, then upgrade.**
`labctl upgrade` is additive — existing nodes/progress are kept.

## Progression ladder (each rung = deploy, attack, detect, write up)
1. **Starter** basic/basic — nmap, DVWA/Juice Shop, Wazuh triage. Exit: one writeup with a detection.
2. **Privesc** medium/medium — Linux SUID/sudo, Windows unquoted paths, Sysmon/auditd.
3. **Identity** high/medium — Kerberoast/AS-REP/ADCS/LSASS, BloodHound. Exit: purple-team scenario + rule.
4. **Purple** high/advanced — Velociraptor, Zeek hunts, SOAR active response, testing mode.
5. **Cloud** GCP high->complete — IAP, segmentation, FinOps, cloud detection.
6. **AI** complete/advanced — prompt injection, RAG poisoning, MCP abuse, guardrail bypass.
7. **Portfolio** — one writeup per rung (labs/writeup-template.md). This is what interviews reward.

## Prerequisites by setup (check: `labctl preflight --for <setup>`)
| Setup | OS | RAM free | Disk | Must have | Nice to have |
|---|---|---|---|---|---|
| 01 Docker | Win/macOS/Linux | 8GB+ | 40GB | Docker + Compose v2, Python 3.10+, Git | — |
| 02 Local VM | Linux KVM / Win Hyper-V / mac UTM | 16GB+ | 150GB | Packer, Ansible, eval ISOs, VT-x/AMD-V on | Vagrant |
| 03 GCP | any | 4GB | 10GB | gcloud, OpenTofu/Terraform, GCP project+billing | budget alert |
| 04 AI range | any | 8GB | 20GB | Docker or Python 3.11+ | GPU/Ollama models |
| 05 Proxmox | Proxmox host | 32GB+ host | 500GB host | Ludus, Packer templates | managed switch/VLANs |

Missing tools: `labctl preflight --for docker --install` prints exact
install commands for your OS and, with `--yes`, runs the package-manager
ones (apt/brew/winget). Docker Desktop / hypervisors / GCP billing are
never auto-installed — you get the official link + click path instead.

## GCP environment variables (`labctl gcp-init`)
Asked interactively (or flags): `GCP_PROJECT_ID`, `GCP_REGION`,
`GCP_ZONE`, `TF_STATE_BUCKET`, `ADMIN_CIDR` (your public IP /32),
`LAB_BUDGET_USD`, `USE_SPOT`, `ENABLE_GPU`. Written to
`installations/03-gcp-cloud/.env.gcp` + `terraform/terraform.tfvars`
(both gitignored). Preflight verifies gcloud login, project access,
and enabled APIs when gcloud is present.
