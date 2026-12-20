# Hardware 2027 — buy for the tier, not the rack
- $0: existing laptop 16GB RAM -> starter/ad-light in Docker+1-2 VMs. Browser labs for foundations.
- Sweet spot: mini-PC (Ryzen/Intel, 64GB RAM, 2TB NVMe) + Proxmox/Ludus (05) — quiet, low power, full range.
- GPU only for complete/AI tier or hash cracking: used RTX 3060/4060 class or GCP Spot GPU on demand.
- Network: managed switch + VLANs if physical; otherwise virtual bridges. pfSense/OPNsense VM as edge (extensions/).
- Power/cooling/noise: measure watts before 24x7; pause/auto-shutdown beats a loud rack. NAS optional for golden images/backups.
- Raspberry Pi: honeypot/threat-actor/IoT target on isolated VLAN, never a bridge into home LAN.
