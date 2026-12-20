#!/usr/bin/env bash
# Lab node bootstrap (Linux). Runs as root on every boot; keep idempotent.
# Real configuration lives in Ansible -- this script only establishes node
# identity and (optionally) kicks off ansible-pull as a placeholder hook.
set -euo pipefail

NODE_NAME="${node_name}"
ANSIBLE_REPO_URL="${ansible_repo_url}"

mkdir -p /etc/cyber-range
printf '%s\n' "$NODE_NAME" > /etc/cyber-range/node-name
hostnamectl set-hostname "$NODE_NAME" || true

if [ ! -f /etc/cyber-range/bootstrapped ]; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -y
  apt-get install -y --no-install-recommends python3 python3-pip git curl ca-certificates
  touch /etc/cyber-range/bootstrapped
fi

# Placeholder: point ansible_repo_url at this repo and the node's role is
# applied from ansible/ (site.yml selects roles by node name / tier labels).
# Until then, provision from your workstation over IAP:
#   ansible-playbook -i inventory/gcp.yml ansible/site.yml --limit "$NODE_NAME"
if [ -n "$ANSIBLE_REPO_URL" ]; then
  pip3 install --break-system-packages --quiet ansible-core || pip3 install --quiet ansible-core
  ansible-pull --url "$ANSIBLE_REPO_URL" --checkout main \
    --inventory localhost, --connection local \
    ansible/site.yml --limit "$NODE_NAME" || \
    echo "ansible-pull failed; node left at bootstrap state" >&2
fi
