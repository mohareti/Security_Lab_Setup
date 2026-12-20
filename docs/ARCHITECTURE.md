# Architecture
`config/tiers.yaml` is the only place nodes/IPs/RAM/costs are defined.
labctl, Web UI, Compose profiles, Ansible inventory and Terraform
tfvars are all derived from it (tests/test_tiers.py enforces additivity).

Networks: 10.10.10 attacker, .20 linux-targets, .30 ad-windows,
.40 ai-targets, .50 soc-monitoring; gateway 10.10.0.1 (WireGuard/VyOS
bridge joins Docker subnets to the hypervisor host-only switch on
Windows/macOS where Docker runs in a utility VM — see network/).

Golden Windows images (Packer) -> copy-on-write overlays (qcow2 backing
file / Hyper-V differencing VHDX) -> Ansible roles -> clean-state
snapshot. Reset = revert overlay/snapshot, seconds not reinstalls.
