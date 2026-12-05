<#
.SYNOPSIS
Moves one or more PR entries to a target status section in an existing index.md.

.DESCRIPTION
Used by fix-reviewed-vcpkg-pr to mark PRs as 'fixing' in reviews/index.md
before starting fix work, without requiring a full GitHub refresh or manual
markdown editing. Preserves notice sections (Competing PRs by port, No modified
port directories), preserves report links, keeps sections sorted by PR number,
and recomputes the Coverage line. Exits cleanly as a no-op if index.md does not
exist.

.PARAMETER ReviewsRoot
Directory containing index.md.

.PARAMETER PrNumbers
One or more pull request numbers to move.

.PARAMETER Status
Target status section name (defaults to 'fixing').

.PARAMETER Reason
Optional short annotation appended in parentheses to moved entries.
#>

#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$ReviewsRoot,

    [Parameter(Mandatory)]
    [int[]]$PrNumbers,

    [ValidateSet(
        'approve', 'approve-with-notes', 'approved-no-autocomplete', 'needs-maintainer',
        'request-changes', 'unknown', 'fixing', 'pending', 'failed',
        'auto-complete', 'waiting-for-contributor', 'team-review', 'skipped', 'draft', 'retained'
    )]
    [string]$Status = 'fixing',

    [string]$Reason
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($null -ne $Reason -and $Reason -match '[\r\n]') {
    throw 'Reason must be a single line.'
}

$ReviewsRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($ReviewsRoot)
$indexPath = Join-Path $ReviewsRoot 'index.md'
if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) {
    ConvertTo-Json -InputObject ([pscustomobject]@{
        updated = $false
        reason  = "index.md not found at $indexPath"
        moved   = @()
    })
    return
}

$verdictStatuses = @('approve', 'approve-with-notes', 'request-changes', 'unknown')
$maintainerOnlyStatuses = @('approved-no-autocomplete', 'needs-maintainer')
$waitingStatuses = @('auto-complete', 'waiting-for-contributor', 'team-review')
$nonCandidateStatuses = @('draft', 'retained')
$allStatuses = @(
    'approve', 'approve-with-notes', 'approved-no-autocomplete', 'needs-maintainer',
    'request-changes', 'unknown', 'fixing', 'pending', 'failed',
    'auto-complete', 'waiting-for-contributor', 'team-review', 'skipped', 'draft', 'retained'
)

$rawLines = [IO.File]::ReadAllLines($indexPath)

# Parse into header + ordered sections (supports both '### <status>' and legacy '## <status>')
$header = [System.Collections.Generic.List[string]]::new()
$sections = [System.Collections.Generic.List[pscustomobject]]::new()
$currentSection = $null
$statusHeadingPrefix = '###'

foreach ($line in $rawLines) {
    if ($line -match '^(#{2,3}) (.+)$') {
        $prefix = $Matches[1]
        $name = $Matches[2].Trim()
        if ($name -in $allStatuses) {
            $statusHeadingPrefix = $prefix
        }
        $currentSection = [pscustomobject]@{
            prefix = $prefix
            name   = $name
            lines  = [System.Collections.Generic.List[string]]::new()
        }
        $sections.Add($currentSection)
    }
    elseif ($null -eq $currentSection) {
        $header.Add($line)
    }
    else {
        $currentSection.lines.Add($line)
    }
}

# Ensure target status section exists (insert in canonical order if missing)
$targetSection = $sections | Where-Object name -EQ $Status | Select-Object -First 1
if ($null -eq $targetSection) {
    $targetSection = [pscustomobject]@{
        prefix = $statusHeadingPrefix
        name   = $Status
        lines  = [System.Collections.Generic.List[string]]::new()
    }
    $targetSection.lines.Add('')
    $targetSection.lines.Add('None.')
    $targetIdx = [Array]::IndexOf($allStatuses, $Status)
    $inserted = $false
    for ($i = 0; $i -lt $sections.Count; $i++) {
        $secIdx = [Array]::IndexOf($allStatuses, $sections[$i].name)
        if ($secIdx -gt $targetIdx) {
            $sections.Insert($i, $targetSection)
            $inserted = $true
            break
        }
    }
    if (-not $inserted) {
        $sections.Add($targetSection)
    }
}

$prSet = [System.Collections.Generic.HashSet[int]]::new()
foreach ($n in $PrNumbers) { [void]$prSet.Add($n) }

