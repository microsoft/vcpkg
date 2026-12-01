[CmdletBinding()]
param(
    $badParam,
    [Parameter(Mandatory=$False)][switch]$win64 = $false,
    [Parameter(Mandatory=$False)][string]$withVSPath = "",
    [Parameter(Mandatory=$False)][string]$withWinSDK = "",
    [Parameter(Mandatory=$False)][switch]$disableMetrics = $false
)
Set-StrictMode -Version Latest
# Powershell2-compatible way of forcing named-parameters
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

function Test-NoProxyIpNetwork
{
    param(
        [Parameter(Mandatory=$true)][System.Net.IPAddress]$NetworkAddress,
        [Parameter(Mandatory=$true)][int]$PrefixLength,
        [Parameter(Mandatory=$true)][System.Net.IPAddress]$RequestAddress
    )

    $networkBytes = $NetworkAddress.GetAddressBytes()
    $requestBytes = $RequestAddress.GetAddressBytes()
    if ($networkBytes.Length -ne $requestBytes.Length -or $PrefixLength -lt 0 -or $PrefixLength -gt ($networkBytes.Length * 8))
    {
        return $false
    }

    $fullByteCount = [int]($PrefixLength / 8)
    for ($index = 0; $index -lt $fullByteCount; $index++)
    {
        if ($networkBytes[$index] -ne $requestBytes[$index])
        {
            return $false
        }
    }

    $remainingBits = $PrefixLength - ($fullByteCount * 8)
    if ($remainingBits -gt 0)
    {
        $mask = (255 -shl (8 - $remainingBits)) -band 255
        if (($networkBytes[$fullByteCount] -band $mask) -ne ($requestBytes[$fullByteCount] -band $mask))
        {
            return $false
        }
    }

    return $true
}

