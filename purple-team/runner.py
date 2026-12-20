#!/usr/bin/env python3
"""Purple-team scenario runner. Dry-run by default.
Execute only with --execute AND LAB_CONFIRM=1. Atomic/Caldera are stubs
that print the exact command/API call labctl would make; wire real
Invoke-AtomicRedTeam / Caldera REST in deployment environment."""
import argparse, os, sys, pathlib
try:
    import yaml
except ImportError:
    sys.exit("pyyaml required: pip install pyyaml")
HERE = pathlib.Path(__file__).parent
SCEN = HERE / "scenarios"

def load_all():
    out = {}
    for p in sorted(SCEN.glob("*.yml")):
        d = yaml.safe_load(p.read_text())
        out[d["id"]] = d
    return out

def run_step(step, execute):
    kind, ref, cmd = step.get("type"), step.get("ref"), step.get("command")
    if not execute:
        print(f"  [dry-run] {kind} {ref}: {cmd}"); return
    if kind == "caldera":
        print(f"  [caldera-stub] POST $CALDERA_URL/api/v2/operations ability={ref} cmd={cmd}")
    elif kind == "atomic":
        print(f"  [atomic-stub] Invoke-AtomicRedTeam {ref}: {cmd}")
    else:
        print(f"  [manual-stub] {cmd}")

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--scenario")
    ap.add_argument("--dry-run", action="store_true", help="default behaviour")
    ap.add_argument("--execute", action="store_true")
    a = ap.parse_args()
    scenarios = load_all()
    if a.list or not a.scenario:
        for sid, d in scenarios.items():
            print(f"{sid:24} {d['mitre_techniques']} target={d['target']} prereq={d['prerequisites']}")
        return 0
    if a.scenario not in scenarios:
        print(f"unknown scenario {a.scenario}; use --list", file=sys.stderr); return 2
    execute = bool(a.execute and not a.dry_run)
    if execute and os.environ.get("LAB_CONFIRM") != "1":
        print("Refusing: --execute requires LAB_CONFIRM=1 (isolated lab confirmation)", file=sys.stderr)
        return 3
    d = scenarios[a.scenario]
    print(f"Scenario {d['id']}: {d['name']}  MITRE={d['mitre_techniques']}")
    print(f"Target: {d['target']}  Prerequisites: {d['prerequisites']}")
    for s in d["steps"]:
        run_step(s, execute)
    print("Expected telemetry:")
    for t in d["expected_telemetry"]:
        print(f"  - {t}")
    print("Cleanup:")
    for c in d["cleanup"]:
        print(f"  - {c}")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
