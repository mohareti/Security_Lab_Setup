<#
.SYNOPSIS
  Configure WinRM over HTTPS (5986) with a self-signed certificate.

.DESCRIPTION
  Run at first logon (Autounattend) and again as a Packer provisioner;
  idempotent. Ansible connects with winrm_transport=ssl and
  ansible_winrm_server_cert_validation=ignore inside the isolated lab
  network -- the self-signed cert provides encryption, not identity.
  Unencrypted WinRM and CredSSP are explicitly disabled.

  Network profile is set to Private so the WinRM firewall rules apply on
  the lab host-only/internal network. Never run this to expose WinRM on a
  public interface: lab VMs have no bridged/public adapter by design.
#>
$ErrorActionPreference = "Continue"

# Lab network is host-only/internal; treat it as Private for firewall rules.
Get-NetConnectionProfile -ErrorAction SilentlyContinue |
    Set-NetConnectionProfile -NetworkCategory Private -ErrorAction SilentlyContinue

# Enable WinRM service + HTTP listener first (creates service/config),
# then add the HTTPS listener Packer/Ansible actually use.
Enable-PSRemoting -Force -SkipNetworkProfileCheck | Out-Null
Set-Service -Name WinRM -StartupType Automatic
Start-Service -Name WinRM

# Self-signed cert for this host (regenerated per golden image; clones get
# a fresh one when Ansible re-runs this script after rename).
$cert = Get-ChildItem Cert:\LocalMachine\My |
    Where-Object { $_.Subject -eq "CN=$env:COMPUTERNAME" } |
    Select-Object -First 1
if (-not $cert) {
    $cert = New-SelfSignedCertificate -DnsName $env:COMPUTERNAME `
        -CertStoreLocation Cert:\LocalMachine\My `
        -KeyUsage DigitalSignature, KeyEncipherment `
        -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.1") `
        -NotAfter (Get-Date).AddYears(2)
}

$httpsListener = Get-ChildItem WSMan:\Localhost\Listener -ErrorAction SilentlyContinue |
    Where-Object { $_.Keys -contains "Transport=HTTPS" }
if (-not $httpsListener) {
    New-Item -Path WSMan:\Localhost\Listener -Transport HTTPS -Address * `
        -CertificateThumbPrint $cert.Thumbprint -Force | Out-Null
}

# Harden: no unencrypted payloads, no CredSSP delegation, Basic auth only
# over the TLS listener (Ansible NTLM also works).
Set-Item WSMan:\Localhost\Service\AllowUnencrypted -Value $false
Set-Item WSMan:\Localhost\Service\Auth\Basic -Value $true
Set-Item WSMan:\Localhost\Service\Auth\CredSSP -Value $false
Set-Item WSMan:\Localhost\Client\AllowUnencrypted -Value $false

# Firewall: WinRM HTTPS inbound (lab network only by topology).
if (-not (Get-NetFirewallRule -DisplayName "WinRM HTTPS (lab)" -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -DisplayName "WinRM HTTPS (lab)" -Direction Inbound `
        -Protocol TCP -LocalPort 5986 -Action Allow -Profile Private, Domain | Out-Null
}

Restart-Service -Name WinRM -Force
Write-Host "WinRM HTTPS ready on 5986 (cert $($cert.Thumbprint))"
