<#
.SYNOPSIS
Installs WSL with wslc (WSL containers) in this VM. Run it in the VM.

.DESCRIPTION
Enables the Windows features Microsoft-Windows-Subsystem-Linux and
VirtualMachinePlatform. If wslc.exe is missing or older than 3.1.0, installs
the newest WSL release, including pre-releases, from
https://github.com/microsoft/WSL/releases. Restart the VM when the script
asks, then check with: wslc run --rm hello-world

Also creates %LOCALAPPDATA%\wslc\settings.yaml with a workaround for wslc
hanging until a restart (https://github.com/microsoft/WSL/issues/42254). An
existing settings file is not changed.
#>
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$restartRequired = $false

foreach ($feature in 'Microsoft-Windows-Subsystem-Linux', 'VirtualMachinePlatform') {
    if ((Get-WindowsOptionalFeature -Online -FeatureName $feature).State -ne 'Enabled') {
        Write-Host "Enabling $feature"
        $result = Enable-WindowsOptionalFeature -Online -FeatureName $feature -All -NoRestart -WarningAction SilentlyContinue
        if ($result.RestartNeeded) { $restartRequired = $true }
    }
}

# 3.1.0, a pre-release, fixes hangs in wslc and in the NAT networking that the settings below select.
$wslc = Get-Command wslc.exe -ErrorAction SilentlyContinue
if (-not $wslc -or [version]$wslc.FileVersionInfo.FileVersion -lt [version]'3.1.0') {
    $releases = (& curl.exe -fsSL https://api.github.com/repos/microsoft/WSL/releases) -join "`n" | ConvertFrom-Json
    $tag = $releases.tag_name | Sort-Object { [version]$_ } -Descending | Select-Object -First 1
    if (-not $tag) { throw 'Could not get the WSL releases from GitHub.' }
    $assets = (& curl.exe -fsSL "https://github.com/microsoft/WSL/releases/expanded_assets/$tag") -join "`n"
    if ($assets -notmatch 'href="(/microsoft/WSL/releases/download/[^"]+\.x64\.msi)"') { throw "No x64 MSI in WSL release $tag." }
    $url = "https://github.com$($Matches[1])"
    $msi = Join-Path $env:TEMP ($url.Split('/')[-1])
    Write-Host "Installing WSL $tag"
    & curl.exe -fsSL -o $msi $url
    if ($LASTEXITCODE -ne 0) { throw "Download failed: $url" }
    $signature = Get-AuthenticodeSignature -LiteralPath $msi
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') {
        throw "$(Split-Path -Leaf $msi) does not have a valid Microsoft signature."
    }
    $proc = Start-Process msiexec.exe -ArgumentList "/i `"$msi`" /quiet /norestart" -Wait -PassThru
    Remove-Item -LiteralPath $msi -Force
    if ($proc.ExitCode -notin 0, 3010) { throw "msiexec failed with exit code $($proc.ExitCode)." }
    $restartRequired = $true
}

# A Hyper-V bug can block the teardown of the wslc VM, and then every wslc command hangs until Windows
# restarts. Keep the VM running for 7 days of idle time instead of the default 30 seconds, and use fewer
# virtio devices, which are involved in the hang. Remove this when Windows has the fix for
# https://github.com/microsoft/WSL/issues/42254.
$settings = "$env:LOCALAPPDATA\wslc\settings.yaml"
if (Test-Path -LiteralPath $settings) {
    Write-Host "Keeping the existing $settings"
} else {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $settings) | Out-Null
    Set-Content -LiteralPath $settings -Encoding Ascii -Value @(
        'session:'
        '  networkingMode: nat'
        '  hostFileShareMode: plan9'
        '  idleTimeout: 604800'
        'experimental:'
        '  portRelay: wslrelay'
    )
    Write-Host "Created $settings"
}

if ($restartRequired) {
    Write-Host 'Restart the VM (Restart-Computer). Then check with: wslc run --rm hello-world'
} else {
    Write-Host 'WSL with wslc is installed.'
}
