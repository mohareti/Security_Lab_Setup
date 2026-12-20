# Security & isolation — read before deploying
This range contains deliberately vulnerable systems, weak credentials,
C2 frameworks and credential-theft scenarios.
- Isolated network only (10.10.0.0/16). No port-forwarding, no public IPs
  on targets, no bridging to home/corporate LAN.
- Local UIs bind 127.0.0.1. GCP: deny-all public ingress, IAP/Tailscale only.
- Secrets: `labctl init` -> config/lab-secrets.env + credentials.json,
  gitignored, chmod 600. Rotate if shared. AD lab passwords are weak on
  purpose and must never be reused anywhere real.
- Windows: Microsoft Evaluation media only.
- Destroy/pause cloud labs when done; auto-shutdown defaults to 4h on GCP.
- You are responsible for complying with your cloud provider ToS and law.
