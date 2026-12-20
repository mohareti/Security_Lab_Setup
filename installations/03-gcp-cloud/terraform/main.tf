# Incremental multi-environment cyber range -- GCP installation.
#
# One node catalogue (locals.node_catalogue) mirrors config/tiers.yaml.
# var.attack_tier / var.detect_tier select a cumulative slice of it, so
# re-applying with a higher tier only creates the new nodes and never
# recreates or destroys the ones already running.
#
# Network posture: isolated VPC 10.10.0.0/16, NO public IPs on any node,
# NO public ingress. Operator access is via IAP TCP forwarding
# (35.235.240.0/20 -> 22/3389) or the optional Tailscale bastion.
# Egress for package/model updates goes through Cloud NAT.

locals {
  attack_rank = { basic = 1, medium = 2, high = 3, complete = 4 }
  detect_rank = { none = 0, basic = 1, medium = 2, advanced = 3 }

  selected_attack_rank = local.attack_rank[var.attack_tier]
  selected_detect_rank = local.detect_rank[var.detect_tier]

  subnets = {
    attacker = { cidr = "10.10.10.0/24", description = "Attacker nodes (kali, caldera/sliver)" }
    linux    = { cidr = "10.10.20.0/24", description = "Linux targets (metasploitable, ubuntu-vuln, honeypot)" }
    windows  = { cidr = "10.10.30.0/24", description = "Windows / AD (dc01, ws01, srv01)" }
    ai       = { cidr = "10.10.40.0/24", description = "AI range (vulnerable RAG/MCP apps, ollama)" }
    soc      = { cidr = "10.10.50.0/24", description = "SOC / detection (wazuh, guacamole, velociraptor, zeek)" }
  }

  # Node catalogue. kind+rank decide tier membership; hourly_cost_usd is an
  # on-demand us-central1 estimate for the pre-apply cost output only
  # (Windows figures include the per-vCPU Windows licence surcharge).
  # Images are public GCP images: Windows nodes run GCP-licensed Windows
  # Server -- evaluation ISOs are a local-VM concept and are not used here.
  node_catalogue = {
    kali = {
      kind = "attack", rank = 1, subnet = "attacker", ip = "10.10.10.10"
      machine_type = "e2-standard-2", disk_gb = 40, windows = false, spot_eligible = true
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.067, tags = ["attacker"]
      description = "Kali tooling installed by Ansible (nmap, nuclei, sqlmap, ffuf, metasploit, impacket, netexec); VNC via Guacamole"
    }
    metasploitable = {
      kind = "attack", rank = 1, subnet = "linux", ip = "10.10.20.10"
      machine_type = "e2-medium", disk_gb = 20, windows = false, spot_eligible = true
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.034, tags = ["target", "linux-target"]
      description = "Vulhub stack: DVWA, Juice Shop, exposed SMB/SSH/DB services"
    }
    guacamole = {
      kind = "attack", rank = 1, subnet = "soc", ip = "10.10.50.40"
      machine_type = "e2-small", disk_gb = 20, windows = false, spot_eligible = true
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.017, tags = ["access"]
      description = "Apache Guacamole (guacd + web UI) browser access to desktops/dashboards"
    }
    ubuntu-vuln = {
      kind = "attack", rank = 2, subnet = "linux", ip = "10.10.20.20"
      machine_type = "e2-medium", disk_gb = 30, windows = false, spot_eligible = true
      image = "projects/ubuntu-os-cloud/global/images/family/ubuntu-2204-lts"
      hourly_cost_usd = 0.034, tags = ["target", "linux-target"]
      description = "Privesc paths (SUID, sudo/cron, Docker socket) + crAPI vulnerable REST/GraphQL APIs"
    }
    ws01 = {
      kind = "attack", rank = 2, subnet = "windows", ip = "10.10.30.10"
      machine_type = "n2-standard-2", disk_gb = 80, windows = true, spot_eligible = false
      # GCP has no Windows desktop eval image; Server 2022 stands in for the
      # workstation role in cloud. Use installations/02-local-vm for a real
      # Windows 10/11 Enterprise Evaluation workstation.
      image = "projects/windows-cloud/global/images/family/windows-2022"
      hourly_cost_usd = 0.164, tags = ["target", "windows-target", "workstation"]
      description = "Windows workstation role: SMB/RDP misconfig, unquoted service paths, weak local creds; domain-joined at high tier"
    }
    dc01 = {
      kind = "attack", rank = 3, subnet = "windows", ip = "10.10.30.5"
      machine_type = "n2-standard-2", disk_gb = 80, windows = true, spot_eligible = false
      image = "projects/windows-cloud/global/images/family/windows-2022"
      hourly_cost_usd = 0.164, tags = ["target", "windows-target", "domain-controller"]
      description = "corp.local DC: AD + ADCS ESC1/ESC8, Kerberoastable SPNs, AS-REP roastable users, unconstrained delegation"
    }
    caldera-sliver = {
      kind = "attack", rank = 3, subnet = "attacker", ip = "10.10.10.20"
      machine_type = "e2-medium", disk_gb = 30, windows = false, spot_eligible = true
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.034, tags = ["attacker", "c2"]
      description = "MITRE Caldera + Sliver C2, pre-staged payloads (Ansible)"
    }
    srv01 = {
      kind = "attack", rank = 4, subnet = "windows", ip = "10.10.30.20"
      machine_type = "n2-standard-2", disk_gb = 100, windows = true, spot_eligible = false
      image = "projects/windows-cloud/global/images/family/windows-2022"
      hourly_cost_usd = 0.164, tags = ["target", "windows-target", "member-server"]
      description = "Member server: IIS + MSSQL (linked servers, xp_cmdshell abuse), misconfigured ACLs"
    }
    ai-range = {
      kind = "attack", rank = 4, subnet = "ai", ip = "10.10.40.10"
      machine_type = "e2-standard-4", disk_gb = 100, windows = false, spot_eligible = true
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.134, tags = ["target", "ai-target"]
      description = "Vulnerable single/multi-agent RAG + MCP apps, guardrail toggle, PyRIT/Garak/Promptfoo suites"
    }
    ollama = {
      kind = "attack", rank = 4, subnet = "ai", ip = "10.10.40.20"
      machine_type = "e2-standard-4", disk_gb = 80, windows = false, spot_eligible = true
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.134, tags = ["ai-target", "inference"]
      description = "Ollama inference (Llama-3/Qwen/Mistral class open-weights models)"
    }
    wazuh = {
      kind = "detect", rank = 1, subnet = "soc", ip = "10.10.50.10"
      machine_type = "e2-standard-4", disk_gb = 100, windows = false, spot_eligible = false
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.134, tags = ["soc", "siem"]
      description = "Single-node Wazuh manager + indexer + dashboard; agents enrolled by Ansible"
    }
    suricata = {
      kind = "detect", rank = 1, subnet = "soc", ip = "10.10.50.20"
      machine_type = "e2-medium", disk_gb = 40, windows = false, spot_eligible = true
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.034, tags = ["soc", "ids"]
      description = "Suricata IDS (alert mode); mirror/SPAN or host-agent log shipping configured by Ansible"
    }
    honeypot = {
      kind = "detect", rank = 2, subnet = "linux", ip = "10.10.20.30"
      machine_type = "e2-small", disk_gb = 20, windows = false, spot_eligible = true
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.017, tags = ["soc", "deception"]
      description = "Cowrie SSH/Telnet + Beelzebub LLM honeypot in the target subnet"
    }
    velociraptor = {
      kind = "detect", rank = 3, subnet = "soc", ip = "10.10.50.30"
      machine_type = "e2-standard-2", disk_gb = 80, windows = false, spot_eligible = false
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.067, tags = ["soc", "dfir"]
      description = "Velociraptor server for live DFIR / threat hunting; agents via Ansible"
    }
    zeek = {
      kind = "detect", rank = 3, subnet = "soc", ip = "10.10.50.50"
      machine_type = "e2-medium", disk_gb = 60, windows = false, spot_eligible = true
      image = "projects/debian-cloud/global/images/family/debian-12"
      hourly_cost_usd = 0.034, tags = ["soc", "nsm"]
      description = "Zeek protocol telemetry forwarded to Wazuh (with Suricata enrichment)"
    }
  }

  selected_nodes = {
    for name, node in local.node_catalogue : name => node
    if(node.kind == "attack" ? node.rank <= local.selected_attack_rank : node.rank <= local.selected_detect_rank)
  }

  # Rough pre-apply estimate: Spot nodes at ~35% of on-demand. Excludes
  # disks, NAT, egress and GPU; treat as a planning number, not a bill.
  estimated_hourly_cost_usd = sum([
    for name, node in local.selected_nodes :
    node.hourly_cost_usd * ((var.spot_linux && node.spot_eligible && !node.windows) ? 0.35 : 1.0)
  ]) + (var.enable_tailscale_bastion ? 0.008 : 0) + (var.gpu && var.attack_tier == "complete" ? 0.70 : 0)

  common_labels = merge(
    {
      lab         = var.lab_name
      attack-tier = var.attack_tier
      detect-tier = var.detect_tier
      managed-by  = "opentofu-terraform"
    },
    var.labels,
  )
}

