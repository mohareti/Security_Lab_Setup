# Pricing — how to reduce it (detailed)
Estimates from config/tiers.yaml; verify current cloud pricing.
Run `labctl cost` for your tier, `labctl tiers` for the full table.

## The maths that matters
| Combo | GCP on-demand/hr | 4h session | Left on 24x7/month | Spot/hr |
|---|---|---|---|---|
| basic/none | ~$0.14 | ~$0.54 | ~$99 | ~$0.05 |
| basic/basic | ~$0.24 | ~$0.94 | ~$172 | ~$0.13 |
| high/medium | ~$0.77 | ~$3.06 | ~$559 | ~$0.56 |
| complete/advanced | ~$1.32 | ~$5.27 | ~$961 | ~$0.92 |
**A lab is cheap per session and expensive per month. The #1 lever is
not running it when you are not using it.**

## Levers, biggest first
1. **Pause/destroy between sessions** (`labctl pause`, auto-shutdown 4h
   default on GCP, nightly instance schedule). Pause keeps disks
   (~$0.04/GB-month SSD: 300GB ≈ $12/mo) but stops compute. Destroy
   between multi-week gaps; golden images/blueprints rebuild it.
2. **Spot VMs** (`--spot`): ~65% off eligible Linux nodes. Windows,
   Wazuh, DC stay on-demand (state/identity). Accept preemption:
   snapshots + additive tiers make restart cheap.
3. **Right-size tier to the lesson**: AD lesson = high/medium, not
   complete/advanced. AI lesson = 04-ai-range alone locally, not full GCP.
   Detection lesson can run basic attack + advanced detect.
4. **Local-first, cloud-burst**: daily practice on laptop/Docker ($0
   marginal), GCP only for AD/full/AI-GPU sessions. Mini-PC breakeven:
   ~$600-900 hardware ≈ 2-4 months of complete/advanced left-on cloud,
   or ~150-300 four-hour cloud sessions. Power: 65W mini-PC 24x7 ≈
   47kWh/mo (check your tariff); pause/sleep it too.
5. **Windows licence**: ~$0.046/vCPU/hr surcharge on GCP. Fewer/smaller
   Windows VMs (2 vCPU), Server Core where possible, local eval VMs
   (free 180-day) instead of cloud Windows for long AD practice.
6. **Disks**: pd-balanced over pd-ssd for targets, smallest disk that
   fits, delete orphaned disks/snapshots, snapshot retention policy.
7. **Network/logging**: Cloud NAT + flow logs + log ingestion add up;
   sample flow logs, set log retention 7-30d, keep Wazuh local if SOC
   is always-on. No public IPs = no egress surprises.
8. **GPU only when needed**: Ollama small models (qwen2.5:3b) on CPU
   locally; GCP GPU Spot by the hour for big-model tests, never 24x7.
9. **Region**: us-central1-class regions are cheapest; check your
   region's Spot prices. Sustained-use/CUDs rarely suit bursty labs.
10. **Guardrails**: dedicated GCP project, budget alert at 50/80/100%
    (`LAB_BUDGET_USD` in labctl gcp-init), labels on every resource,
    auto-shutdown, `labctl doctor` + monthly orphan sweep
    (disks, IPs, NAT, snapshots, old images).

## Anti-patterns that burn money
Leaving complete/advanced on over a weekend (~$63), GPU idle, Windows
VMs at 8 vCPU, 1TB SSDs per node, NAT gateway per subnet, log retention
forever, and "temporary" public IPs. Every one is prevented by a default
in this repo — keep the defaults.
