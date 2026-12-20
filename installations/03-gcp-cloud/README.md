# Installation 03 — GCP Cloud

OpenTofu/Terraform deployment of the cyber range into an isolated GCP VPC.
Pick this when you want the full tier matrix without local RAM, GPU for the
AI range, or a lab a team can reach privately. Pick
[`02-local-vm`](../02-local-vm/README.md) for a real Windows 10/11
workstation, offline work, or zero cloud bill.

> **Safety posture:** this range is intentionally vulnerable. It is built so
> that **no node has a public IP and no public ingress exists**. Do not add
> `access_config` blocks, `0.0.0.0/0` allow rules, or external load balancers
> to "make it easier" — use IAP or the Tailscale bastion. Deploy into a
> dedicated lab project with a billing budget alert.

## What gets built

- VPC `10.10.0.0/16`, five subnets: attacker `10.10.10.0/24`,
  linux `10.10.20.0/24`, windows `10.10.30.0/24`, ai `10.10.40.0/24`,
  soc `10.10.50.0/24`. Gateway concept `10.10.0.1` is the local-VM router;
  in GCP the VPC itself routes between subnets.
- Firewall: explicit deny-public-ingress, allow IAP
  (`35.235.240.0/20` → 22/3389), allow lab-internal `10.10.0.0/16`.
- Cloud NAT for egress updates only. Private Google Access on subnets.
- Nodes selected cumulatively from one catalogue in
  [`terraform/main.tf`](terraform/main.tf) by `attack_tier` × `detect_tier`
  (mirrors `config/tiers.yaml`):

  | Tier | Adds |
  |---|---|
  | attack `basic` | kali `10.10.10.10`, metasploitable `10.10.20.10`, guacamole `10.10.50.40` |
  | attack `medium` | ubuntu-vuln `10.10.20.20`, ws01 `10.10.30.10` |
  | attack `high` | dc01 `10.10.30.5` (corp.local, ADCS ESC1/ESC8), caldera-sliver `10.10.10.20` |
  | attack `complete` | srv01 `10.10.30.20`, ai-range `10.10.40.10`, ollama `10.10.40.20` |
  | detect `basic` | wazuh `10.10.50.10`, suricata `10.10.50.20` |
  | detect `medium` | honeypot (Cowrie/Beelzebub) `10.10.20.30`; Sysmon/auditd via Ansible |
  | detect `advanced` | velociraptor `10.10.50.30`, zeek `10.10.50.50`; SOAR rules via Ansible |

- Nightly auto-stop via `google_compute_resource_policy` instance schedule
  (default 23:00 America/Chicago, no auto-start).
- Optional Tailscale bastion (`10.10.10.5`, no public IP, advertises
  `10.10.0.0/16` into your tailnet).