# ---------------------------------------------------------------------------
# Network: isolated VPC, five segmented subnets, NAT-only egress
# ---------------------------------------------------------------------------

resource "google_compute_network" "lab" {
  name                    = "${var.lab_name}-vpc"
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
  description             = "Cyber range VPC 10.10.0.0/16 -- no public ingress, IAP/bastion access only"
}

resource "google_compute_subnetwork" "lab" {
  for_each = local.subnets

  name          = "${var.lab_name}-${each.key}"
  ip_cidr_range = each.value.cidr
  region        = var.region
  network       = google_compute_network.lab.id
  description   = each.value.description

  private_ip_google_access = true

  log_config {
    aggregation_interval = "INTERVAL_5_MIN"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_router" "lab" {
  name    = "${var.lab_name}-router"
  region  = var.region
  network = google_compute_network.lab.id
}

# Egress for OS/package/model updates. Nodes have no external IPs, so NAT is
# their only path out; it does not create any inbound reachability.
resource "google_compute_router_nat" "lab" {
  name                               = "${var.lab_name}-nat"
  router                             = google_compute_router.lab.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# ---------------------------------------------------------------------------
# Firewall: deny public ingress, allow IAP + lab-internal only
# ---------------------------------------------------------------------------

# Explicit deny-all ingress at the lowest precedence. The two allow rules
# below have higher precedence (lower priority number) and are the only
# inbound paths. GCP's implied deny would do this alone; explicit is clearer
# in audits and in `gcloud compute firewall-rules list`.
resource "google_compute_firewall" "deny_public_ingress" {
  name      = "${var.lab_name}-deny-public-ingress"
  network   = google_compute_network.lab.id
  direction = "INGRESS"
  priority  = 65534

  source_ranges = ["0.0.0.0/0"]

  deny {
    protocol = "all"
  }
}

# Operator access: Identity-Aware Proxy TCP forwarding source range only,
# SSH/RDP ports only, lab nodes only. Authenticate with your Google identity:
#   gcloud compute ssh <node> --tunnel-through-iap
#   gcloud compute start-iap-tunnel <node> 3389 --local-host-port=localhost:3389
resource "google_compute_firewall" "allow_iap" {
  name      = "${var.lab_name}-allow-iap"
  network   = google_compute_network.lab.id
  direction = "INGRESS"
  priority  = 1000

  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["lab-node"]

  allow {
    protocol = "tcp"
    ports    = ["22", "3389"]
  }
}

# Lab-internal traffic: the range is intentionally vulnerable, so nodes must
# reach each other freely -- but only inside 10.10.0.0/16.
resource "google_compute_firewall" "allow_internal" {
  name      = "${var.lab_name}-allow-internal"
  network   = google_compute_network.lab.id
  direction = "INGRESS"
  priority  = 1001

  source_ranges = ["10.10.0.0/16"]
  target_tags   = ["lab-node"]

  allow {
    protocol = "tcp"
  }
  allow {
    protocol = "udp"
  }
  allow {
    protocol = "icmp"
  }
}

# ---------------------------------------------------------------------------
# Identity: one least-privilege service account for all lab nodes
# ---------------------------------------------------------------------------

resource "google_service_account" "lab_nodes" {
  account_id   = "${var.lab_name}-nodes"
  display_name = "Cyber range lab nodes (logging/monitoring only)"
}

resource "google_project_iam_member" "lab_nodes_logging" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.lab_nodes.email}"
}

