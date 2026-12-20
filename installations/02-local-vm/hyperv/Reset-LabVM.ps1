<#
.SYNOPSIS
  Roll a Hyper-V lab VM back to its clean-state checkpoint.

.EXAMPLE
  .\Reset-LabVM.ps1 -Name dc01
  .\Reset-LabVM.ps1 -Name ws01 -CheckpointName clean-state -Start
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Name,
    [string]$CheckpointName = "clean-state",
    [switch]$Start
)

$ErrorActionPreference = "Stop"

$vm = Get-VM -Name $Name -ErrorAction SilentlyContinue
if (-not $vm) { throw "VM '$Name' not found." }

$checkpoint = Get-VMSnapshot -VMName $Name -Name $CheckpointName -ErrorAction SilentlyContinue
if (-not $checkpoint) {
    throw "Checkpoint '$CheckpointName' not found on $Name. Create it after provisioning: Checkpoint-VM -Name $Name -SnapshotName $CheckpointName"
}

if ($vm.State -ne "Off") {
    Write-Host "Stopping $Name..."
    Stop-VM -Name $Name -TurnOff -Force
}

Restore-VMSnapshot -VMSnapshot $checkpoint -Confirm:$false
Write-Host "Reverted $Name to checkpoint '$CheckpointName'."

if ($Start) { Start-VM -Name $Name }