Windows note: GCP nodes run **GCP-licensed Windows Server 2022** images —
evaluation ISOs are only for the local-VM installation. `ws01` therefore
plays the workstation role on Server 2022 in cloud. Windows carries a
**per-vCPU licence surcharge** on top of compute (already included in the
catalogue's hourly estimates) and Windows nodes are never Spot.

## Bootstrap (once)

1. Create/select a **dedicated lab project** and set a budget alert
   (Billing → Budgets & alerts) before the first apply.
2. Enable APIs:
   ```bash
   gcloud services enable compute.googleapis.com iap.googleapis.com \
     --project "$PROJECT_ID"
   ```
3. Authenticate. For your workstation:
   ```bash
   gcloud auth application-default login
   ```
   For CI/GitHub Actions, use **Workload Identity Federation** (same pattern
   as the T-Pot GCP repo) instead of a long-lived service-account key:
   create a workload identity pool + GitHub OIDC provider, bind it to a
   deployer service account scoped to this repo, and grant that account only
   what this module needs in the lab project (e.g.
   `roles/compute.instanceAdmin.v1`, `roles/compute.networkAdmin`,
   `roles/compute.securityAdmin`, `roles/iam.serviceAccountUser` on the node
   service account). No JSON keys in git, ever.
4. (Recommended) Create a versioned GCS bucket for remote state and uncomment
   the `backend "gcs"` block in `terraform/versions.tf`.

## Deploy / upgrade incrementally

```bash
cd installations/03-gcp-cloud/terraform
cp terraform.tfvars.example terraform.tfvars   # edit project/tiers; git-ignored
tofu init        # or: terraform init
tofu plan        # read the node list + estimated_hourly_cost_usd output
tofu apply
```

Start at `basic`/`none`. To grow, raise `attack_tier`/`detect_tier` in
`terraform.tfvars` and re-apply: selection is cumulative, so existing nodes
(including AD and Wazuh state) are kept and only new nodes are created.
Lowering a tier **destroys** that tier's nodes — check the plan.

Then configure nodes with Ansible (roles live outside this folder); startup
scripts only set node identity and optionally `ansible-pull` if
`ansible_repo_url` is set.

## Access (no public ingress)

```bash
# Linux shell via IAP
gcloud compute ssh cyber-range-kali --project "$PROJECT_ID" \
  --zone us-central1-a --tunnel-through-iap

# Windows RDP via IAP tunnel, then RDP to localhost:3389
gcloud compute start-iap-tunnel cyber-range-ws01 3389 \
  --project "$PROJECT_ID" --zone us-central1-a \
  --local-host-port=localhost:3389
```

Your Google identity needs `roles/iap.tunnelResourceAccessor` (and OS Login
roles for SSH). Alternatively enable the Tailscale bastion
(`enable_tailscale_bastion = true`, key via `TF_VAR_tailscale_auth_key`
environment variable only), approve the `10.10.0.0/16` route, and ACL it to
operators only. Guacamole at `10.10.50.40` is reachable inside the lab once
Ansible configures it.

## Pause / resume / destroy (FinOps)

```bash
# Pause: stop every lab VM (disks still bill, ~pennies/GB-month)
gcloud compute instances list --project "$PROJECT_ID" \
  --filter="labels.lab=cyber-range" --format="value(name,zone)" |
while read -r name zone; do
  gcloud compute instances stop "$name" --project "$PROJECT_ID" --zone "$zone"
done

# Resume: same loop with `start`. Spot nodes may not restart if capacity is
# unavailable -- that is the Spot trade-off; Windows/Wazuh are on-demand.

# Destroy everything this module made:
tofu destroy
```

FinOps warnings:

- The `estimated_monthly_cost_usd_if_left_running` output is the real risk:
  `complete` + `advanced` left on 24×7 is a four-figure month. The nightly
  auto-stop schedule and `pause` exist for a reason; `destroy` is the only
  zero.
- Stopped VMs still bill for disks, and Cloud NAT bills hourly + per-GB
  while it exists. Destroy removes both.
- Spot Linux nodes can be preempted mid-exercise (termination action STOP,
  so disks/state survive). Set `spot_linux = false` for a graded run.
- GPU (`gpu = true`, L4 on ai-range) needs quota and adds roughly
  $0.70/hr; it is off by default and only applies at `complete`.
- Windows licence surcharge applies per vCPU-hour while Windows VMs run;
  pausing them stops both compute and licence charges.

## Files

- `terraform/versions.tf` — provider pin, optional GCS backend.
- `terraform/variables.tf` — tiers, GPU/Spot, bastion, schedule, Ansible hook.
- `terraform/main.tf` — node catalogue, VPC/subnets/NAT/firewall, IAM,
  instance schedule, bastion, tier-selected instances.
- `terraform/outputs.tf` — node/IP map, cost estimate, IAP commands.
- `terraform/terraform.tfvars.example` — copy, edit, never commit the copy.
- `terraform/templates/` — Linux/Windows/bastion startup scripts.
