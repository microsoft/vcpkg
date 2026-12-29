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
    }
    [IO.File]::WriteAllText((Join-Path $prDir 'result.json'), ($result | ConvertTo-Json))
    $row = @{
        number = $number
        candidate = $status -notin @('draft', 'retained')
        ports = @()
        maintainerAttentionAt = '2026-01-01T19:00:00Z'
        lastReplyAt = '2026-01-01T01:00:00+01:00'
        lastActivityAt = '2026-01-01T23:59:59Z'
    }
    if ($number -in @(901, 902)) {
        $row.ports = @('shared-port')
    }
    if ($number -eq 902) {
        $row.maintainerAttentionAt = '2026-01-01T18:59:00Z'
    }
    if ($status -eq 'request-changes') {
        $row.status = $null
        $row.reviewIncompleteReason = 'Android consumer could not run without a device'
    }
    if ($status -notin $verdicts) {
        $row.status = $status
        if ($status -in @('needs-maintainer', 'failed', 'skipped')) {
            $row.reason = 'test'
        }
    }
    $results += $row
}
$results += @{
    number = 998
    candidate = $false
    ports = @()
    status = 'draft'
    lastReplyAt = $null
    lastActivityAt = '2026-01-01T21:30:00Z'
}
$results += @{ number = 997; candidate = $false; ports = @(); status = 'draft'; lastActivityAt = '2026-01-01T21:45:00Z' }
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

$render = @{
    ReviewsRoot = $reviews
    ResultsPath = $resultsPath
    DiscoveryDate = '2026-01-01'
    AsOf = '2026-01-02T00:00:00Z'
}
& $writer @render
$initialIndex = [IO.File]::ReadAllText($indexPath)
if ($initialIndex -notmatch '\(2h\) \[#998\]\([^)]+\)') {
    throw 'Draft age must use the latest PR activity even when it has no replies.'
}
if ($initialIndex -notmatch '(?m)^- `shared-port`: \(5h\) \[#902\]\([^)]+\) \(\[report\]\(pr-902/report\.md\)\), \(5h\) \[#901\]\([^)]+\) \(\[report\]\(pr-901/report\.md\)\)$') {
    throw 'Competing PR notices must list the older PR first even when displayed ages match.'
}
$noPortsSection = (($initialIndex -split '(?m)^### No modified port directories\n\n', 2)[1] -split '(?m)^#', 2)[0]
if ($noPortsSection -notmatch '(?m)^- \(5h\) \[#903\]\([^)]+\) - \[report\]\(pr-903/report\.md\)$' -or
    $initialIndex -notmatch '(?m)^- \(5h\) \[#906\]\([^)]+\) - \[report\]\(pr-906/report\.md\) \(test\)$' -or
    $initialIndex -notmatch '(?m)^- \(5h\) \[#908\]\([^)]+\) - \[report\]\(pr-908/report\.md\)$') {
    throw 'Every PR entry with an existing report, including notices, pending, and failed rows, must link it.'
}
if ($initialIndex -notmatch '(?m)^### draft\n\n- \(2h\) \[#998\]\([^)]+\)\n- \(2h\) \[#997\]\([^)]+\)\n- \(<1h\) \[#913\]\(') {
    throw 'Drafts must sort oldest first by exact activity timestamp.'
}
if ($initialIndex -notmatch '(?m)^### request-changes\n\n- \(5h\) \[#904\]\([^)]+\) - \[report\]\(pr-904/report\.md\) \(review incomplete: Android consumer could not run without a device\)$' -or
    $initialIndex -notmatch '4 reviewed \(1 incomplete\).*1 skipped') {
    throw 'An incomplete review must stay in its verdict category with its report and count as reviewed, not skipped.'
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
    $entry = @($before -split "`n" | Where-Object { $_ -match "^- \([^)]+\) (?:✨ )?\[#$number\]\(" })
    $expectedEntries = if ($status -in @('draft', 'retained') -or $number -in @(901, 902)) { 1 } else { 2 }
    if ($entry.Count -ne $expectedEntries) {
        throw "Unexpected number of notice and status entries for $status."
    }
    $age = if ($status -in ($sticky + @('approved-no-autocomplete', 'pending'))) { '5h' } else { '<1h' }
    foreach ($line in $entry) {
        if ($line -notmatch ('^- \(' + [regex]::Escape($age) + '\) (?:✨ )?\[#' + $number + '\]\(')) {
            throw "Expected $age for ${status}: $line"
        }
    }
    $statusEntry = $entry[-1]
    $hasSparkles = $statusEntry -match '^- \([^)]+\) ✨ '
    if ($hasSparkles -ne ($status -in $sticky)) {
        throw "Unexpected fixing display for ${status}: $statusEntry"
    }
    if (-not (Test-Path -LiteralPath $marker)) {
        throw "Refresh removed the marker for $status."
    }
}

