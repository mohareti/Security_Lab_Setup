<#
.SYNOPSIS
  Install and enable the built-in OpenSSH Server (Windows 10/11, Server 2022).

.DESCRIPTION
  Idempotent. Gives operators/Ansible an SSH path alongside WinRM and lets
  Guacamole offer SSH sessions. Default shell is PowerShell. Key-based auth
  is configured per-clone by Ansible (authorized_keys for Administrator
  lives in C:\ProgramData\ssh\administrators_authorized_keys); password
  auth stays enabled inside the isolated lab so the credential vault works
  before keys are pushed.
#>
$ErrorActionPreference = "Continue"

$capability = Get-WindowsCapability -Online -Name "OpenSSH.Server*" |
    Select-Object -First 1
if ($capability -and $capability.State -ne "Installed") {
    Add-WindowsCapability -Online -Name $capability.Name | Out-Null
}

Set-Service -Name sshd -StartupType Automatic -ErrorAction SilentlyContinue
Start-Service -Name sshd -ErrorAction SilentlyContinue

# Default SSH shell = PowerShell (nicer for Ansible raw/SSH transport).
$shellKey = "HKLM:\SOFTWARE\OpenSSH"
if (-not (Test-Path $shellKey)) { New-Item -Path $shellKey -Force | Out-Null }
New-ItemProperty -Path $shellKey -Name DefaultShell `
    -Value "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" `
    -PropertyType String -Force | Out-Null

if (-not (Get-NetFirewallRule -DisplayName "OpenSSH Server (lab)" -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -DisplayName "OpenSSH Server (lab)" -Direction Inbound `
        -Protocol TCP -LocalPort 22 -Action Allow -Profile Private, Domain | Out-Null
}

Write-Host "OpenSSH Server ready on 22"
