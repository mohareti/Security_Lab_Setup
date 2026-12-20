# Reference review — what we adopted, what we left behind (2027)
Reviewed 2026-12-20. Patterns only; no text/code copied.

| Reference | Good ideas adopted here | Dated / rejected for 2027 |
|---|---|---|
| birdm4nw/Cybersecurity-HomeLab (GitHub) | pfSense edge, AD + DNS/DHCP, OpenVPN-LDAP, SIEM, vuln scanning, Pi threat-actor | Manual VirtualBox builds, Splunk/Nessus as defaults (licence limits) -> Wazuh + OpenVAS, IaC instead |
| CIAT home-lab guide | Structured beginner progression, firewall-first | Page unreachable at review; generic hypervisor-first advice superseded by Docker/blueprints |
| cybersecuritythoughts.com | Simple-first, snapshots, VLAN/ESXi expansion, network tap, VPN access, interview/portfolio value | Paid VMware/ESXi-centric (licensing changed) -> Proxmox/Ludus + QEMU/Hyper-V |
| ThreatRoad | Safety boundary first, network-mode table, reset-as-exercise, session routine, evidence over gear | Single-VM scope -> kept as `starter` blueprint entry point |
| ProjectSecurity | Portfolio-first homelab, career mapping | Courseware -> docs/LEARNING-PATH-2027.md, labs/writeup-template.md |
| TryHackMe | Browser/no-hardware on-ramp, guided paths, document everything | Hosted rooms can't do custom AD/AI/MCP -> local range is the advanced step |
| OffSec/TJnull | Budget/power/cooling questions, hardware hunting, pfSense/OPNsense, GNS3, Pi/IoT, containers/K8s | 2020 hardware/licence assumptions -> docs/HARDWARE-2027.md |

## 2027 deltas none of the references cover well
AI/LLM + MCP red-teaming (our 04-ai-range), detection-as-code (Wazuh rules
in git), identity attacks (ADCS/Kerberoast/AS-REP), cloud range with
auto-shutdown/FinOps, agent/C2 emulation (Caldera/Sliver), SOAR active
response, reproducible IaC (tiers.yaml) instead of click-by-click guides.
