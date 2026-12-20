#!/usr/bin/env bash
# Manage internal qcow2 snapshots on a lab overlay.
#
#   ./snapshot.sh create <overlay.qcow2> [name]   # default: clean-state
#   ./snapshot.sh list   <overlay.qcow2>
#   ./snapshot.sh delete <overlay.qcow2> <name>
#
# Take `clean-state` immediately after Ansible provisioning finishes, with
# the VM powered OFF (internal snapshots of a running VM need the monitor /
# libvirt; offline is the safe, scriptable path).
set -euo pipefail

usage() { echo "usage: $0 create|list|delete <overlay.qcow2> [name]" >&2; exit 2; }

ACTION="${1:-}"; OVERLAY="${2:-}"; NAME="${3:-clean-state}"
[ -n "$ACTION" ] && [ -n "$OVERLAY" ] || usage
command -v qemu-img >/dev/null || { echo "qemu-img not found (install qemu-utils)" >&2; exit 1; }
[ -f "$OVERLAY" ] || { echo "overlay not found: $OVERLAY" >&2; exit 1; }

case "$ACTION" in
  create)
    if qemu-img snapshot -l "$OVERLAY" | awk '{print $2}' | grep -qx "$NAME"; then
      echo "snapshot '$NAME' already exists on $OVERLAY -- delete it first to retake" >&2
      exit 1
    fi
    qemu-img snapshot -c "$NAME" "$OVERLAY"
    echo "snapshot '$NAME' created on $OVERLAY"
    ;;
  list)
    qemu-img snapshot -l "$OVERLAY"
    ;;
  delete)
    qemu-img snapshot -d "$NAME" "$OVERLAY"
    echo "snapshot '$NAME' deleted from $OVERLAY"
    ;;
  *) usage ;;
esac
