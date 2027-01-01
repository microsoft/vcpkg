<#
.SYNOPSIS
Writes index.md for an initial review run or a refresh.

.DESCRIPTION
Renders maintainer notices (competing ports and PRs with no modified port
directories), maintainer-triage status groups, and below them waiting, skipped,
draft, and retained PRs. Each PR link shows the elapsed time for its status's
activity timestamp. For AI-reviewed PRs, it reads verdicts from
pr-<number>/result.json next to report.md and annotates incomplete validation
without changing the PR's verdict or SLA group. When pr-<number>/fixing exists, it
places U+2728 (sparkles) before the PR link while the PR remains in a
waiting-on-maintainer state, and removes pr-<number>/fixing once the PR
transitions to a maintainer-done state. Pending rows preserve the marker
without displaying it. It creates ReviewsRoot if
needed and does not read an existing index or query GitHub.

.PARAMETER ReviewsRoot
The fixed directory for the index and per-PR reports.

.PARAMETER ResultsPath
A coordinator-owned JSON array of live run state, with one row per PR:
  number: positive integer PR number.
  candidate: boolean indicating membership in the live candidate search;
             must be false for draft and retained rows and true otherwise.
  ports: array of changed port names; use [] if no ports changed.
  maintainerAttentionAt: timestamp for SLA-required rows.
  lastReplyAt: latest submitted review or comment timestamp, retained for
               classification and activity tracking.
  lastActivityAt: timestamp for non-SLA rows, including waiting-for-contributor
                  and draft.
  Supply timestamps as ISO 8601 strings and preserve them when changing status.
  Missing timestamps in older snapshots are shown as "age unknown".
  status: optional; omit (or null) to use the AI verdict read from
          pr-<number>/result.json. Otherwise supply one of
          approved-no-autocomplete, needs-maintainer, pending, failed,
          auto-complete, waiting-for-contributor, team-review, skipped, draft,
          or retained.
  reason: required for needs-maintainer, skipped, and failed; optional for
          approved-no-autocomplete, auto-complete, waiting-for-contributor,
          team-review, draft, and retained (for retained, defaults to the
          verdict in pr-<number>/result.json when usable; warns and omits the
          annotation if the sidecar cannot be read or is invalid). Omit for
          routine verdict verification.
  reviewIncompleteReason: optional single-line note on a verdict, waiting,
                          maintainer-only, or pending validation row with a
                          retained report and result. Omit when complete.
  retainedReview: optional boolean for waiting or maintainer-only rows. Set
                  to true only for a verified current or equivalent review.
Exclude merged and closed PRs. At the start of a first run, supply pending
rows for candidates that need review. Report and result files are required
only for verdict rows, rows with a reviewIncompleteReason, and verified
retained reviews. Every index entry links pr-<number>/report.md when it exists.
Coverage counts retained reviews both as reviewed and in their category, but
does not count pending validation retries as reviewed.

.PARAMETER DiscoveryDate
The date used to calculate the 30-day GitHub search cutoff.

.PARAMETER AsOf
The reference time for displayed ages (defaults to the current time).
#>

#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory, ParameterSetName = 'Snapshot')]
    [string]$ReviewsRoot,

    [Parameter(Mandatory, ParameterSetName = 'Snapshot')]
    [string]$ResultsPath,

    [Parameter(Mandatory, ParameterSetName = 'RefreshFixing')]
    [string]$RefreshFixingReviewsRoot,

    [Parameter(Mandatory, ParameterSetName = 'RefreshFixing')]
    [ValidateRange(1, [int]::MaxValue)]
    [int]$FixingPrNumber,

    [Parameter(ParameterSetName = 'Snapshot')]
    [datetime]$DiscoveryDate = (Get-Date),

    [Parameter(ParameterSetName = 'Snapshot')]
    [datetimeoffset]$AsOf = [datetimeoffset]::UtcNow
)

