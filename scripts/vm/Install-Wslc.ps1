<#
.SYNOPSIS
Installs WSL with wslc (WSL containers) in this VM. Run it in the VM.

.DESCRIPTION
Enables the Windows features Microsoft-Windows-Subsystem-Linux and
VirtualMachinePlatform, and installs the latest WSL release from
https://github.com/microsoft/WSL/releases, which includes wslc.exe. Restart
the VM when the script asks, then check with: wslc run --rm hello-world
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

if (-not (Get-Command wslc.exe -ErrorAction SilentlyContinue)) {
    $tag = (& curl.exe -fsSL -o NUL -w '%{url_effective}' https://github.com/microsoft/WSL/releases/latest).Split('/')[-1]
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

if ($restartRequired) {
    Write-Host 'Restart the VM (Restart-Computer). Then check with: wslc run --rm hello-world'
} else {
    Write-Host 'WSL with wslc is installed.'
}
