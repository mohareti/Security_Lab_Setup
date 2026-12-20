#!/usr/bin/env bash
# Tailscale bastion bootstrap. The VM has NO public IP; it reaches the
# Tailscale control plane outbound through Cloud NAT and accepts tailnet
# traffic over the encrypted overlay only.
set -euo pipefail

if ! command -v tailscale >/dev/null 2>&1; then
  curl -fsSL https://tailscale.com/install.sh | sh
fi

# Subnet routing into the lab VPC. Approve the route in the Tailscale admin
# console, and scope it with ACLs to your operator identity only.
echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/99-tailscale.conf
sysctl -p /etc/sysctl.d/99-tailscale.conf

AUTH_KEY="${tailscale_auth_key}"
if [ -n "$AUTH_KEY" ] && ! tailscale status >/dev/null 2>&1; then
  # Use an ephemeral, single-use, tagged auth key (tag:cyber-range-bastion).
  tailscale up --auth-key "$AUTH_KEY" --advertise-routes=10.10.0.0/16 \
    --hostname cyber-range-bastion --accept-dns=false
fi
