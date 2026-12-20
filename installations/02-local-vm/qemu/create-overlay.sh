#!/usr/bin/env bash
# Create a copy-on-write qcow2 overlay backed by a golden base image.
#
#   ./create-overlay.sh <golden.qcow2> <overlay.qcow2> [size] [--force]
#
# The golden image is never written to; all VM changes land in the overlay.
# Reset = delete/recreate the overlay (see reset.sh), seconds instead of a
# 40-minute Windows reinstall. Keep golden images read-only (chmod 444).
set -euo pipefail

usage() { echo "usage: $0 <golden.qcow2> <overlay.qcow2> [size] [--force]" >&2; exit 2; }

GOLDEN="${1:-}"; OVERLAY="${2:-}"; SIZE="${3:-}"; FORCE=""
[ -n "$GOLDEN" ] && [ -n "$OVERLAY" ] || usage
[ "${3:-}" = "--force" ] && { SIZE=""; FORCE="--force"; }
[ "${4:-}" = "--force" ] && FORCE="--force"

command -v qemu-img >/dev/null || { echo "qemu-img not found (install qemu-utils)" >&2; exit 1; }
[ -f "$GOLDEN" ] || { echo "golden image not found: $GOLDEN" >&2; exit 1; }

# Resolve to absolute paths: qcow2 backing-file references are stored as
# given, and a relative path breaks the moment the overlay moves.
GOLDEN_ABS="$(cd "$(dirname "$GOLDEN")" && pwd)/$(basename "$GOLDEN")"
mkdir -p "$(dirname "$OVERLAY")"
OVERLAY_ABS="$(cd "$(dirname "$OVERLAY")" && pwd)/$(basename "$OVERLAY")"

if [ -e "$OVERLAY_ABS" ] && [ "$FORCE" != "--force" ]; then
  echo "overlay already exists: $OVERLAY_ABS (use --force to recreate; this discards its state)" >&2
  exit 1
fi

# Verify the golden image is a healthy qcow2 before chaining off it.
qemu-img check "$GOLDEN_ABS" >/dev/null

if [ -n "$SIZE" ]; then
  qemu-img create -f qcow2 -F qcow2 -b "$GOLDEN_ABS" "$OVERLAY_ABS" "$SIZE"
else
  qemu-img create -f qcow2 -F qcow2 -b "$GOLDEN_ABS" "$OVERLAY_ABS"
fi

echo "overlay ready: $OVERLAY_ABS (backing: $GOLDEN_ABS)"
qemu-img info "$OVERLAY_ABS" | grep -E '^(image|virtual size|backing file):'