$ErrorActionPreference = 'Stop'
$fixingStickyStatuses = @(
    'approve', 'approve-with-notes', 'needs-maintainer', 'request-changes', 'unknown', 'failed'
)
$fixingClearStatuses = @(
    'approved-no-autocomplete', 'pending', 'auto-complete', 'waiting-for-contributor',
    'team-review', 'skipped', 'draft', 'retained'
)
if ($PSCmdlet.ParameterSetName -eq 'RefreshFixing') {
    $indexPath = Join-Path $RefreshFixingReviewsRoot 'index.md'
    $markerPath = Join-Path $RefreshFixingReviewsRoot "pr-$FixingPrNumber" 'fixing'
    if (-not (Test-Path -LiteralPath $markerPath -PathType Leaf)) {
        throw "Missing fixing marker: $markerPath"
    }
    if (-not (Test-Path -LiteralPath $indexPath)) {
        return
    }

    $lines = [System.Collections.Generic.List[string]]::new(
        [string[]](Get-Content -LiteralPath $indexPath)
    )
    $entryCount = 0
    $inStatusSections = $false
    $status = $null
    $changed = $false
    $sparkles = [char]::ConvertFromUtf32(0x2728)
    for ($i = 0; $i -lt $lines.Count; ++$i) {
        if ($lines[$i].StartsWith('## ')) {
            $inStatusSections = $lines[$i] -in @(
                '## SLA-required (Maintainer Triage)', '## Not SLA-required (Waiting / Retained)'
            )
            $status = $null
            continue
        }
        if ($inStatusSections -and $lines[$i].StartsWith('### ')) {
            $status = $lines[$i].Substring(4)
            continue
        }
        if ($inStatusSections -and $lines[$i] -match ("^-(?<prefix> (?:\((?:<1h|\d+[hd]|age unknown)\) )?)(?<fix>✨ )?\[#$FixingPrNumber\]\(")) {
            if ($status -notin ($fixingStickyStatuses + $fixingClearStatuses)) {
                throw "Invalid index status for PR #${FixingPrNumber}: $status"
            }
            $markerOffset = 1 + $Matches['prefix'].Length
            $hasFixing = -not [string]::IsNullOrEmpty($Matches['fix'])
            if ($status -in $fixingStickyStatuses -and -not $hasFixing) {
                $lines[$i] = $lines[$i].Insert($markerOffset, "$sparkles ")
                $changed = $true
            }
            elseif ($status -in $fixingClearStatuses -and $hasFixing) {
                $lines[$i] = $lines[$i].Remove($markerOffset, $sparkles.Length + 1)
                $changed = $true
            }
            ++$entryCount
        }
    }
    if ($entryCount -ne 1) {
        throw "Expected exactly one index entry for PR #${FixingPrNumber}; found $entryCount."
    }
    if (-not $changed) {
        return
    }

    $tempPath = "$indexPath.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllText($tempPath, ($lines -join "`n") + "`n")
        Move-Item -LiteralPath $tempPath -Destination $indexPath -Force
    }
    finally {
        Remove-Item -LiteralPath $tempPath -Force -ErrorAction SilentlyContinue
    }
    return
}

$ReviewsRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($ReviewsRoot)
$verdicts = @('approve', 'approve-with-notes', 'request-changes', 'unknown')
$maintainerOnlyStatuses = @('approved-no-autocomplete', 'needs-maintainer')
$triageOverrideStatuses = $maintainerOnlyStatuses + @('pending', 'failed')
$waitingStatuses = @('auto-complete', 'waiting-for-contributor', 'team-review')
$validationOverrideStatuses = $maintainerOnlyStatuses + $waitingStatuses + @('pending')
$otherStatuses = @('skipped', 'draft', 'retained')
$overrideStatuses = $triageOverrideStatuses + $waitingStatuses + $otherStatuses
$nonCandidateStatuses = @('draft', 'retained')
$reasonRequiredStatuses = @('needs-maintainer', 'skipped', 'failed')
$slaStatuses = @(
    'approve', 'approve-with-notes', 'approved-no-autocomplete', 'needs-maintainer',
    'request-changes', 'unknown', 'pending', 'failed'
)
$nonSlaStatuses = @(
    'auto-complete', 'waiting-for-contributor', 'team-review', 'skipped', 'draft', 'retained'
)
$statuses = $slaStatuses + $nonSlaStatuses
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