$waitingNumber = 900 + $sticky.Count + [array]::IndexOf($clear, 'waiting-for-contributor') + 1
$text = [IO.File]::ReadAllText($indexPath)
$waitingEntry = @($text -split "`n" | Where-Object { $_ -match "^- \([^)]+\) \[#$waitingNumber\]\(.* - \[report\]" })[-1]
if (-not $waitingEntry) { throw 'Missing waiting-for-contributor status entry.' }
$markerOffset = $waitingEntry.IndexOf("[#$waitingNumber]")
$entryOffset = $text.LastIndexOf($waitingEntry)
[IO.File]::WriteAllText($indexPath, $text.Remove($entryOffset, $waitingEntry.Length).Insert($entryOffset, $waitingEntry.Insert($markerOffset, '✨ ')))
& $writer -RefreshFixingReviewsRoot $reviews -FixingPrNumber $waitingNumber
if ([IO.File]::ReadAllText($indexPath) -cne $text) {
    throw 'Refresh did not remove a stale non-sticky indicator.'
}

$beforeSnapshot = [IO.File]::ReadAllText($indexPath)
& $writer @render
if ([IO.File]::ReadAllText($indexPath) -cne $beforeSnapshot) {
    throw 'Refresh and snapshot display different fixing states.'
}
$number = 900
foreach ($status in ($sticky + $clear)) {
    ++$number
    $marker = Join-Path $reviews "pr-$number" 'fixing'
    if ((Test-Path -LiteralPath $marker) -ne ($status -in ($sticky + @('pending')))) {
        throw "Unexpected snapshot marker retention for $status."
    }
}

$incompleteRow = $results | Where-Object { $_.number -eq 904 }
$priorResult = Join-Path $reviews 'pr-904' 'result.json'
$priorReport = Join-Path $reviews 'pr-904' 'report.md'
$priorResultText = [IO.File]::ReadAllText($priorResult)
$priorReportText = [IO.File]::ReadAllText($priorReport)
$incompleteRow.status = 'pending'
[IO.File]::WriteAllText($resultsPath, (ConvertTo-Json -InputObject $results -Depth 5))
& $writer @render
$pendingIndex = [IO.File]::ReadAllText($indexPath)
$pendingSection = ($pendingIndex -split '(?m)^### pending\n\n', 2)[1] -split '(?m)^### ', 2
if ($pendingSection[0] -notmatch '(?m)^- \(5h\) \[#904\]\([^)]+\) - \[report\]\(pr-904/report\.md\) \(previous verdict: request-changes\) \(review incomplete: Android consumer could not run without a device\)$' -or
    $pendingIndex -notmatch '3 reviewed, 2 maintainer-only, 3 waiting, 2 pending,' -or
    -not (Test-Path -LiteralPath (Join-Path $reviews 'pr-904' 'fixing') -PathType Leaf) -or
    [IO.File]::ReadAllText($priorResult) -cne $priorResultText -or [IO.File]::ReadAllText($priorReport) -cne $priorReportText) {
    throw 'Pending validation must show the previous verdict and report without modifying review artifacts.'
}
$incompleteRow.Remove('status')
[IO.File]::WriteAllText($resultsPath, (ConvertTo-Json -InputObject $results -Depth 5))
& $writer @render
if ([IO.File]::ReadAllText($indexPath) -notmatch '(?m)^### request-changes\n\n- .* \[#904\].* \(review incomplete: Android consumer could not run without a device\)$') {
    throw 'An incomplete retry must return to the verdict category with its note.'
}
$incompleteRow.Remove('reviewIncompleteReason')
[IO.File]::WriteAllText($resultsPath, (ConvertTo-Json -InputObject $results -Depth 5))
& $writer @render
$completedIndex = [IO.File]::ReadAllText($indexPath)
if ($completedIndex -notmatch '(?m)^### request-changes\n\n- \(5h\) ✨ \[#904\]\([^)]+\) - \[report\]\(pr-904/report\.md\)$' -or
    $completedIndex -notmatch '4 reviewed,.*1 skipped' -or
    -not (Test-Path -LiteralPath (Join-Path $reviews 'pr-904' 'fixing') -PathType Leaf)) {
    throw 'Completing validation must remove the note without changing the verdict or fixing state.'
}