$extracted = @{}
foreach ($sec in $sections) {
    if ($sec.name -notin $allStatuses) { continue }
    $remaining = [System.Collections.Generic.List[string]]::new()
    foreach ($line in $sec.lines) {
        if ($line -match '^- \[#(\d+)\]\(') {
            $num = [int]$Matches[1]
            if ($prSet.Contains($num)) {
                $extracted[$num] = $line
                continue
            }
        }
        $remaining.Add($line)
    }
    $sec.lines = $remaining
}

$moved = [System.Collections.Generic.List[int]]::new()
foreach ($num in ($PrNumbers | Sort-Object -Unique)) {
    if ($extracted.ContainsKey($num)) {
        $entry = $extracted[$num]
        if (-not [string]::IsNullOrWhiteSpace($Reason)) {
            $entry = ($entry -replace '\s+\([^)]*\)$', '') + " ($Reason)"
        }
        $moved.Add($num)
    }
    else {
        $prLink = "https://github.com/microsoft/vcpkg/pull/$num"
        $reportPath = Join-Path $ReviewsRoot "pr-$num" 'report.md'
        $entry = if (Test-Path -LiteralPath $reportPath -PathType Leaf) {
            "- [#$num]($prLink) - [report](pr-$num/report.md)"
        }
        else {
            "- [#$num]($prLink)"
        }
        if (-not [string]::IsNullOrWhiteSpace($Reason)) {
            $entry += " ($Reason)"
        }
        $moved.Add($num)
    }

    # Add to target section
    $targetSection.lines.Add($entry)
}

# Normalize each status section (remove/restore 'None.', sort entries by PR number)
foreach ($sec in $sections) {
    if ($sec.name -notin $allStatuses) { continue }
    $entries = [System.Collections.Generic.List[pscustomobject]]::new()
    foreach ($line in $sec.lines) {
        if ($line -match '^- \[#(\d+)\]\(') {
            $entries.Add([pscustomobject]@{ num = [int]$Matches[1]; line = $line })
        }
    }
    $normalized = [System.Collections.Generic.List[string]]::new()
    $normalized.Add('')
    if ($entries.Count -eq 0) {
        $normalized.Add('None.')
    }
    else {
        foreach ($e in ($entries | Sort-Object num)) {
            $normalized.Add($e.line)
        }
    }
    $sec.lines = $normalized
}

# Recompute Coverage line in header
$counts = @{}
foreach ($s in $allStatuses) { $counts[$s] = 0 }
foreach ($sec in $sections) {
    if ($sec.name -notin $allStatuses) { continue }
    $counts[$sec.name] = @($sec.lines | Where-Object { $_ -match '^- \[#\d+\]\(' }).Count
}

$reviewedCount = ($verdictStatuses | ForEach-Object { $counts[$_] } | Measure-Object -Sum).Sum
$maintainerOnlyCount = ($maintainerOnlyStatuses | ForEach-Object { $counts[$_] } | Measure-Object -Sum).Sum
$fixingCount = $counts['fixing']
$waitingCount = ($waitingStatuses | ForEach-Object { $counts[$_] } | Measure-Object -Sum).Sum
$pendingCount = $counts['pending']
$skippedCount = $counts['skipped']
$failedCount = $counts['failed']
$candidateTotal = $reviewedCount + $maintainerOnlyCount + $fixingCount + $waitingCount + $pendingCount + $skippedCount + $failedCount

$coverageLine = "**Coverage:** $candidateTotal candidates; $reviewedCount reviewed, $maintainerOnlyCount maintainer-only, $fixingCount fixing, $waitingCount waiting, $pendingCount pending, $skippedCount skipped, $failedCount failed."
for ($i = 0; $i -lt $header.Count; $i++) {
    if ($header[$i] -like '**Coverage:***') {
        $header[$i] = $coverageLine
        break
    }
}

# Trim trailing blank lines from header and rebuild document
while ($header.Count -gt 0 -and $header[$header.Count - 1] -eq '') {
    $header.RemoveAt($header.Count - 1)
}

$outLines = [System.Collections.Generic.List[string]]::new()
$outLines.AddRange($header)
foreach ($sec in $sections) {
    $outLines.Add('')
    $outLines.Add("$($sec.prefix) $($sec.name)")
    # Trim trailing blank lines from non-status sections too
    $secLines = $sec.lines
    while ($secLines.Count -gt 0 -and $secLines[$secLines.Count - 1] -eq '') {
        $secLines.RemoveAt($secLines.Count - 1)
    }
    $outLines.AddRange($secLines)
}

[IO.File]::WriteAllText($indexPath, ($outLines -join "`n") + "`n")

ConvertTo-Json -InputObject ([pscustomobject]@{
    updated = $true
    status  = $Status
    moved   = @($moved)
})
