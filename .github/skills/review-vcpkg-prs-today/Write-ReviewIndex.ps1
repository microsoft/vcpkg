<#
.SYNOPSIS
Writes index.md for an initial review run or a refresh.

.DESCRIPTION
Renders status groups, report links, candidate coverage (including auto-complete
as skipped), competing ports among candidates, and candidates with no changed
ports. For reviewed PRs, it reads verdicts from pr-<number>/result.json next to
report.md. It creates ReviewsRoot if needed and does not read an existing index
or query GitHub.

.PARAMETER ReviewsRoot
The fixed directory for the index and per-PR reports.

.PARAMETER ResultsPath
A coordinator-owned JSON array of live run state, with one row per PR:
  number: positive integer PR number.
  candidate: boolean indicating membership in the live candidate search;
             must be false for draft and retained rows and true otherwise.
  ports: array of changed port names; use [] if no ports changed.
  status: optional; omit (or null) for reviewed candidates so the verdict is
          read from pr-<number>/result.json. Otherwise supply one of
          auto-complete, pending, draft, skipped, failed, or retained.
  reason: required for skipped and failed; optional for retained (defaults to
          the verdict in pr-<number>/result.json when usable; warns and omits
          the annotation if the sidecar cannot be read or is invalid).
          Omit for routine verdict verification.
Exclude merged and closed PRs. At the start of a first run, supply pending
rows for candidates that need review; no reports need to exist for those rows.

.PARAMETER DiscoveryDate
The date used to calculate the 30-day GitHub search cutoff.
#>

#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$ReviewsRoot,

    [Parameter(Mandatory)]
    [string]$ResultsPath,

    [datetime]$DiscoveryDate = (Get-Date)
)

$ErrorActionPreference = 'Stop'
$ReviewsRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($ReviewsRoot)
$verdicts = @('approve', 'approve-with-notes', 'request-changes', 'unknown')
$overrideStatuses = @('auto-complete', 'pending', 'draft', 'skipped', 'failed', 'retained')
$nonCandidateStatuses = @('draft', 'retained')
$statuses = $verdicts + $overrideStatuses
$results = Get-Content -LiteralPath $ResultsPath -Raw | ConvertFrom-Json -NoEnumerate
if ($results -isnot [array]) {
    throw 'Review results must be a JSON array.'
}

function Read-PrResult {
    param(
        [Parameter(Mandatory)]
        [int]$Number,

        [Parameter(Mandatory)]
        [string]$Path
    )

    $data = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -NoEnumerate
    if ($null -eq $data -or $data.verdict -cnotin $verdicts) {
        throw [System.IO.InvalidDataException]::new("Invalid or missing verdict in ${Path} for PR #${Number}.")
    }
    if ($data.reviewedHeadSha -isnot [string] -or $data.reviewedHeadSha -cnotmatch '^[0-9a-f]{40}$') {
        throw [System.IO.InvalidDataException]::new("Invalid or missing reviewedHeadSha in ${Path} for PR #${Number}.")
    }
    if ($null -ne $data.ports -and $data.ports -isnot [array]) {
        throw [System.IO.InvalidDataException]::new("Invalid ports array in ${Path} for PR #${Number}.")
    }
    if ($null -ne $data.containers -and $data.containers -isnot [array]) {
        throw [System.IO.InvalidDataException]::new("Invalid containers array in ${Path} for PR #${Number}.")
    }
    return $data
}

$seen = [System.Collections.Generic.HashSet[int]]::new()
$resolved = [System.Collections.Generic.List[pscustomobject]]::new()
foreach ($result in $results) {
    if ($null -eq $result -or
        ($result.number -isnot [int] -and $result.number -isnot [long]) -or
        $result.number -le 0 -or $result.number -gt [int]::MaxValue -or
        !$seen.Add([int]$result.number)) {
        throw "Invalid or duplicate PR number: $($result.number)"
    }
    $number = [int]$result.number
    if ($result.candidate -isnot [bool] -or $result.ports -isnot [array]) {
        throw "Invalid candidate flag or ports for PR #${number}."
    }
    foreach ($port in $result.ports) {
        if ($port -isnot [string] -or [string]::IsNullOrWhiteSpace($port) -or
            $port -in @('.', '..') -or $port -match '[\r\n\t /\\`]') {
            throw "Invalid port name for PR #${number}: $port"
        }
    }

    $resultJsonPath = Join-Path $ReviewsRoot "pr-$number" 'result.json'
    $hasResultJson = Test-Path -LiteralPath $resultJsonPath -PathType Leaf
    $explicitStatus = $result.status
    $reason = $result.reason

    if ($null -eq $explicitStatus -or ($explicitStatus -is [string] -and $explicitStatus -eq '')) {
        if (!$hasResultJson) {
            throw "Missing status and pr-$number/result.json for PR #${number}."
        }
        $prResult = Read-PrResult -Number $number -Path $resultJsonPath
        $effectiveStatus = $prResult.verdict
    }
    else {
        if ($explicitStatus -isnot [string] -or $explicitStatus -cnotin $overrideStatuses) {
            throw "Invalid status for PR #${number}: $explicitStatus"
        }
        $effectiveStatus = $explicitStatus
        if ($effectiveStatus -eq 'retained' -and [string]::IsNullOrWhiteSpace($reason) -and $hasResultJson) {
            try {
                $prResult = Read-PrResult -Number $number -Path $resultJsonPath
                $reason = $prResult.verdict
            }
            catch [System.ArgumentException], [System.InvalidOperationException], [System.IO.InvalidDataException], [System.IO.IOException], [System.UnauthorizedAccessException], [System.Management.Automation.ItemNotFoundException] {
                Write-Warning "Omitting prior verdict for retained PR #${number} (${resultJsonPath}): $($_.Exception.Message)"
            }
        }
    }

    if ($effectiveStatus -in $nonCandidateStatuses -and $result.candidate) {
        throw "PR #${number} with status '$effectiveStatus' must have candidate=false."
    }
    if ($effectiveStatus -notin $nonCandidateStatuses -and !$result.candidate) {
        throw "PR #${number} with status '$effectiveStatus' must have candidate=true."
    }

    if (($effectiveStatus -in @('skipped', 'failed') -and [string]::IsNullOrWhiteSpace($reason)) -or
        ($null -ne $reason -and ($reason -isnot [string] -or $reason -match '[\r\n]'))) {
        throw "Invalid or missing status reason for PR #${number}."
    }

    $resolved.Add([pscustomobject]@{
        number    = $number
        status    = $effectiveStatus
        candidate = $result.candidate
        ports     = $result.ports
        reason    = $reason
    })
}

