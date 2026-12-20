# Network architecture

Lab addressing is identical across local Docker, local VM, and GCP installs
(single source of truth: `config/tiers.yaml`).

| Subnet | Segment | Nodes |
|---|---|---|
| 10.10.0.0/16 | whole lab | gateway **10.10.0.1** (WireGuard/VyOS) |
| 10.10.10.0/24 | attacker | kali .10, caldera .20, sliver .21 |
| 10.10.20.0/24 | linux-targets | metasploitable .10, juice-shop .11, ubuntu-vuln .20, cowrie .30, beelzebub .31 |
| 10.10.30.0/24 | ad-windows | dc01 .5, ws01 .10, srv01 .20 (VMs, never Docker) |
| 10.10.40.0/24 | ai-targets | ai-range .10, ollama .20 |
| 10.10.50.0/24 | soc-monitoring | wazuh .10, suricata .20, velociraptor .30, zeek .31, guacamole .40 |

```
                 host (127.0.0.1 only: 8081 Guac, 8443 Wazuh, 8888/8889, 8000)
                    │
        ┌───────────┴────────────┐
        │  Docker networks        │      hypervisor host-only / internal switch
        │  attacker/linux/ai/soc  │      ws01 .30.10 · dc01 .30.5 · srv01 .30.20
        └───────────┬────────────┘                │
                    └──── WireGuard gateway 10.10.0.1 ────┘
                          (routes 10.10.0.0/16 both ways)
```

## Why a gateway?
On **Windows/macOS**, Docker Desktop runs in its own utility VM, separate
from Hyper-V/UTM/VirtualBox where the Windows lab VMs live — neither side
can route to the other's private subnets natively. On **Linux**, Docker
bridges and libvirt bridges are likewise separate L2 domains. The fix used
everywhere: a lightweight WireGuard gateway (container or small VM,
`wireguard/`) that peers with both sides and routes `10.10.0.0/16`, so
Kali/Wazuh/Guacamole reach ws01/dc01/srv01 and Windows agents reach Wazuh —
with the same IPs on every OS and in GCP (where the VPC subnets mirror this
table and access is via IAP/Tailscale instead of public ingress).

## Browser access (zero client)
Apache Guacamole (10.10.50.40, host `127.0.0.1:8081`) is pre-populated with
RDP to ws01/dc01/srv01 and SSH/VNC to kali/ubuntu-vuln — see
`guacamole/connections.json` (API import) and
`guacamole/user-mapping.xml.example` (file-auth alternative). Credentials
come from `config/lab-secrets.env` via `labctl init`; the examples contain
only `change-me` placeholders.

## Firewall rules (intended policy)
- **Default deny inbound from outside the lab.** No target/attacker port is
  ever published; host-published ports bind `127.0.0.1` only.
- **Docker target networks** (`attacker`, `linux-targets`, `ad-windows`,
  `ai-targets`) are `internal: true` — no internet egress, so a compromised
  target cannot call out and C2 stays inside the lab.
- **Allowed inside the lab:** attacker → targets (all ports, it's a range);
  targets → wazuh 10.10.50.10:1514/1515 (agents), velociraptor :8000
  (clients); guacamole → RDP 3389 / SSH 22 / VNC 5900 on lab nodes;
  ai-range → ollama :11434; suricata/zeek observe via mirror/SPAN on the
  gateway where available (container-interface capture is the fallback).
- **Blocked inside the lab:** targets → host LAN, targets → internet,
  soc dashboards → targets (except Velociraptor client channel), anything
  → gateway management except the host.
- **GCP mirror:** same subnets in an isolated VPC, deny-all public ingress,
  access only via IAP TCP forwarding or Tailscale/WireGuard bastion;
  auto-shutdown scheduler + `labctl pause` for cost control.
- **Honeypots** (cowrie/beelzebub) listen only inside `linux-targets`;
  never port-forward them — a public honeypot is a different legal posture.

## Files
- `guacamole/connections.json` — connection definitions for API provisioning.
- `guacamole/user-mapping.xml.example` — file-auth alternative (copy, fill
  secrets from the vault, never commit the filled copy).
- `wireguard/docker-compose.yml` + `wg0.conf.example` — gateway peer config
  and per-OS bridging notes.
