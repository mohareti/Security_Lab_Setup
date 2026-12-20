# pfSense / OPNsense edge (birdm4nw + OffSec inspired)
VM: 2 vCPU, 2-4GB RAM, 16GB disk. WAN = NAT/host uplink for updates only,
LAN = 10.10.0.1 lab gateway, OPT = SOC mirror/SPAN to Suricata/Zeek.
Rules: default-deny; attacker->targets allowed; targets->internet denied;
targets->home LAN denied always; DNS via gateway; log blocks to Wazuh.
Add Suricata package or mirror to detect-basic Suricata. OpenVPN/WireGuard
with AD/LDAP auth for remote lab access (never expose targets directly).
Apple Silicon: x86 firewall images emulate slowly — use WireGuard gateway instead.
