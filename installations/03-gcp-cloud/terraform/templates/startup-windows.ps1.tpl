<# Lab node bootstrap (Windows). Runs as SYSTEM on every boot; idempotent.
   Real configuration (AD promotion, ADCS, domain join, Sysmon, Wazuh agent)
   lives in Ansible over WinRM -- this script only establishes node identity
   and records the optional ansible-pull hook for reference. #>
$ErrorActionPreference = "Continue"

$NodeName       = "${node_name}"
$AnsibleRepoUrl = "${ansible_repo_url}"

$LabDir = "C:\ProgramData\cyber-range"
New-Item -ItemType Directory -Force -Path $LabDir | Out-Null
Set-Content -Path "$LabDir\node-name.txt" -Value $NodeName -Encoding ascii
if ($AnsibleRepoUrl) {
    Set-Content -Path "$LabDir\ansible-repo-url.txt" -Value $AnsibleRepoUrl -Encoding ascii
}

# WinRM HTTPS for Ansible. GCP Windows images ship WinRM HTTP on 5985 inside
# the VPC only (no public IP exists); Ansible should prefer HTTPS/5986 with
# the self-signed cert created by scripts/image-builder/scripts/setup-winrm.ps1
# in the local-VM flow. In GCP, run that same script via Ansible bootstrap or
# IAP-tunnelled RDP before enrolling the node -- do not expose WinRM publicly.
if (-not (Get-Service WinRM -ErrorAction SilentlyContinue)) {
    Write-Host "WinRM service not present yet; Ansible bootstrap will configure it."
}

Write-Host "cyber-range bootstrap complete for $NodeName"
