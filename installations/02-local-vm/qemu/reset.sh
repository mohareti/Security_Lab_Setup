#!/usr/bin/env bash
# Roll a lab VM disk back to a clean state. VM must be powered OFF first.
#
#   ./reset.sh <overlay.qcow2> [snapshot-name]   # default: clean-state
#
# Preferred path: revert to the internal `clean-state` snapshot taken after
# provisioning. Fallback (no snapshot): discard the overlay and recreate it
# from its golden backing file -- same result, loses any other snapshots.
set -euo pipefail

usage() { echo "usage: $0 <overlay.qcow2> [snapshot-name]" >&2; exit 2; }

OVERLAY="${1:-}"; NAME="${2:-clean-state}"
[ -n "$OVERLAY" ] || usage
command -v qemu-img >/dev/null || { echo "qemu-img not found (install qemu-utils)" >&2; exit 1; }
[ -f "$OVERLAY" ] || { echo "overlay not found: $OVERLAY" >&2; exit 1; }

if qemu-img snapshot -l "$OVERLAY" | awk '{print $2}' | grep -qx "$NAME"; then
  qemu-img snapshot -a "$NAME" "$OVERLAY"
  echo "reverted $OVERLAY to snapshot '$NAME'"
  exit 0
fi

echo "no snapshot '$NAME' on $OVERLAY; recreating overlay from golden backing file" >&2
BACKING="$(qemu-img info --output=json "$OVERLAY" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("backing-filename",""))')"
[ -n "$BACKING" ] && [ -f "$BACKING" ] || { echo "cannot resolve backing file for $OVERLAY" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
"$SCRIPT_DIR/create-overlay.sh" "$BACKING" "$OVERLAY" --force
echo "reset complete: fresh overlay $OVERLAY (backing: $BACKING)"
echo "tip: after next provisioning run, snapshot it: ./snapshot.sh create $OVERLAY $NAME"
