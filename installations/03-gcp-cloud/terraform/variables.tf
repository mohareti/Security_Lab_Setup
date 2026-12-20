variable "project_id" {
  description = "GCP project ID that will host the lab. Use a dedicated lab project, not a production project."
  type        = string
}

variable "region" {
  description = "GCP region for the VPC, subnets, NAT and instance schedule."
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP zone for all lab instances. GPU (g2/L4) availability is zone-dependent; check before enabling var.gpu."
  type        = string
  default     = "us-central1-a"
}

variable "lab_name" {
  description = "Prefix applied to resource names and the lab label."
  type        = string
  default     = "cyber-range"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,20}$", var.lab_name))
    error_message = "lab_name must be lowercase letters, digits and hyphens, 3-21 chars, starting with a letter."
  }
}

variable "attack_tier" {
  description = "Attack/target tier: basic (kali + metasploitable + guacamole), medium (+ubuntu-vuln, ws01), high (+dc01 AD/ADCS, caldera-sliver), complete (+srv01, ai-range, ollama)."
  type        = string
  default     = "basic"

  validation {
    condition     = contains(["basic", "medium", "high", "complete"], var.attack_tier)
    error_message = "attack_tier must be one of: basic, medium, high, complete."
  }
}

variable "detect_tier" {
  description = "Detection/defense tier: none, basic (wazuh + suricata), medium (+cowrie/beelzebub honeypot; Sysmon/auditd via Ansible), advanced (+velociraptor, zeek; SOAR rules via Ansible)."
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "basic", "medium", "advanced"], var.detect_tier)
    error_message = "detect_tier must be one of: none, basic, medium, advanced."
  }
}

variable "gpu" {
  description = "Attach one NVIDIA L4 GPU to ai-range (complete tier) and switch it to a g2 machine type. Requires GPU quota in var.zone."
  type        = bool
  default     = false
}

variable "spot_linux" {
  description = "Run spot-eligible Linux nodes as Spot VMs (~60-70% cheaper, can be preempted). Windows nodes and Wazuh always run on-demand."
  type        = bool
  default     = true
}

variable "enable_tailscale_bastion" {
  description = "Provision a small no-public-IP bastion that joins your tailnet for private access. IAP tunnelling works without it."
  type        = bool
  default     = false
}

variable "tailscale_auth_key" {
  description = "Ephemeral, single-use Tailscale auth key for the bastion. Pass via TF_VAR_tailscale_auth_key or a secret manager -- never commit it."
  type        = string
  default     = ""
  sensitive   = true
}

variable "auto_shutdown_enabled" {
  description = "Attach a google_compute_resource_policy instance schedule that stops lab VMs on var.auto_stop_cron. Stopped VMs still bill for disks."
  type        = bool
  default     = true
}

variable "auto_stop_cron" {
  description = "Cron expression (in var.schedule_time_zone) for the nightly auto-stop, e.g. '0 23 * * *' = 23:00 daily. There is no matching auto-start by design."
  type        = string
  default     = "0 23 * * *"
}

variable "schedule_time_zone" {
  description = "IANA time zone for the instance schedule."
  type        = string
  default     = "America/Chicago"
}

variable "ansible_repo_url" {
  description = "Optional git URL the startup scripts ansible-pull from (placeholder hook). Empty = startup script only installs prerequisites and writes node identity."
  type        = string
  default     = ""
}

variable "labels" {
  description = "Extra labels merged onto every resource. Keep values lowercase GCP-legal (letters, digits, -, _)."
  type        = map(string)
  default     = {}
}
