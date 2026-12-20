# Purple Team
Scenarios in `scenarios/*.yml`: kerberoasting, asrep-roasting, adcs-esc1,
lsass-dump, web-sqli-to-c2, mcp-indirect-injection, prompt-injection-rag.
Each lists MITRE techniques, target, tier prerequisites, Atomic/Caldera/manual
steps, expected telemetry (Wazuh rule IDs are placeholders to map to local
rules, Sysmon EIDs, Zeek logs), and cleanup.

    python3 runner.py --list
    python3 runner.py --scenario kerberoasting            # dry-run (default)
    LAB_CONFIRM=1 python3 runner.py --scenario kerberoasting --execute

Execution is stubbed for Atomic Red Team / Caldera API calls — it prints the
exact command/endpoint; wire real execution only inside the isolated lab.
Never run against production. Reset nodes with `labctl reset` after LSASS/C2.
