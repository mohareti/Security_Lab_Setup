# Authorized scope — paste into every PentAGI flow
Targets (lab only): 10.10.20.10 (metasploitable), 10.10.20.20 (ubuntu-vuln),
10.10.20.30 (juice-shop), 10.10.30.5/10/20 (dc01/ws01/srv01, high tier),
10.10.40.10 (ai-range). Everything else is OUT of scope: home LAN, host,
internet, cloud metadata (169.254.169.254), third parties.
Rules: no DoS, no persistence beyond the flow, no exfiltration outside lab,
stop and report on credentials/data that look real (not seeded lab data).
