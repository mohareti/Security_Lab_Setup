# Golden image: Windows Server 2022 Evaluation (dc01 / srv01).
#
# Build once, clone forever (qcow2 overlay / differencing VHDX). The ISO
# must be the official Microsoft Evaluation image -- see README.md for the
# download link and checksum verification. Never use pre-activated ISOs.
#
# Before building, render Autounattend.xml from Autounattend.xml.tpl with
# the vault-generated admin password (README.md); the rendered file is
# git-ignored and must never be committed.

packer {
  required_version = ">= 1.10.0"
  required_plugins {
    qemu = {
      source  = "github.com/hashicorp/qemu"
      version = "~> 1.0"
    }
  }
}

variable "iso_url" {
  type        = string
  description = "Path or URL to the official Windows Server 2022 Evaluation ISO."
}

variable "iso_checksum" {
  type        = string
  description = "SHA256 checksum published by Microsoft for the ISO, as 'sha256:<hex>'."
}

variable "admin_password" {
  type        = string
  description = "Local Administrator password baked into the golden image. Source it from the lab credential vault (labctl init); it must match the rendered Autounattend.xml."
  sensitive   = true
}

variable "computer_name" {
  type        = string
  default     = "win2022-base"
  description = "Hostname during image build; Ansible renames/promotes clones (dc01, srv01)."
}

variable "image_index" {
  type        = number
  default     = 2
  description = "Windows image index inside install.wim (DISM /Get-WimInfo). Server 2022 Eval: 1=Standard Core, 2=Standard Desktop, 3=Datacenter Core, 4=Datacenter Desktop. Desktop Experience is required for ADCS GUI tooling parity."
}

variable "accelerator" {
  type        = string
  default     = "kvm"
  description = "QEMU accelerator: kvm (Linux), hvf (macOS), whpx (Windows)."
}

variable "headless" {
  type    = bool
  default = true
}

variable "cpus" {
  type    = number
  default = 4
}

variable "memory_mb" {
  type    = number
  default = 8192
}

variable "disk_size_mb" {
  type    = number
  default = 81920 # 80 GB virtual; qcow2 grows on demand
}

variable "output_directory" {
  type        = string
  default     = "output-win2022"
  description = "Golden image output dir. Rename the artifact to win2022-base.qcow2 and chmod 444 after build."
}

source "qemu" "win2022" {
  iso_url      = var.iso_url
  iso_checksum = var.iso_checksum

  output_directory = var.output_directory
  vm_name          = "win2022-base.qcow2"
  format           = "qcow2"
  disk_size        = var.disk_size_mb
  disk_compression = true

  accelerator = var.accelerator
  cpus        = var.cpus
  memory      = var.memory_mb
  headless    = var.headless

  # UEFI boot (Generation-2 equivalent). Firmware paths vary by distro;
  # override with -var if your OVMF location differs.
  efi_boot = true

  # Rendered Autounattend.xml + first-logon scripts ride a virtual CD.
  cd_files = [
    "Autounattend.xml",
    "scripts/setup-winrm.ps1",
    "scripts/install-openssh.ps1",
    "scripts/install-cloudbase-init.ps1",
  ]
  cd_label = "LABSETUP"

  communicator   = "winrm"
  winrm_username = "Administrator"
  winrm_password = var.admin_password
  winrm_use_ssl  = true
  winrm_insecure = true # self-signed cert created by setup-winrm.ps1
  winrm_port     = 5986
  winrm_timeout  = "2h"

  shutdown_command = "shutdown /s /t 10 /f /d p:4:1"
  shutdown_timeout = "15m"
}

build {
  name    = "win2022-base"
  sources = ["source.qemu.win2022"]

  # First-logon commands in Autounattend.xml already ran these once; running
  # them again via provisioner makes the image state explicit and idempotent.
  provisioner "powershell" {
    scripts = [
      "scripts/setup-winrm.ps1",
      "scripts/install-openssh.ps1",
      "scripts/install-cloudbase-init.ps1",
    ]
  }

  provisioner "powershell" {
    inline = [
      "Install-WindowsFeature -Name RSAT-AD-PowerShell, RSAT-AD-AdminCenter -IncludeManagementTools | Out-Null",
      "Write-Host 'Golden image ready. AD promotion/ADCS/domain join happen per-clone in Ansible, never in the golden image.'",
    ]
  }
}
