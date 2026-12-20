# Wazuh LLM/MCP detection (detect-advanced)
Install: copy rules/local_llm_rules.xml to Wazuh manager
/var/ossec/etc/rules/, decoders note in rules/README, restart manager.
Ship ai-range logs to Wazuh (agent or syslog). Active-response scripts
are DISABLED by default — review, then enable in ossec.conf.
Rule IDs 100100-100109 match purple-team scenario expectations.
