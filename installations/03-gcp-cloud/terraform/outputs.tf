output "tiers" {
  description = "Tiers this apply selected."
  value = {
    attack_tier = var.attack_tier
    detect_tier = var.detect_tier
    gpu         = var.gpu
    spot_linux  = var.spot_linux
  }
}

output "vpc" {
  description = "Lab VPC and subnet CIDRs."
  value = {
    network = google_compute_network.lab.name
    cidr    = "10.10.0.0/16"
    subnets = { for name, subnet in google_compute_subnetwork.lab : name => subnet.ip_cidr_range }
  }
}

output "nodes" {
  description = "Selected lab nodes with private IPs (no node has a public IP)."
  value = {
    for name, node in local.selected_nodes : name => {
      instance     = google_compute_instance.node[name].name
      private_ip   = node.ip
      subnet       = node.subnet
      machine_type = google_compute_instance.node[name].machine_type
      windows      = node.windows
      spot         = var.spot_linux && node.spot_eligible && !node.windows
      description  = node.description
    }
  }
}

output "estimated_hourly_cost_usd" {
  description = "Rough compute-only estimate for the selected tiers (Spot-adjusted; excludes disks, NAT, egress). Check the plan and GCP pricing before applying."
  value       = floor(local.estimated_hourly_cost_usd * 1000 + 0.5) / 1000
}

output "estimated_monthly_cost_usd_if_left_running" {
  description = "estimated_hourly_cost_usd x 730h -- the number that should scare you into using pause/destroy and the auto-shutdown schedule."
  value       = floor(local.estimated_hourly_cost_usd * 730 * 100 + 0.5) / 100
}

output "iap_access" {
  description = "Operator access commands (IAP TCP forwarding; no public ingress exists)."
  value = {
    linux_ssh_example   = "gcloud compute ssh ${var.lab_name}-kali --project ${var.project_id} --zone ${var.zone} --tunnel-through-iap"
    windows_rdp_example = "gcloud compute start-iap-tunnel ${var.lab_name}-ws01 3389 --project ${var.project_id} --zone ${var.zone} --local-host-port=localhost:3389"
    note                = "Then RDP to localhost:3389. Guacamole (10.10.50.40) is reachable from inside the lab / via the bastion or an IAP tunnel to its web port once Ansible configures it."
  }
}

output "auto_shutdown" {
  description = "Nightly auto-stop schedule state."
  value = var.auto_shutdown_enabled ? "Stops nightly: '${var.auto_stop_cron}' ${var.schedule_time_zone} (no auto-start; disks still bill)" : "DISABLED -- VMs bill until you pause or destroy them"
}
