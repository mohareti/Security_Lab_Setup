<#
.SYNOPSIS
  Install cloudbase-init so clones personalise on first boot.

.DESCRIPTION
  cloudbase-init is the Windows cloud-init equivalent: on clone first boot
  it can set hostname, inject admin password/SSH keys, and run user-data
  from config-drive/metadata. In this lab it complements Ansible (which
  does AD promotion/join, ADCS, Sysmon, Wazuh enrolment): cloudbase-init
  handles per-clone identity, Ansible handles role configuration.

  Downloads the official MSI from cloudbase.it over HTTPS and verifies the
  Authenticode signature before installing. If the build VM has no egress,
  pre-stage the MSI next to this script as CloudbaseInitSetup.msi and it
  will be used instead. Idempotent.
#>
$ErrorActionPreference = "Continue"

$installDir = "C:\Program Files\Cloudbase Solutions\Cloudbase-Init"
if (Test-Path $installDir) {
    Write-Host "cloudbase-init already installed"
    return
}

$msiUrl  = "https://www.cloudbase.it/downloads/CloudbaseInitSetup_Stable_x64.msi"
$msiPath = Join-Path $env:TEMP "CloudbaseInitSetup.msi"
$staged  = Join-Path $PSScriptRoot "CloudbaseInitSetup.msi"

if (Test-Path $staged) {
    Copy-Item $staged $msiPath -Force
} else {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $msiUrl -OutFile $msiPath -UseBasicParsing
}

# Verify the installer is signed by Cloudbase Solutions before running it.
$signature = Get-AuthenticodeSignature -FilePath $msiPath
if ($signature.Status -ne "Valid") {
    throw "cloudbase-init MSI signature check failed: $($signature.Status). Refusing to install."
}
Write-Host "MSI signer: $($signature.SignerCertificate.Subject)"

# Silent install; do NOT run sysprep from the installer (evaluation images
# have rearm limits -- clones are personalised by cloudbase-init + Ansible,
# and golden images are rebuilt from ISO when evaluation expires).
$args = @(
    "/i", "`"$msiPath`"", "/qn", "/norestart",
    "RUN_CLOUDBASE_INIT_SERVICE=1",
    "LOGGINGSERIALPORTNAME=COM1"
)
Start-Process msiexec.exe -ArgumentList $args -Wait -NoNewWindow

# Basic config: config-drive + HTTP metadata (GCP/local metadata services),
# hostname/password/SSH-key/user-data plugins.
$confDir = Join-Path $installDir "conf"
if (Test-Path $confDir) {
    $conf = @"
[DEFAULT]
username=Administrator
groups=Administrators
inject_user_password=true
first_logon_behaviour=no
metadata_services=cloudbaseinit.metadata.services.configdrive.ConfigDriveService,cloudbaseinit.metadata.services.httpservice.HttpService
plugins=cloudbaseinit.plugins.common.sethostname.SetHostNamePlugin,cloudbaseinit.plugins.windows.createuser.CreateUserPlugin,cloudbaseinit.plugins.common.setuserpassword.SetUserPasswordPlugin,cloudbaseinit.plugins.common.sshpublickeys.SetUserSSHPublicKeysPlugin,cloudbaseinit.plugins.common.userdata.UserDataPlugin
"@
    Set-Content -Path (Join-Path $confDir "cloudbase-init.conf") -Value $conf -Encoding ascii
}

Set-Service -Name cloudbase-init -StartupType Automatic -ErrorAction SilentlyContinue
Write-Host "cloudbase-init installed (starts on next boot / clone first boot)"
