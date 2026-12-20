# Review — 2026-12-20 (vs spec + GOAD / Ludus / DetectionLab patterns)
## Fixed in this pass
1. SECRET MISMATCH (critical): compose consumed GUACAMOLE_DB_PASSWORD,
   WAZUH_INDEXER/API/DASHBOARD, CALDERA, VELOCIRAPTOR, LAB_DB, LAB_SECRET
   etc. that `labctl init` never generated -> silent change-me fallbacks.
   init now generates every consumed variable.
2. Bare kali-rolling had no tools -> installations/01-local-docker/kali/Dockerfile
   with nmap/sqlmap/ffuf/nuclei/metasploit/impacket/netexec/certipy/evil-winrm.
3. Wazuh LLM rules were only scenario placeholders -> real rules XML
   (100100-100103) + disabled-by-default active-response in extensions/.
4. Added Ludus-inspired blueprints/ + `labctl blueprint`, testing mode
   (`labctl testing start/stop`: snapshot + cut egress + revert),
   and installations/05-proxmox-ludus/ range config.
5. Added GOAD-inspired extensions/ structure, LICENSE, Makefile,
   scripts/validate.sh (compose/tofu/ansible checks when tools exist).
## Known gaps (honest)
- No Docker/Terraform/Packer/Ansible in build VM: compose config, tofu
  validate, packer validate, ansible syntax-check not yet run anywhere.
- Image names corrected 2026-12-20 against upstream: Velociraptor ->
  ghcr.io/velocidex/velociraptor-server (official, 0.77+; env renamed to
  VELOCIRAPTOR_INITIAL_ADMIN_PASSWORD, volumes /datastore + /etc/velociraptor),
  Beelzebub -> m4r10/beelzebub (official; still needs a configurations/ tree
  mounted for real services), Sliver -> local build stub from the upstream
  release binary (no official image found; amd64 only). None pull/boot
  tested yet — no Docker in the build VM. Caldera is
  a local build; Wazuh 4.9.2 single-node needs first boot test + vm.max_map_count.
- GCP ws01 = Server 2022 (no desktop eval image); Suricata/Zeek in GCP
  need packet mirroring/host shipping.
- labctl build-base/doctor/reset are guided wrappers, not full automation;
  Web UI topology is a table, not a graph; guardrail is a pattern stub.
- AD is single-forest corp.local (GOAD full = 2 forests/3 domains/40+
  misconfigs). Extension path is there; multi-forest is future work.
## Inspired by (patterns, no code copied)
GOAD (providers, extensions, jumpbox provisioning, lab variants),
Ludus (templates, range YAML, blueprints, testing mode), DetectionLab
(Packer+Vagrant+Guacamole+central logging), Splunk Attack Range
(purple-team telemetry-first scenarios).

## Re-review 2026-12-20 (boot test)
- Web UI booted via FastAPI TestClient: /, /api/tiers, /api/estimate,
  /api/preflight, /api/topology, /api/credentials all 200.
- AI range booted: /health, /mcp/tools, /chat, /rag/query, /agents/run all 200.
- pytest tests/ 6 passed. All labctl subcommands exercised.
- Bug found+fixed: `labctl simulate --dry-run` was rejected (docs used it).
- Broken markdown links: 0. Secret scan: clean.
- Still untested (no binaries in build VM): docker compose config/boot,
  tofu validate, packer validate, ansible syntax-check, Windows roles.
  Run scripts/validate.sh on a host with those tools before first deploy.
