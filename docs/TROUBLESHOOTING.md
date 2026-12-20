# Troubleshooting
- `labctl doctor` first: node/port table + tool presence.
- Wazuh indexer won't start: raise vm.max_map_count=262144 (Linux/WSL2).
- Docker<->VM can't route (Win/macOS): start network/ WireGuard gateway.
- WinRM fails: golden image must have WinRM HTTPS + OpenSSH (image-builder).
- AD join fails: ws01 DNS must point at dc01 10.10.30.5, clock skew <5min.
- GCP apply fails on quota/Windows image: check project quotas + image family.
- Compose profile empty: profiles are attack-*/detect-*; use labctl up.
