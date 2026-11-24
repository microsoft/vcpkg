#Requires -Version 7.0
param(
    [Parameter(Mandatory)]
    [string]$TestRoot
)

$ErrorActionPreference = 'Stop'
$writer = Join-Path $PSScriptRoot 'Write-ReviewIndex.ps1'
$root = Join-Path $TestRoot "index-test-$([guid]::NewGuid().ToString('N'))"
$reviews = Join-Path $root 'reviews'
[IO.Directory]::CreateDirectory($reviews) | Out-Null

$sticky = @('approve', 'approve-with-notes', 'needs-maintainer', 'request-changes', 'unknown', 'failed')
$clear = @('approved-no-autocomplete', 'pending', 'auto-complete', 'waiting-for-contributor',
    'team-review', 'skipped', 'draft', 'retained')
$verdicts = @('approve', 'approve-with-notes', 'request-changes', 'unknown')
$results = @()
$number = 900
foreach ($status in ($sticky + $clear)) {
    ++$number
    $prDir = Join-Path $reviews "pr-$number"
    [IO.Directory]::CreateDirectory($prDir) | Out-Null
    [IO.File]::WriteAllText((Join-Path $prDir 'report.md'), 'report')
    $verdict = if ($status -in $verdicts) { $status } else { 'request-changes' }
    $result = @{
        verdict = $verdict
        reviewedHeadSha = 'a' * 40
        ports = @()
        containers = @()
        blockingRules = @('LAY-005', 'DEP-003', 'LAY-005')
    }
    [IO.File]::WriteAllText((Join-Path $prDir 'result.json'), ($result | ConvertTo-Json))
    $row = @{
        number = $number
        candidate = $status -notin @('draft', 'retained')
        ports = @()
    }
    if ($status -notin $verdicts) {
        $row.status = $status
        if ($status -in @('needs-maintainer', 'failed', 'skipped')) {
            $row.reason = 'test'
        }
    }
    $results += $row
}
$resultsPath = Join-Path $root 'results.json'
[IO.File]::WriteAllText($resultsPath, (ConvertTo-Json -InputObject $results -Depth 5))
$indexPath = Join-Path $reviews 'index.md'
$standaloneMarker = Join-Path $reviews 'pr-901' 'fixing'
[IO.File]::WriteAllText($standaloneMarker, '')
& $writer -RefreshFixingReviewsRoot $reviews -FixingPrNumber 901
if ((Test-Path -LiteralPath $indexPath) -or -not (Test-Path -LiteralPath $standaloneMarker -PathType Leaf)) {
    throw 'Refresh for a standalone review must preserve the marker without creating an index.'
}
Remove-Item -LiteralPath $standaloneMarker

& $writer -ReviewsRoot $reviews -ResultsPath $resultsPath -DiscoveryDate '2026-01-01'

$snapshot = [IO.File]::ReadAllText($indexPath) -split "`n"
$number = 900
foreach ($status in ($sticky + $clear)) {
    ++$number
    $statusEntry = @($snapshot | Where-Object { $_ -match "^- \[#$number\]\(" })[-1]
    $hasRules = $statusEntry.EndsWith(' - blocking rules: `DEP-003`, `LAY-005`', [StringComparison]::Ordinal)
    if ($hasRules -ne ($status -in $verdicts)) {
        throw "Unexpected blocking rules display for ${status}: $statusEntry"
    }
}

$number = 900
foreach ($status in ($sticky + $clear)) {
    ++$number
    $marker = Join-Path $reviews "pr-$number" 'fixing'
    [IO.File]::WriteAllText($marker, '')
    & $writer -RefreshFixingReviewsRoot $reviews -FixingPrNumber $number
    $before = [IO.File]::ReadAllText($indexPath)
    & $writer -RefreshFixingReviewsRoot $reviews -FixingPrNumber $number
    if ([IO.File]::ReadAllText($indexPath) -cne $before) {
        throw "Refresh is not idempotent for $status."
    }
    $entry = @($before -split "`n" | Where-Object { $_ -match "^- (?:✨ )?\[#$number\]\(" })
    $expectedEntries = if ($status -in @('draft', 'retained')) { 1 } else { 2 }
    if ($entry.Count -ne $expectedEntries) {
        throw "Unexpected number of notice and status entries for $status."
    }
    $statusEntry = $entry[-1]
    $hasSparkles = $statusEntry.StartsWith("- ✨ ")
    if ($hasSparkles -ne ($status -in $sticky)) {
        throw "Unexpected fixing display for ${status}: $statusEntry"
    }
    if (-not (Test-Path -LiteralPath $marker)) {
        throw "Refresh removed the marker for $status."
    }
}