function Test-NoProxyBypass
{
    param(
        [string]$NoProxy,
        [Parameter(Mandatory=$true)][uri]$RequestUri
    )

    if ([string]::IsNullOrWhiteSpace($NoProxy))
    {
        return $false
    }

    $requestHost = $RequestUri.IdnHost.TrimEnd('.').ToLowerInvariant()
    $requestAddress = $null
    $requestIsIpAddress = [System.Net.IPAddress]::TryParse($requestHost, [ref]$requestAddress)

    # Bare domains match the domain and its subdomains; '*.domain' matches only
    # subdomains. IP literals and CIDR ranges are compared as addresses.
    foreach ($rawEntry in $NoProxy.Split([char[]]@(',', ';')))
    {
        $entry = $rawEntry.Trim()
        if ([string]::IsNullOrEmpty($entry))
        {
            continue
        }

        if ($entry -eq '*')
        {
            return $true
        }

        $schemeSeparator = $entry.IndexOf('://', [System.StringComparison]::Ordinal)
        if ($schemeSeparator -ge 0)
        {
            $entryScheme = $entry.Substring(0, $schemeSeparator)
            if (($entryScheme -ine 'http' -and $entryScheme -ine 'https') -or $RequestUri.Scheme -ine $entryScheme)
            {
                continue
            }
            $entry = $entry.Substring($schemeSeparator + 3)
        }

        if ($entry -ieq '<local>')
        {
            if (-not $requestIsIpAddress -and $requestHost.IndexOf('.') -lt 0)
            {
                return $true
            }
            continue
        }

        $slashIndex = $entry.LastIndexOf('/')
        if ($slashIndex -ge 0)
        {
            $networkText = $entry.Substring(0, $slashIndex)
            $prefixText = $entry.Substring($slashIndex + 1)
            if ($networkText.StartsWith('[') -and $networkText.EndsWith(']'))
            {
                $networkText = $networkText.Substring(1, $networkText.Length - 2)
            }

            $networkAddress = $null
            $prefixLength = -1
            if ($requestIsIpAddress -and
                [System.Net.IPAddress]::TryParse($networkText, [ref]$networkAddress) -and
                [int]::TryParse($prefixText, [System.Globalization.NumberStyles]::None, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$prefixLength) -and
                (Test-NoProxyIpNetwork -NetworkAddress $networkAddress -PrefixLength $prefixLength -RequestAddress $requestAddress))
            {
                return $true
            }
            continue
        }

        $hostText = $entry
        $portSpecified = $false
        $entryPort = -1
        if ($entry.StartsWith('['))
        {
            $closingBracket = $entry.IndexOf(']')
            if ($closingBracket -lt 0)
            {
                continue
            }

            $hostText = $entry.Substring(1, $closingBracket - 1)
            $portSuffix = $entry.Substring($closingBracket + 1)
            if (-not [string]::IsNullOrEmpty($portSuffix))
            {
                if (-not $portSuffix.StartsWith(':') -or
                    -not [int]::TryParse($portSuffix.Substring(1), [System.Globalization.NumberStyles]::None, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$entryPort) -or
                    $entryPort -lt 0 -or $entryPort -gt 65535)
                {
                    continue
                }
                $portSpecified = $true
            }
        }
        else
        {
            $entryAddress = $null
            if ([System.Net.IPAddress]::TryParse($entry, [ref]$entryAddress))
            {
                if ($requestIsIpAddress -and
                    (Test-NoProxyIpNetwork -NetworkAddress $entryAddress -PrefixLength ($entryAddress.GetAddressBytes().Length * 8) -RequestAddress $requestAddress))
                {
                    return $true
                }
                continue
            }

            $firstColon = $entry.IndexOf(':')
            $lastColon = $entry.LastIndexOf(':')
            if ($lastColon -ge 0)
            {
                if ($firstColon -ne $lastColon)
                {
                    continue
                }

                $hostText = $entry.Substring(0, $lastColon)
                if (-not [int]::TryParse($entry.Substring($lastColon + 1), [System.Globalization.NumberStyles]::None, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$entryPort) -or
                    $entryPort -lt 0 -or $entryPort -gt 65535)
                {
                    continue
                }
                $portSpecified = $true
            }
        }

        $hostText = $hostText.TrimEnd('.')
        if ([string]::IsNullOrEmpty($hostText))
        {
            continue
        }

        $entryAddress = $null
        if ([System.Net.IPAddress]::TryParse($hostText, [ref]$entryAddress))
        {
            if ($requestIsIpAddress -and
                (-not $portSpecified -or $entryPort -eq $RequestUri.Port) -and
                (Test-NoProxyIpNetwork -NetworkAddress $entryAddress -PrefixLength ($entryAddress.GetAddressBytes().Length * 8) -RequestAddress $requestAddress))
            {
                return $true
            }
            continue
        }

        if ($requestIsIpAddress)
        {
            continue
        }

        $hasWildcard = $hostText.IndexOf('*') -ge 0
        if ($hostText.StartsWith('.'))
        {
            $hostText = $hostText.Substring(1)
        }

        # Convert IDN labels through Uri while preserving '*' as a host-pattern
        # wildcard; this avoids interpreting NO_PROXY input as a regular expression.
        $candidateBuilder = New-Object System.Text.StringBuilder
        $wildcardTokens = @()
        # Avoid replacing a token that was already present literally in the host.
        $wildcardPrefix = 'vcpkgwildcardtoken'
        while ($hostText.IndexOf($wildcardPrefix, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)
        {
            $wildcardPrefix += 'x'
        }
        for ($index = 0; $index -lt $hostText.Length; $index++)
        {
            if ($hostText[$index] -eq '*')
            {
                $wildcardToken = $wildcardPrefix + $wildcardTokens.Count + 'token'
                $wildcardTokens += $wildcardToken
                [void]$candidateBuilder.Append($wildcardToken)
            }
            else
            {
                [void]$candidateBuilder.Append($hostText[$index])
            }
        }

        $hostUri = $null
        if (-not [uri]::TryCreate(('http://' + $candidateBuilder.ToString() + '/'), [System.UriKind]::Absolute, [ref]$hostUri) -or $null -eq $hostUri)
        {
            continue
        }
        if (-not [string]::IsNullOrEmpty($hostUri.UserInfo) -or
            -not [string]::IsNullOrEmpty($hostUri.Query) -or
            -not [string]::IsNullOrEmpty($hostUri.Fragment) -or
            $hostUri.AbsolutePath -ne '/')
        {
            # Uri also accepts user-info, query, and path syntax in an
            # authority. NO_PROXY entries here must be host patterns only.
            continue
        }

        $hostPattern = $hostUri.IdnHost.TrimEnd('.').ToLowerInvariant()
        foreach ($wildcardToken in $wildcardTokens)
        {
            $hostPattern = $hostPattern.Replace($wildcardToken, '*')
        }

        if ($portSpecified -and $entryPort -ne $RequestUri.Port)
        {
            continue
        }

        if ($hasWildcard)
        {
            # NO_PROXY uses host patterns, not regular expressions. Escape all
            # wildcard metacharacters, then enable only the '*' syntax.
            $wildcardEscape = [string][char]96
            $escapedPattern = [System.Management.Automation.WildcardPattern]::Escape($hostPattern).Replace(($wildcardEscape + '*'), '*')
            $wildcardMatcher = [System.Management.Automation.WildcardPattern]::new($escapedPattern, [System.Management.Automation.WildcardOptions]::IgnoreCase)
            if ($wildcardMatcher.IsMatch($requestHost))
            {
                return $true
            }
        }
        elseif ($requestHost.Equals($hostPattern, [System.StringComparison]::OrdinalIgnoreCase) -or
            $requestHost.EndsWith(('.' + $hostPattern), [System.StringComparison]::OrdinalIgnoreCase))
        {
            return $true
        }
    }

    return $false
}

function New-BootstrapWebClient
{
    param([Parameter(Mandatory=$true)][uri]$RequestUri)

    $webClient = New-Object System.Net.WebClient

    # Decide NO_PROXY matches before choosing a PowerShell/.NET proxy path so
    # Windows PowerShell and PowerShell 7 apply the same host rules.
    if (Test-NoProxyBypass -NoProxy $env:NO_PROXY -RequestUri $RequestUri)
    {
        $webClient.Proxy = $null
        return $webClient
    }

    # Modern .NET selects the scheme-specific proxy (or ALL_PROXY) through its
    # default proxy. Windows PowerShell/.NET Framework does not, so keep the
    # explicit bridge below for the legacy entry point.
    if ($PSVersionTable.PSVersion.Major -ge 6)
    {
        return $webClient
    }

    $systemProxy = [System.Net.WebRequest]::DefaultWebProxy
    if ($null -ne $systemProxy)
    {
        $webClient.Proxy = $systemProxy
        if ($systemProxy -is [System.Net.WebProxy])
        {
            $systemProxy.Credentials = [System.Net.CredentialCache]::DefaultNetworkCredentials
        }
    }

    if ($RequestUri.Scheme -eq 'https')
    {
        $proxyEnvironmentVariable = 'HTTPS_PROXY'
    }
    elseif ($RequestUri.Scheme -eq 'http')
    {
        $proxyEnvironmentVariable = 'HTTP_PROXY'
    }
    else
    {
        return $webClient
    }

    $proxyAddress = [System.Environment]::GetEnvironmentVariable($proxyEnvironmentVariable)
    if ([string]::IsNullOrWhiteSpace($proxyAddress))
    {
        $proxyEnvironmentVariable = 'ALL_PROXY'
        $proxyAddress = [System.Environment]::GetEnvironmentVariable($proxyEnvironmentVariable)
    }
    if ([string]::IsNullOrWhiteSpace($proxyAddress))
    {
        return $webClient
    }

    try
    {
        $proxyAddress = $proxyAddress.Trim()
        $proxyUri = $null
        $proxyUriIsValid = [System.Uri]::TryCreate($proxyAddress, [System.UriKind]::Absolute, [ref]$proxyUri)
        if (-Not $proxyUriIsValid -or $null -eq $proxyUri -or [string]::IsNullOrEmpty($proxyUri.Host))
        {
            $proxyUri = $null
            $proxyUriIsValid = [System.Uri]::TryCreate("http://$proxyAddress", [System.UriKind]::Absolute, [ref]$proxyUri)
        }
        if (-Not $proxyUriIsValid -or $null -eq $proxyUri -or [string]::IsNullOrEmpty($proxyUri.Host))
        {
            throw "The $proxyEnvironmentVariable value is not a valid proxy URI."
        }

        $proxyUserInfo = $proxyUri.UserInfo
        $proxyUriBuilder = New-Object -TypeName System.UriBuilder -ArgumentList $proxyUri
        $proxyUriBuilder.UserName = ""
        $proxyUriBuilder.Password = ""
        $proxy = New-Object -TypeName System.Net.WebProxy -ArgumentList $proxyUriBuilder.Uri

        if ([string]::IsNullOrEmpty($proxyUserInfo))
        {
            $proxy.Credentials = [System.Net.CredentialCache]::DefaultNetworkCredentials
        }
        else
        {
            $proxyCredentials = [System.Uri]::UnescapeDataString($proxyUserInfo)
            $separator = $proxyCredentials.IndexOf(':')
            if ($separator -lt 0)
            {
                $proxyUserName = $proxyCredentials
                $proxyPassword = ""
            }
            else
            {
                $proxyUserName = $proxyCredentials.Substring(0, $separator)
                $proxyPassword = $proxyCredentials.Substring($separator + 1)
            }
            $proxy.Credentials = New-Object -TypeName System.Net.NetworkCredential -ArgumentList @($proxyUserName, $proxyPassword)
        }

        $webClient.Proxy = $proxy
    }
    catch
    {
        # WebClient retains the Windows proxy configuration unless the environment proxy is usable.
        Write-Warning "Could not configure $proxyEnvironmentVariable; falling back to Windows proxy settings."
    }

    return $webClient
}

function Invoke-DownloadWithRetry
{
    param(
        [Parameter(Mandatory=$true)][string]$Url,
        [Parameter(Mandatory=$true)][string]$OutFile
    )

    # Prefer the named enum member when this .NET runtime provides it. Older
    # .NET Framework versions can still accept TLS 1.2 through its numeric value.
    if ([System.Enum]::IsDefined([System.Net.SecurityProtocolType], 'Tls12'))
    {
        $tls12Protocol = [System.Net.SecurityProtocolType]::Tls12
    }
    else
    {
        $tls12Protocol = [System.Net.SecurityProtocolType]3072
    }

    $currentSecurityProtocols = [int][System.Net.ServicePointManager]::SecurityProtocol
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]($currentSecurityProtocols -bor [int]$tls12Protocol)

    $tempFile = "$OutFile.part"
    Remove-Item -Path $tempFile -ErrorAction SilentlyContinue

    $maxAttempts = 3
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++)
    {
        try
        {
            $webClient = New-BootstrapWebClient -RequestUri $Url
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
