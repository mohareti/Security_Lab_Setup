# Firewall management — detailed notes

## Principle: default-deny, lab can never reach home/production
The range is intentionally vulnerable, so the firewall is the product.
Three layers, each independently default-deny (defence in depth):
1. **Host/hypervisor** — lab networks are internal/host-only, never bridged.
2. **Lab gateway** — pfSense/OPNsense or WireGuard gateway at 10.10.0.1.
3. **Node/cloud** — Docker `internal: true`, GCP VPC firewall, Windows/Linux host firewall via Ansible.

## Addressing & zones
| Zone | Subnet | Nodes | Trust |
|---|---|---|---|
| attacker | 10.10.10.0/24 | kali, caldera, sliver | untrusted, initiates attacks |
| linux-targets | 10.10.20.0/24 | metasploitable, ubuntu-vuln, cowrie | vulnerable |
| ad-windows | 10.10.30.0/24 | dc01 .5, ws01 .10, srv01 .20 | vulnerable, identity |
| ai-targets | 10.10.40.0/24 | ai-range, ollama | vulnerable, data |
| soc-monitoring | 10.10.50.0/24 | wazuh, suricata, zeek, velociraptor, guacamole | trusted-ish, receives logs |
| home/production LAN | your real LAN | — | **never reachable from lab** |
| internet | — | updates only, via NAT/proxy | egress controlled |

## Rules matrix (allow only these; log all denies to Wazuh)
| From | To | Ports | Why |
|---|---|---|---|
| attacker | linux/ad/ai targets | any (lab) | attacks are the point |
| attacker | soc | Guacamole/Wazuh UI only | analyst access |
| targets | soc | Wazuh 1514/1515, syslog 514, Velociraptor 8000 | telemetry out |
| targets | dc01 | DNS 53, Kerberos 88, LDAP 389, SMB 445, RPC | domain function |
| targets | internet | **deny** (allowlist update mirrors only, time-boxed) | stop C2/exfil to real internet |
| targets | home LAN / host | **deny always** | blast-radius control |
| soc | targets | WinRM 5986, SSH 22, agent ports | Ansible/DFIR collection |
| host (you) | guacamole 8081, webui 8080, wazuh 8443 | 127.0.0.1 only | browser access, never LAN-wide |
| internet | anything lab | **deny all** | no inbound, ever |
| kali/caldera/sliver | internet | deny (C2 stays inside lab) | Sliver/Caldera callbacks are lab-internal |

DNS: lab resolver (dc01/gateway) only; block direct 8.8.8.8/DoH from
targets (DNS tunnelling is a scenario, not an escape hatch). NTP to gateway.

## Per-installation implementation
### 01 Docker
- Target/attacker/ai/ad networks `internal: true` (no egress, no inbound).
- Only 5 ports published, all `127.0.0.1:` (guacamole, caldera, ai-range,
  wazuh-dashboard, velociraptor) — verified in validation.
- Suricata/Zeek see traffic via lab networks; on a real host use a mirror/
  promiscuous interface or pfSense SPAN (extensions/pfsense-opnsense).
### 02 Local VM
- QEMU/Hyper-V/UTM: internal/host-only switch only. New-LabVM.ps1 refuses
  external switches. Bridged mode = stop and rethink.
- pfSense/OPNsense VM as gateway: WAN=NAT (updates), LAN=10.10.0.1,
  OPT=SOC mirror. Rules = matrix above, aliases for zones, log denies.
- Windows Firewall + Linux nftables via Ansible (windows-common restricts
  to 10.10.0.0/16) as third layer if a VM is ever mis-networked.
### 03 GCP
- VPC 10.10.0.0/16, 5 subnets, **no public IPs (no access_config)**,
  explicit deny-public-ingress, allow IAP 35.235.240.0/20 -> 22/3389 only,
  allow lab-internal, Cloud NAT for controlled egress, flow logs on.
- Access: IAP tunnel or Tailscale bastion (advertises 10.10.0.0/16).
  Never add 0.0.0.0/0 ingress "temporarily" — that is how labs leak.
### 05 Proxmox/Ludus
- Isolated bridge/VLAN per range, pfSense between lab and home LAN,
  testing mode blocks internet, WireGuard for your access.

## Operations
- Change process: edit rules in git (this file + pfSense config export /
  Terraform), review, apply, test deny (from target: ping home LAN and
  8.8.8.8 must fail; nmap from kali must succeed), check Wazuh deny logs.
- Before every session: labs/session-checklist.md network verification.
- Incident (target reaches internet/home): pause lab (`labctl pause`),
  snapshot, find the rule/adapter mistake, fix, write it up. Do not just
  delete and move on — that failure is the lesson.
- Quarterly: export pfSense/OPNsense config to git (secrets redacted),
  re-run deny tests, rotate lab credentials (`labctl init --force`).