resource "google_project_iam_member" "lab_nodes_monitoring" {
  project = var.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.lab_nodes.email}"
}

# ---------------------------------------------------------------------------
# FinOps guardrail: nightly auto-stop via instance schedule.
# A stop-only schedule is deliberate: the lab never restarts (and never
# bills compute) on its own. Disks still bill while stopped -- destroy when
# done. Note: schedules act in var.schedule_time_zone.
# ---------------------------------------------------------------------------

resource "google_compute_resource_policy" "auto_shutdown" {
  count = var.auto_shutdown_enabled ? 1 : 0

  name        = "${var.lab_name}-auto-shutdown"
  region      = var.region
  description = "Stops lab VMs nightly (${var.auto_stop_cron} ${var.schedule_time_zone}); no auto-start"

  instance_schedule_policy {
    time_zone = var.schedule_time_zone
    vm_stop_schedule {
      schedule = var.auto_stop_cron
    }
  }
}

# ---------------------------------------------------------------------------
# Optional Tailscale bastion (no public IP; outbound via NAT joins tailnet)
# ---------------------------------------------------------------------------

resource "google_compute_instance" "tailscale_bastion" {
  count = var.enable_tailscale_bastion ? 1 : 0

  name         = "${var.lab_name}-bastion"
  machine_type = "e2-micro"
  zone         = var.zone
  tags         = ["lab-node", "bastion"]
  labels       = merge(local.common_labels, { node = "bastion" })

  boot_disk {
    initialize_params {
      image = "projects/debian-cloud/global/images/family/debian-12"
      size  = 20
      type  = "pd-balanced"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.lab["attacker"].id
    network_ip = "10.10.10.5"
    # No access_config: no external IP, ever.
  }

  metadata = {
    enable-oslogin = "TRUE"
    startup-script = templatefile("${path.module}/templates/startup-bastion.sh.tpl", {
      tailscale_auth_key = var.tailscale_auth_key
    })
  }

  service_account {
    email  = google_service_account.lab_nodes.email
    scopes = ["logging-write", "monitoring-write"]
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  resource_policies = var.auto_shutdown_enabled ? [google_compute_resource_policy.auto_shutdown[0].id] : []

  allow_stopping_for_update = true
}

# ---------------------------------------------------------------------------
# Lab nodes, selected cumulatively by tier
# ---------------------------------------------------------------------------

resource "google_compute_instance" "node" {
  for_each = local.selected_nodes

  name = "${var.lab_name}-${each.key}"
  # ai-range upgrades to a GPU machine type only when explicitly requested.
  machine_type = (each.key == "ai-range" && var.gpu) ? "g2-standard-4" : each.value.machine_type
  zone         = var.zone
  tags         = concat(["lab-node"], each.value.tags)
  labels       = merge(local.common_labels, { node = each.key })
  description  = each.value.description

  boot_disk {
    initialize_params {
      image = each.value.image
      size  = each.value.disk_gb
      type  = "pd-balanced"
    }
    # Disks die with the VM on destroy so a forgotten lab stops billing.
    # Snapshot first if you want to keep a compromised-state image.
    auto_delete = true
  }

  network_interface {
    subnetwork = google_compute_subnetwork.lab[each.value.subnet].id
    network_ip = each.value.ip
    # No access_config: no external IP, ever. Reach nodes via IAP/bastion.
  }

  scheduling {
    # Spot only where the catalogue allows it and the user opted in.
    # Windows and stateful SOC nodes are pinned on-demand above.
    provisioning_model          = (var.spot_linux && each.value.spot_eligible && !each.value.windows) ? "SPOT" : "STANDARD"
    preemptible                 = (var.spot_linux && each.value.spot_eligible && !each.value.windows)
    automatic_restart           = !(var.spot_linux && each.value.spot_eligible && !each.value.windows)
    # Spot and GPU instances cannot live-migrate; they must TERMINATE.
    on_host_maintenance         = ((var.spot_linux && each.value.spot_eligible && !each.value.windows) || (each.key == "ai-range" && var.gpu)) ? "TERMINATE" : "MIGRATE"
    instance_termination_action = (var.spot_linux && each.value.spot_eligible && !each.value.windows) ? "STOP" : null
  }

  dynamic "guest_accelerator" {
    for_each = (each.key == "ai-range" && var.gpu) ? [1] : []
    content {
      type  = "nvidia-l4"
      count = 1
    }
  }

  metadata = merge(
    {
      lab-node-name   = each.key
      lab-attack-tier = var.attack_tier
      lab-detect-tier = var.detect_tier
    },
    each.value.windows ? {
      windows-startup-script-ps1 = templatefile("${path.module}/templates/startup-windows.ps1.tpl", {
        node_name        = each.key
        ansible_repo_url = var.ansible_repo_url
      })
      } : {
      enable-oslogin = "TRUE"
      startup-script = templatefile("${path.module}/templates/startup-linux.sh.tpl", {
        node_name        = each.key
        ansible_repo_url = var.ansible_repo_url
      })
    },
  )

  service_account {
    email  = google_service_account.lab_nodes.email
    scopes = ["logging-write", "monitoring-write"]
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  resource_policies = var.auto_shutdown_enabled ? [google_compute_resource_policy.auto_shutdown[0].id] : []

  allow_stopping_for_update = true
}