function Get-PrActivityTimestamp {
    param($Row, [string]$Status)

    $field = if ($Status -in $slaStatuses) {
        'maintainerAttentionAt'
    }
    else {
        'lastActivityAt'
    }
    $property = $Row.PSObject.Properties[$field]
    if (-not $property -or $null -eq $property.Value) {
        Write-Warning "Missing $field for PR #$($Row.number)."
        return $null
    }

    $value = $property.Value
    $timestamp = [datetimeoffset]::MinValue
    if ($value -is [datetime]) {
        $timestamp = [datetimeoffset]$value
    }
    elseif ($value -isnot [string] -or -not [datetimeoffset]::TryParse(
        $value, [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::AssumeUniversal, [ref]$timestamp
    )) {
        throw "Invalid $field for PR #$($Row.number): $value"
    }

    return $timestamp
}

function Format-PrAge {
    param($Timestamp)

    if ($null -eq $Timestamp) { return 'age unknown' }
    $age = $AsOf - $Timestamp
    if ($age.TotalDays -ge 1) { return "$([int][Math]::Floor($age.TotalDays))d" }
    if ($age.TotalHours -ge 1) { return "$([int][Math]::Floor($age.TotalHours))h" }
    return '<1h'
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
    $reviewIncompleteReason = $result.reviewIncompleteReason
    $retainedReview = $result.retainedReview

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

    $fixingMarkerPath = Join-Path $ReviewsRoot "pr-$number" 'fixing'
    $retainedValidation = $null -ne $reviewIncompleteReason -and $effectiveStatus -in $validationOverrideStatuses
    $isFixing = $false
    $clearFixing = $false
    if (Test-Path -LiteralPath $fixingMarkerPath -PathType Leaf) {
        if ($effectiveStatus -in $fixingStickyStatuses) {
            $isFixing = $true
        }
        elseif ($effectiveStatus -in $fixingClearStatuses -and $effectiveStatus -ne 'pending') {
            $clearFixing = $true
        }
    }

    if ($effectiveStatus -in $nonCandidateStatuses -and $result.candidate) {
        throw "PR #${number} with status '$effectiveStatus' must have candidate=false."
    }
    if ($effectiveStatus -notin $nonCandidateStatuses -and !$result.candidate) {
        throw "PR #${number} with status '$effectiveStatus' must have candidate=true."
    }

    if (($effectiveStatus -in $reasonRequiredStatuses -and [string]::IsNullOrWhiteSpace($reason)) -or
        ($null -ne $reason -and ($reason -isnot [string] -or $reason -match '[\r\n]'))) {
        throw "Invalid or missing status reason for PR #${number}."
    }
    if ($null -ne $reviewIncompleteReason -and (
            ($effectiveStatus -notin $verdicts -and !$retainedValidation) -or $reviewIncompleteReason -isnot [string] -or
            [string]::IsNullOrWhiteSpace($reviewIncompleteReason) -or $reviewIncompleteReason -match '[\r\n]'
        )) {
        throw "Invalid reviewIncompleteReason for PR #${number}; expected a single-line note on a verdict, waiting, maintainer-only, or pending validation row."
    }
    if ($result.PSObject.Properties['retainedReview'] -and (
            $retainedReview -isnot [bool] -or
            ($retainedReview -and $effectiveStatus -notin ($maintainerOnlyStatuses + $waitingStatuses))
        )) {
        throw "Invalid retainedReview for PR #${number}; expected a boolean, true only on a waiting or maintainer-only row."
    }
    $retainedVerdict = if ($retainedValidation -or $retainedReview) {
        (Read-PrResult -Number $number -Path $resultJsonPath).verdict
    }

    $timestamp = Get-PrActivityTimestamp -Row $result -Status $effectiveStatus
    $age = Format-PrAge -Timestamp $timestamp
    $reportRelative = "pr-$number/report.md"
    $hasReport = Test-Path -LiteralPath (Join-Path $ReviewsRoot "pr-$number" 'report.md') -PathType Leaf
    $resolved.Add([pscustomobject]@{
        number    = $number
        sortTimestamp = $timestamp ?? [datetimeoffset]::MaxValue
        age       = $age
        link      = "[#$number](https://github.com/microsoft/vcpkg/pull/$number)"
        agedLink  = "($age) [#$number](https://github.com/microsoft/vcpkg/pull/$number)"
        reportRelative = $reportRelative
        hasReport = $hasReport
        status    = $effectiveStatus
        candidate = $result.candidate
        ports     = $result.ports
        reason    = $reason
        reviewIncompleteReason = $reviewIncompleteReason
        retainedVerdict = $retainedVerdict
        fixing    = $isFixing
        fixingMarkerPath = $fixingMarkerPath
        clearFixing = $clearFixing
    })
}

$results = @($resolved | Sort-Object sortTimestamp, number)
$candidates = @($results | Where-Object candidate)
$reviewed = @($candidates | Where-Object {
    $_.status -in $verdicts -or ($_.retainedVerdict -and $_.status -ne 'pending')
})
$incomplete = @($reviewed | Where-Object reviewIncompleteReason).Count
$reviewCoverage = "$($reviewed.Count) reviewed"
if ($incomplete) {
    $reviewCoverage += " ($incomplete incomplete)"
}
$maintainerOnly = @($candidates | Where-Object status -In $maintainerOnlyStatuses).Count
$waiting = @($candidates | Where-Object status -In $waitingStatuses).Count
$pending = @($candidates | Where-Object status -EQ 'pending').Count
$skipped = @($candidates | Where-Object status -EQ 'skipped').Count
$failed = @($candidates | Where-Object status -EQ 'failed').Count
$date = $DiscoveryDate.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
$cutoff = $DiscoveryDate.AddDays(-30).ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)