$waitingNumber = 900 + $sticky.Count + [array]::IndexOf($clear, 'waiting-for-contributor') + 1
$text = [IO.File]::ReadAllText($indexPath)
$waitingEntry = @($text -split "`n" | Where-Object { $_ -match "^- \[#$waitingNumber\]\(.* - \[report\]" })[-1]
if (-not $waitingEntry) { throw 'Missing waiting-for-contributor status entry.' }
[IO.File]::WriteAllText($indexPath, $text.Replace($waitingEntry, $waitingEntry.Insert(2, '✨ ')))
& $writer -RefreshFixingReviewsRoot $reviews -FixingPrNumber $waitingNumber
if ([IO.File]::ReadAllText($indexPath) -cne $text) {
    throw 'Refresh did not remove a stale non-sticky indicator.'
}

$beforeSnapshot = [IO.File]::ReadAllText($indexPath)
& $writer -ReviewsRoot $reviews -ResultsPath $resultsPath -DiscoveryDate '2026-01-01'
if ([IO.File]::ReadAllText($indexPath) -cne $beforeSnapshot) {
    throw 'Refresh and snapshot display different fixing states.'
}
$number = 900
foreach ($status in ($sticky + $clear)) {
    ++$number
    $marker = Join-Path $reviews "pr-$number" 'fixing'
    if ((Test-Path -LiteralPath $marker) -ne ($status -in $sticky)) {
        throw "Unexpected snapshot marker retention for $status."
    }
}

$duplicate = '- [#901](https://github.com/microsoft/vcpkg/pull/901)'
[IO.File]::AppendAllText($indexPath, "$duplicate`n")
$beforeFailure = [IO.File]::ReadAllText($indexPath)
try {
    & $writer -RefreshFixingReviewsRoot $reviews -FixingPrNumber 901
    throw 'Expected duplicate entry failure.'
}
catch {
    if ($_.Exception.Message -notmatch 'Expected exactly one index entry.*found 2') { throw }
}
if ([IO.File]::ReadAllText($indexPath) -cne $beforeFailure) {
    throw 'Failed refresh modified the index.'
}
if (-not (Test-Path -LiteralPath (Join-Path $reviews 'pr-901' 'fixing'))) {
    throw 'Failed refresh removed a pre-existing marker.'
}

$missingDir = Join-Path $reviews 'pr-999'
[IO.Directory]::CreateDirectory($missingDir) | Out-Null
$marker = Join-Path $missingDir 'fixing'
[IO.File]::WriteAllText($marker, '')
try {
    & $writer -RefreshFixingReviewsRoot $reviews -FixingPrNumber 999
    throw 'Expected missing entry failure.'
}
catch {
    if ($_.Exception.Message -notmatch 'Expected exactly one index entry.*found 0') { throw }
    Remove-Item -LiteralPath $marker
}
if (Test-Path -LiteralPath $marker) {
    throw 'Failed fix start left its new marker behind.'
}

[IO.File]::WriteAllText((Join-Path $reviews 'pr-901' 'result.json'), (@{
    verdict = 'approve'
    reviewedHeadSha = 'a' * 40
    blockingRules = @('F2 (DEP-003)')
} | ConvertTo-Json))
try {
    & $writer -ReviewsRoot $reviews -ResultsPath $resultsPath -DiscoveryDate '2026-01-01'
    throw 'Expected invalid blockingRules failure.'
}
catch {
    if ($_.Exception.Message -notmatch 'Invalid blockingRules array') { throw }
}

Write-Output "Passed index refresh tests: $root"
