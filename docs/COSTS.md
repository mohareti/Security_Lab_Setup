# Costs (estimates — verify current GCP pricing)
Run `labctl tiers` for the live table from tiers.yaml.
Rough on-demand us-central1: basic+none ~$0.14/hr, high+medium ~$0.77/hr,
complete+advanced ~$1.32/hr. Spot saves ~65% on eligible Linux nodes.
Windows adds ~$0.046/vCPU/hr licence. Disks/NAT/logging extra.
Controls: --spot, labctl pause (stop, keep disks), auto-shutdown 4h,
destroy when finished. A forgotten complete lab is ~$950/month 24x7 —
pause it.
