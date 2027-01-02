[CmdletBinding()]
param(
    $badParam,
    [Parameter(Mandatory=$False)][switch]$win64 = $false,
    [Parameter(Mandatory=$False)][string]$withVSPath = "",
    [Parameter(Mandatory=$False)][string]$withWinSDK = "",
    [Parameter(Mandatory=$False)][switch]$disableMetrics = $false
)
Set-StrictMode -Version Latest
if ($PSVersionTable.PSVersion.Major -lt 7)
{
    throw "PowerShell 7 or later is required to bootstrap vcpkg."
}

if ($badParam)
{
    if ($disableMetrics -and $badParam -eq "1")
    {
        Write-Warning "'disableMetrics 1' is deprecated, please change to 'disableMetrics' (without '1')."
    }
    else
    {
        throw "Only named parameters are allowed."
    }
}

if ($win64)
{
    Write-Warning "-win64 no longer has any effect; ignored."
}

if (-Not [string]::IsNullOrWhiteSpace($withVSPath))
{
    Write-Warning "-withVSPath no longer has any effect; ignored."
}

if (-Not [string]::IsNullOrWhiteSpace($withWinSDK))
{
    Write-Warning "-withWinSDK no longer has any effect; ignored."
}

$scriptsDir = split-path -parent $script:MyInvocation.MyCommand.Definition
$vcpkgRootDir = $scriptsDir
while (!($vcpkgRootDir -eq "") -and !(Test-Path "$vcpkgRootDir\.vcpkg-root"))
{
    Write-Verbose "Examining $vcpkgRootDir for .vcpkg-root"
    $vcpkgRootDir = Split-path $vcpkgRootDir -Parent
}

Write-Verbose "Examining $vcpkgRootDir for .vcpkg-root - Found"

# Read the vcpkg-tool config file to determine what release to download
$Config = ConvertFrom-StringData (Get-Content "$PSScriptRoot\vcpkg-tool-metadata.txt" -Raw)
$versionDate = $Config.VCPKG_TOOL_RELEASE_TAG

function Invoke-DownloadWithRetry
{
    param(
        [Parameter(Mandatory=$true)][string]$Url,
        [Parameter(Mandatory=$true)][string]$OutFile
    )

    # Keep TLS 1.2 enabled for the pinned release endpoint.
    $tls12Protocol = [System.Net.SecurityProtocolType]::Tls12

    $currentSecurityProtocols = [int][System.Net.ServicePointManager]::SecurityProtocol
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]($currentSecurityProtocols -bor [int]$tls12Protocol)

    $tempFile = "$OutFile.part"
    Remove-Item -Path $tempFile -ErrorAction SilentlyContinue

    $maxAttempts = 3
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++)
    {
        try
        {
            $webClient = [System.Net.WebClient]::new()
            try
            {
                $webClient.DownloadFile($Url, $tempFile)
            }
            finally
            {
                $webClient.Dispose()
            }

            # Match tls12-download.exe: only promote a download with a valid
            # Authenticode signature.
            $signature = Get-AuthenticodeSignature -FilePath $tempFile -ErrorAction Stop
            if ($signature.Status -ne 'Valid')
            {
                throw "Downloaded vcpkg.exe has an invalid Authenticode signature (status: $($signature.Status))."
            }

            Move-Item -Path $tempFile -Destination $OutFile -Force -ErrorAction Stop
            return $true
        }
        catch
        {
            Write-Warning "Attempt $attempt of $maxAttempts to download '$Url' failed: $_"
            Remove-Item -Path $tempFile -ErrorAction SilentlyContinue
            if ($attempt -lt $maxAttempts)
            {
                Start-Sleep -Seconds 1
            }
        }
    }

    return $false
}

if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_IDENTIFIER -match "ARMv[8,9] \(64-bit\)") {
    $vcpkgToolUrl = "https://github.com/microsoft/vcpkg-tool/releases/download/$versionDate/vcpkg-arm64.exe"
} else {
    $vcpkgToolUrl = "https://github.com/microsoft/vcpkg-tool/releases/download/$versionDate/vcpkg.exe"
}

$downloadSucceeded = Invoke-DownloadWithRetry -Url $vcpkgToolUrl -OutFile "$vcpkgRootDir\vcpkg.exe"

Write-Host ""

if (-not $downloadSucceeded)
{
    Write-Error "Downloading vcpkg.exe failed. Please check your internet connection, or consider downloading a recent vcpkg.exe from https://github.com/microsoft/vcpkg-tool with a browser."
    throw
}

& "$vcpkgRootDir\vcpkg.exe" version --disable-metrics

if ($disableMetrics)
{
    Set-Content -Value "" -Path "$vcpkgRootDir\vcpkg.disable-metrics" -Force
}
elseif (-Not (Test-Path "$vcpkgRootDir\vcpkg.disable-metrics"))
{
    # Note that we intentionally leave any existing vcpkg.disable-metrics; once a user has
    # opted out they should stay opted out.
    Write-Host @"
Telemetry
---------
vcpkg collects usage data in order to help us improve your experience.
The data collected by Microsoft is anonymous.
You can opt-out of telemetry by re-running the bootstrap-vcpkg script with -disableMetrics,
passing --disable-metrics to vcpkg on the command line,
or by setting the VCPKG_DISABLE_METRICS environment variable.

Read more about vcpkg telemetry at https://learn.microsoft.com/vcpkg/about/privacy
Read the Microsoft Privacy Statement at https://go.microsoft.com/fwlink/?LinkId=521839
"@
}