$lines = [System.Collections.Generic.List[string]]::new()
$lines.AddRange([string[]]@(
    "# vcpkg PR reviews - $date"
    ''
    ('Discovery: open, non-draft `microsoft/vcpkg` pull requests updated on or after {0}.' -f $cutoff)
    ''
    "**Coverage:** $($candidates.Count) candidates; $reviewCoverage, $maintainerOnly maintainer-only, $waiting waiting, $pending pending, $skipped skipped, $failed failed."
))

$lines.AddRange([string[]]@('', '## Notices', '', '### Competing PRs by port', ''))
$ports = foreach ($result in $candidates) {
    foreach ($port in ($result.ports | Sort-Object -Unique)) {
        $link = $result.agedLink
        if ($result.hasReport) {
            $link += " ([report]($($result.reportRelative)))"
        }
        [pscustomobject]@{ Port = $port; Link = $link }
    }
}
$groups = @($ports | Group-Object Port | Where-Object Count -GT 1 | Sort-Object Name)
if (!$groups.Count) {
    $lines.Add('None.')
}
foreach ($group in $groups) {
    $lines.Add(('- `{0}`: {1}' -f $group.Name, ($group.Group.Link -join ', ')))
}

$lines.AddRange([string[]]@('', '### No modified port directories', ''))
$withoutPorts = @($candidates | Where-Object { !$_.ports.Count })
if (!$withoutPorts.Count) {
    $lines.Add('None.')
}
foreach ($result in $withoutPorts) {
    $entry = "- $($result.agedLink)"
    if ($result.hasReport) {
        $entry += " - [report]($($result.reportRelative))"
    }
    $lines.Add($entry)
}

function Add-StatusSection {
    param(
        [Parameter(Mandatory)]
        [string]$Status
    )

    $lines.AddRange([string[]]@('', "### $Status", ''))
    $group = @($results | Where-Object status -EQ $Status)
    if (!$group.Count) {
        $lines.Add('None.')
    }
    foreach ($result in $group) {
        $number = $result.number
        $relative = $result.reportRelative
        $hasReport = $result.hasReport
        if (($Status -in $verdicts -or $result.retainedVerdict) -and !$hasReport) {
            throw "Missing report for PR #${number}: $relative"
        }
        $reportLink = $hasReport
        # PRs /fix-reviewed-vcpkg-pr are working on fixing get a "sparkles" emoji
        $prefix = if ($result.fixing) { "`u{2728} " } else { '' }
        $entry = "- ($($result.age)) $prefix$($result.link)"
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
        if ($Status -eq 'pending' -and $result.retainedVerdict) {
            $entry += " (previous verdict: $($result.retainedVerdict))"
        }
        if ($result.reviewIncompleteReason) {
            $entry += " (review incomplete: $($result.reviewIncompleteReason))"
        }
        $lines.Add($entry)
    }
}

$lines.AddRange([string[]]@('', '## SLA-required (Maintainer Triage)'))
foreach ($status in $slaStatuses) {
    Add-StatusSection -Status $status
}

$lines.AddRange([string[]]@('', '## Not SLA-required (Waiting / Retained)'))
foreach ($status in $nonSlaStatuses) {
    Add-StatusSection -Status $status
}

[IO.Directory]::CreateDirectory($ReviewsRoot) | Out-Null
[IO.File]::WriteAllText((Join-Path $ReviewsRoot 'index.md'), ($lines -join "`n") + "`n")
foreach ($result in ($results | Where-Object clearFixing)) {
    Remove-Item -LiteralPath $result.fixingMarkerPath -Force -ErrorAction Stop
}