$results = @($resolved | Sort-Object number)
$candidates = @($results | Where-Object candidate)
$reviewed = @($candidates | Where-Object status -In $verdicts).Count
$pending = @($candidates | Where-Object status -EQ 'pending').Count
$skipped = @($candidates | Where-Object status -In @('skipped', 'auto-complete')).Count
$failed = @($candidates | Where-Object status -EQ 'failed').Count
$date = $DiscoveryDate.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
$cutoff = $DiscoveryDate.AddDays(-30).ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)

$lines = [System.Collections.Generic.List[string]]::new()
$lines.AddRange([string[]]@(
    "# vcpkg PR reviews - $date"
    ''
    ('Discovery: open, non-draft `microsoft/vcpkg` pull requests updated on or after {0}.' -f $cutoff)
    ''
    "**Coverage:** $($candidates.Count) candidates; $reviewed reviewed, $pending pending, $skipped skipped, $failed failed."
))

foreach ($status in $statuses) {
    $lines.AddRange([string[]]@('', "## $status", ''))
    $group = @($results | Where-Object status -EQ $status)
    if (!$group.Count) {
        $lines.Add('None.')
    }
    foreach ($result in $group) {
        $number = $result.number
        $relative = "pr-$number/report.md"
        $prLink = "https://github.com/microsoft/vcpkg/pull/$number"
        $hasReport = Test-Path -LiteralPath (Join-Path $ReviewsRoot "pr-$number" 'report.md') -PathType Leaf
        if ($status -in $verdicts -and !$hasReport) {
            throw "Missing report for PR #${number}: $relative"
        }
        $reportLink = $hasReport -and $status -notin @('pending', 'failed')
        $entry = "- [#$number]($prLink)"
        if ($result.ports.Count) {
            $ports = ($result.ports | Sort-Object -Unique) -join ', '
            if ($reportLink) {
                $entry += " - [$ports]($relative)"
            }
            else {
                $entry += " - $ports"
            }
        }
        elseif ($reportLink) {
            $entry += " - [report]($relative)"
        }
        if ($result.reason) {
            $entry += " ($($result.reason))"
        }
        $lines.Add($entry)
    }
}

$lines.AddRange([string[]]@('', '## Competing PRs by port', ''))
$ports = foreach ($result in $candidates) {
    foreach ($port in ($result.ports | Sort-Object -Unique)) {
        [pscustomobject]@{ Port = $port; Number = $result.number }
    }
}
$groups = @($ports | Group-Object Port | Where-Object Count -GT 1 | Sort-Object Name)
if (!$groups.Count) {
    $lines.Add('None.')
}
foreach ($group in $groups) {
    $links = $group.Group.Number | Sort-Object | ForEach-Object {
        "[#$_](https://github.com/microsoft/vcpkg/pull/$_)"
    }
    $lines.Add(('- `{0}`: {1}' -f $group.Name, ($links -join ', ')))
}

$lines.AddRange([string[]]@('', '## No modified port directories', ''))
$withoutPorts = @($candidates | Where-Object { !$_.ports.Count })
if (!$withoutPorts.Count) {
    $lines.Add('None.')
}
foreach ($result in $withoutPorts) {
    $number = $result.number
    $lines.Add("- [#$number](https://github.com/microsoft/vcpkg/pull/$number)")
}

[IO.Directory]::CreateDirectory($ReviewsRoot) | Out-Null
[IO.File]::WriteAllText((Join-Path $ReviewsRoot 'index.md'), ($lines -join "`n") + "`n")