$slaRows = $results | Where-Object { $_.status -in @('waiting-for-contributor', 'needs-maintainer') }
foreach ($row in $slaRows) {
    $row.reason = 'No new PR activity'
    $row.reviewIncompleteReason = 'Linux validation timed out'
}
[IO.File]::WriteAllText($resultsPath, (ConvertTo-Json -InputObject $results -Depth 5))
& $writer @render
$retryIndex = [IO.File]::ReadAllText($indexPath)
if ($retryIndex -notmatch '(?m)^### waiting-for-contributor\n\n- \(<1h\) \[#910\]\([^)]+\) - \[report\]\(pr-910/report\.md\) \(No new PR activity\) \(review incomplete: Linux validation timed out\)$' -or
    $retryIndex -notmatch '(?m)^### needs-maintainer\n\n- \(5h\) ✨ \[#903\]\([^)]+\) - \[report\]\(pr-903/report\.md\) \(No new PR activity\) \(review incomplete: Linux validation timed out\)$' -or
    $retryIndex -notmatch '6 reviewed \(2 incomplete\), 2 maintainer-only, 3 waiting,') {
    throw 'A failed validation retry must keep the SLA category, reason, age, and report while showing the blocker.'
}

Remove-Item -LiteralPath (Join-Path $reviews 'pr-910' 'report.md')
try {
    & $writer @render
    throw 'Expected an incomplete waiting row without a report to be rejected.'
}
catch {
    if ($_.Exception.Message -notmatch 'Missing report for PR #910') { throw }
}
$skippedRow = $results | Where-Object status -EQ 'skipped'
$skippedRow.reviewIncompleteReason = 'Linux validation timed out'
[IO.File]::WriteAllText($resultsPath, (ConvertTo-Json -InputObject @($skippedRow) -Depth 5))
try {
    & $writer @render
    throw 'Expected a skipped row with an incomplete validation note to be rejected.'
}
catch {
    if ($_.Exception.Message -notmatch "Invalid reviewIncompleteReason for PR #$($skippedRow.number)") { throw }
}
if ([IO.File]::ReadAllText($indexPath) -cne $retryIndex) {
    throw 'Rejecting invalid validation evidence must not replace the index.'
}

[IO.File]::WriteAllText((Join-Path $reviews 'pr-910' 'report.md'), 'report')
$waitingRow = $slaRows | Where-Object status -EQ 'waiting-for-contributor'
$waitingRow.Remove('reviewIncompleteReason')
$waitingRow.retainedReview = $true
$skippedRow.Remove('reviewIncompleteReason')
[IO.File]::WriteAllText($resultsPath, (ConvertTo-Json -InputObject $results -Depth 5))
& $writer @render
$completedRetryIndex = [IO.File]::ReadAllText($indexPath)
if ($completedRetryIndex -notmatch '6 reviewed \(1 incomplete\), 2 maintainer-only, 3 waiting,' -or
    $completedRetryIndex -notmatch '(?m)^### waiting-for-contributor\n\n- \(<1h\) \[#910\]\([^)]+\) - \[report\]\(pr-910/report\.md\) \(No new PR activity\)$') {
    throw 'Completing validation must preserve reviewed coverage without changing the waiting category.'
}

Remove-Item -LiteralPath (Join-Path $reviews 'pr-910' 'result.json')
try {
    & $writer @render
    throw 'Expected a retained review without a sidecar to be rejected.'
}
catch [System.Management.Automation.ItemNotFoundException] {
    if ($_.Exception.Message -notmatch 'pr-910[/\\]result\.json') { throw }
}

$originalIndex = [IO.File]::ReadAllText($indexPath)
$newEntry = '- (5h) ✨ [#901](https://github.com/microsoft/vcpkg/pull/901)'
$unknownEntry = '- (age unknown) [#901](https://github.com/microsoft/vcpkg/pull/901)'
if (-not $originalIndex.Contains($newEntry)) {
    throw 'Missing fixing entry for unknown-age refresh test.'
}
[IO.File]::WriteAllText($indexPath, $originalIndex.Replace($newEntry, $unknownEntry))
& $writer -RefreshFixingReviewsRoot $reviews -FixingPrNumber 901
if (-not [IO.File]::ReadAllText($indexPath).Contains($unknownEntry.Replace(' [#901]', ' ✨ [#901]'))) {
    throw 'Refresh did not insert the fixing indicator after an unknown age.'
}

$legacyEntry = '- [#901](https://github.com/microsoft/vcpkg/pull/901) (5h)'
[IO.File]::WriteAllText($indexPath, $originalIndex.Replace($newEntry, $legacyEntry))
& $writer -RefreshFixingReviewsRoot $reviews -FixingPrNumber 901
if (-not [IO.File]::ReadAllText($indexPath).Contains($legacyEntry.Insert(2, '✨ '))) {
    throw 'Refresh did not recognize an older index layout.'
}
[IO.File]::WriteAllText($indexPath, $originalIndex)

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

Write-Output "Passed index refresh tests: $root"
