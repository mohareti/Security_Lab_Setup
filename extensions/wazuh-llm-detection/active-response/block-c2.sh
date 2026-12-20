#!/bin/bash
# Wazuh active-response EXAMPLE (disabled by default). Lab only.
# Blocks a C2 IP on the lab host firewall. Review before enabling.
IP="$1"; [ -n "$IP" ] || exit 1
echo "$(date) would block $IP" >> /var/ossec/logs/active-responses.log
# iptables -I FORWARD -d "$IP" -j DROP   # uncomment only in isolated lab
