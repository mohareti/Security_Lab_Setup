# 05 — Proxmox + Ludus (homelab server)
Pick this if you have a Proxmox host (mini-PC/server, 32-64GB RAM) and
want Ludus-style templates/blueprints/testing-mode with our tiers.
1. Install Ludus on Proxmox (docs.ludus.cloud), build templates
   (win2022, win11, debian, kali) with Packer.
2. Adapt range.yml in this folder (VMs mirror config/tiers.yaml IPs/roles).
3. `ludus range config set -f range.yml && ludus range deploy`
4. Testing mode: `ludus testing start` (snapshot + block internet),
   attack, `ludus testing stop` (revert). labctl testing mirrors this locally.
GOAD can also deploy onto Ludus if you want its multi-forest AD instead
of our single corp.local — our Ansible roles remain the config layer.
