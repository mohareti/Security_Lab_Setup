<#
.SYNOPSIS
  Create a lab VM on Hyper-V as a differencing VHDX off a golden base image.

.DESCRIPTION
  The golden VHDX (built by scripts/image-builder, converted from qcow2 or
  built natively) is never written to; the VM runs on a differencing child
  disk. Reset = revert the clean-state checkpoint or delete/recreate the
  differencing disk (see Reset-LabVM.ps1).

  The VM attaches ONLY to an internal Hyper-V switch. This script refuses
  external switches: lab hosts are intentionally vulnerable and must not be
  bridged onto a LAN.

.EXAMPLE
  .\New-LabVM.ps1 -Name dc01 -GoldenVhdx C:\lab-images\win2022-base.vhdx `
    -MemoryGB 8 -CPUs 4 -SwitchName "Lab-Internal"

.NOTES
  Run from an elevated PowerShell. Create the internal switch once:
    New-VMSwitch -Name "Lab-Internal" -SwitchType Internal
  Gateway/NAT for 10.10.0.0/16 is provided by the lab gateway VM/container
  (10.10.0.1) from the network/ folder, not by bridging to the host LAN.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][string]$GoldenVhdx,
    [int]$MemoryGB = 8,
    [int]$CPUs = 4,
    [string]$SwitchName = "Lab-Internal",
    [string]$VmRoot = "C:\lab-vms",
    [switch]$Start
)

$ErrorActionPreference = "Stop"

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw "Run from an elevated PowerShell (Hyper-V cmdlets require it)."
}
if (-not (Test-Path $GoldenVhdx)) { throw "Golden VHDX not found: $GoldenVhdx" }
if (Get-VM -Name $Name -ErrorAction SilentlyContinue) {
    throw "VM '$Name' already exists. Remove it or pick another name."
}

$switch = Get-VMSwitch -Name $SwitchName -ErrorAction SilentlyContinue
if (-not $switch) {
    throw "Switch '$SwitchName' not found. Create it once: New-VMSwitch -Name '$SwitchName' -SwitchType Internal"
}
if ($switch.SwitchType -eq "External") {
    throw "Refusing external switch '$SwitchName': lab VMs must stay on an internal/private switch."
}

$vmDir = Join-Path $VmRoot $Name
New-Item -ItemType Directory -Force -Path $vmDir | Out-Null
$childVhdx = Join-Path $vmDir "$Name.vhdx"
if (Test-Path $childVhdx) { throw "Differencing disk already exists: $childVhdx" }

# Differencing disk: copy-on-write child of the golden image.
New-VHD -Path $childVhdx -ParentPath (Resolve-Path $GoldenVhdx) -Differencing | Out-Null

New-VM -Name $Name -Generation 2 -MemoryStartupBytes ($MemoryGB * 1GB) `
    -VHDPath $childVhdx -SwitchName $SwitchName -Path $vmDir | Out-Null

Set-VMProcessor -VMName $Name -Count $CPUs -ExposeVirtualizationExtensions $true
Set-VMMemory -VMName $Name -DynamicMemoryEnabled $false
# Lab VMs should not auto-start with the host or save state on shutdown.
Set-VM -Name $Name -AutomaticStartAction Nothing -AutomaticStopAction ShutDown `
    -CheckpointType Standard

# Secure Boot with the Microsoft Windows template; TPM off (evaluation
# images from image-builder are built to boot without it).
Set-VMFirmware -VMName $Name -EnableSecureBoot On `
    -SecureBootTemplate "MicrosoftWindows"

Write-Host "Created $Name (differencing disk: $childVhdx, switch: $SwitchName)"
Write-Host "Next: start it, let Ansible provision, then checkpoint the clean state:"
Write-Host "  Checkpoint-VM -Name $Name -SnapshotName clean-state"

if ($Start) { Start-VM -Name $Name }
