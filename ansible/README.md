# Ansible — Cyber Range
Lab-only. Secrets from environment (`lab-secrets.env` via labctl): LAB_WIN_ADMIN_PASSWORD,
LAB_DOMAIN_ADMIN_PASSWORD, LAB_DSRM_PASSWORD, LAB_SVC_SQL_PASSWORD, LAB_USER_PASSWORD.
Never hardcode real passwords; weak lab users are intentional and documented.

## Usage
    source lab-secrets.env
    ansible-playbook -i inventory/lab.yml playbooks/basic.yml --check
    ansible-playbook -i inventory/lab.yml playbooks/site.yml
Per-tier playbooks are additive/idempotent: basic < medium < high < complete;
detect-basic < detect-medium < detect-advanced. Re-running a higher tier does not
recreate lower-tier nodes.

## Roles
common-linux, vuln-ubuntu (SUID/sudo/cron/docker/crAPI), windows-common (WinRM HTTPS,
firewall lab 10.10.0.0/16 only), ad-dc (corp.local, Kerberoast SPN, AS-REP no-preauth,
unconstrained delegation — toggles ad_vuln_*), adcs-vuln (ESC1/ESC8 toggles),
domain-join, srv01-iis-mssql (xp_cmdshell/linked-server toggles), sysmon (Olaf Hartong
sysmon-modular), auditd, wazuh-agent (Linux+Windows), zeek, velociraptor-agent,
caldera, sliver.

## Warning
Vuln toggles default true ONLY for this isolated lab inventory. Do not point at
production, do not expose WinRM/ADCS/Sliver/Caldera publicly.
Collections needed: ansible.windows, community.windows, community.general
(`ansible-galaxy collection install ansible.windows community.windows community.general`).
