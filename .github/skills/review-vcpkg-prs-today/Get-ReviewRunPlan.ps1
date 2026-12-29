<#
.SYNOPSIS
Discovers candidate and tracked vcpkg PRs and produces a compact run plan.

.DESCRIPTION
Queries GitHub in batched GraphQL requests for all open non-draft
microsoft/vcpkg PRs updated in the last 30 days plus any PRs tracked locally
under ReviewsRoot, InvestigationRoot, or local pr-<N>-* git branches/worktrees.
Classifies each PR against the vcpkg PR SLA state machine and optionally writes
an initial snapshot JSON for Write-ReviewIndex.ps1 with PR activity timestamps.
Queues matching reports with outstanding validation in plan.followUp rather
than plan.reuse, and carries their verdict rows into the initial snapshot.
An author reply after maintainer feedback sends the PR back to maintainer
triage when there are no new commits; bot replies do not count. An explicit
CLA request without the author's signature waits on the contributor; a
signature with a non-passing CLA check is a maintainer blocker.

.PARAMETER ReviewsRoot
Directory containing per-PR review reports (pr-<N>/result.json, report.md).

.PARAMETER InvestigationRoot
Directory containing per-PR worktrees and artifacts (pr-<N>, pr-<N>-artifacts).

.PARAMETER RepoRoot
Optional git repository root for discovering local worktrees and pr-<N>-*
branches. Defaults to `git rev-parse --show-toplevel` when available.

.PARAMETER Full
Force re-review of all open non-draft candidates regardless of prior reports,
approvals, or maintainer replies.

.PARAMETER DiscoveryDate
Reference date for the 30-day discovery cutoff (defaults to current date/time).

.PARAMETER Maintainers
GitHub logins treated as vcpkg maintainers in addition to OWNER/MEMBER/
COLLABORATOR associations (excluding bots and the PR author).

.PARAMETER SnapshotOutPath
Optional path to write an initial Write-ReviewIndex.ps1 snapshot JSON file.

.PARAMETER BaseDataPath
Optional path to a base PR data JSON file previously written by the
unauthenticated fallback step (REST + local git), to be merged with
PreFetchedDataPath.

.PARAMETER PreFetchedDataPath
Optional path(s) to one or more JSON files containing PR metadata fetched via
GitHub MCP (for example, per-chunk files written by lightweight subagents).
When provided, Get-ReviewRunPlan.ps1 merges them with BaseDataPath (if given)
and runs the deterministic SLA classifier without calling gh or GraphQL.

.PARAMETER ForceFallback
Force the unauthenticated REST + local git + MCP worklist fallback even when
gh or GITHUB_TOKEN is available (useful for testing).
#>

#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$ReviewsRoot,

    [Parameter(Mandatory)]
    [string]$InvestigationRoot,

    [string]$RepoRoot,

    [switch]$Full,

    [datetime]$DiscoveryDate = (Get-Date),

    [string[]]$Maintainers = @('BillyONeal', 'vicroms', 'Blackhex', 'nikolaytsoy'),

    [string]$SnapshotOutPath,

    [string]$BaseDataPath,

    [string[]]$PreFetchedDataPath,

    [switch]$ForceFallback
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ReviewsRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($ReviewsRoot)
$InvestigationRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($InvestigationRoot)
if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $detectedRoot = (& git rev-parse --show-toplevel 2>$null)
    if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($detectedRoot)) {
        $RepoRoot = $detectedRoot.Trim()
    }
}
elseif ($RepoRoot) {
    $RepoRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($RepoRoot)
}
if ($SnapshotOutPath) {
    $SnapshotOutPath = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($SnapshotOutPath)
}
if ($BaseDataPath) {
    $BaseDataPath = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($BaseDataPath)
}
if ($PreFetchedDataPath) {
    $PreFetchedDataPath = @($PreFetchedDataPath | ForEach-Object { $PSCmdlet.GetUnresolvedProviderPathFromPSPath($_) })
}

$cutoffUtc = $DiscoveryDate.AddDays(-30).ToUniversalTime().Date
$cutoffDate = $DiscoveryDate.AddDays(-30).ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
$discoveryUtc = $DiscoveryDate.ToUniversalTime()
$maintainerSet = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($m in $Maintainers) {
    if (-not [string]::IsNullOrWhiteSpace($m)) {
        [void]$maintainerSet.Add($m.Trim())
    }
}

$verdicts = @('approve', 'approve-with-notes', 'request-changes', 'unknown')

function Get-HostInfo {
    $logicalProcessors = [Environment]::ProcessorCount
    $totalMemoryGb = $null
    try {
        if ($IsWindows) {
            $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
            if ($cs -and $cs.TotalPhysicalMemory) {
                $totalMemoryGb = [Math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
            }
        }
        elseif ($IsLinux -and (Test-Path -LiteralPath '/proc/meminfo' -PathType Leaf)) {
            $memLine = Get-Content -LiteralPath '/proc/meminfo' -ErrorAction Stop | Where-Object { $_ -match '^MemTotal:\s+(\d+)\s+kB' } | Select-Object -First 1
            if ($memLine -match '^MemTotal:\s+(\d+)\s+kB') {
                $totalMemoryGb = [Math]::Round(([double]$Matches[1]) / 1048576.0, 1)
            }
        }
        elseif ($IsMacOS) {
            $bytes = & sysctl -n hw.memsize 2>$null
            if ($LASTEXITCODE -eq 0 -and $bytes) {
                $totalMemoryGb = [Math]::Round(([double]$bytes) / 1GB, 1)
            }
        }
    }
    catch {
        $totalMemoryGb = $null
    }

    return [pscustomobject]@{
        logicalProcessors = $logicalProcessors
        totalMemoryGb     = $totalMemoryGb
    }
}

function Get-GraphQlAuth {
    $token = if (-not [string]::IsNullOrWhiteSpace($env:GITHUB_TOKEN)) {
        $env:GITHUB_TOKEN.Trim()
    }
    elseif (-not [string]::IsNullOrWhiteSpace($env:GH_TOKEN)) {
        $env:GH_TOKEN.Trim()
    }
    else {
        $null
    }

    if ($token) {
        return [pscustomobject]@{ mode = 'token'; token = $token }
    }

    $ghCmd = Get-Command gh -ErrorAction SilentlyContinue
    if ($ghCmd) {
        $ghToken = (& gh auth token 2>$null)
        if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace(($ghToken -join ''))) {
            return [pscustomobject]@{ mode = 'gh'; token = $null }
        }
    }

    return [pscustomobject]@{ mode = 'none'; token = $null }
}

function Invoke-GhGraphQl {
    param(
        [Parameter(Mandatory)]
        [string]$Query,

        [hashtable]$Variables = @{},

        [Parameter(Mandatory)]
        $Auth
    )

    $maxAttempts = 3
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        if ($Auth.mode -eq 'token') {
            $body = @{ query = $Query }
            if ($Variables.Count -gt 0) {
                $body['variables'] = $Variables
            }
            $jsonBody = ConvertTo-Json -InputObject $body -Depth 6 -Compress
            $headers = @{
                'Authorization' = "Bearer $($Auth.token)"
                'User-Agent'    = 'vcpkg-review-plan'
                'Accept'        = 'application/vnd.github+json'
            }
            try {
                $parsed = Invoke-RestMethod -Method Post -Uri 'https://api.github.com/graphql' -Headers $headers -Body $jsonBody -ContentType 'application/json' -ErrorAction Stop
                if ($parsed.PSObject.Properties['errors'] -and $parsed.errors) {
                    $messages = ($parsed.errors | ForEach-Object { $_.message }) -join '; '
                    throw "GitHub GraphQL errors: $messages"
                }
                return $parsed.data
            }
            catch {
                $errText = $_.Exception.Message
                if ($attempt -lt $maxAttempts -and $errText -match '50[234]|Bad Gateway|Service Unavailable|Gateway Timeout') {
                    Start-Sleep -Seconds ($attempt * 2)
                    continue
                }
                throw "GitHub GraphQL request failed: $errText"
            }
        }
        else {
            $args = @('api', 'graphql', '-f', "query=$Query")
            foreach ($key in $Variables.Keys) {
                $val = $Variables[$key]
                if ($null -ne $val) {
                    $args += @('-f', "$key=$val")
                }
            }

            $output = & gh @args 2>&1
            if ($LASTEXITCODE -eq 0) {
                $parsed = ($output -join "`n") | ConvertFrom-Json -NoEnumerate
                if ($parsed.PSObject.Properties['errors'] -and $parsed.errors) {
                    $messages = ($parsed.errors | ForEach-Object { $_.message }) -join '; '
                    throw "GitHub GraphQL errors: $messages"
                }
                return $parsed.data
            }
            $errText = $output -join "`n"
            if ($attempt -lt $maxAttempts -and $errText -match 'HTTP 50[234]|Bad Gateway|Service Unavailable|Gateway Timeout') {
                Start-Sleep -Seconds ($attempt * 2)
                continue
            }
            throw "gh api graphql failed: $errText"
        }
    }
}

function Get-LocallyTrackedPrNumbers {
    $tracked = [System.Collections.Generic.HashSet[int]]::new()

    if (Test-Path -LiteralPath $ReviewsRoot -PathType Container) {
        foreach ($dir in Get-ChildItem -LiteralPath $ReviewsRoot -Directory -ErrorAction SilentlyContinue) {
            if ($dir.Name -match '^pr-(\d+)$') {
                [void]$tracked.Add([int]$Matches[1])
            }
        }
    }

    if (Test-Path -LiteralPath $InvestigationRoot -PathType Container) {
        foreach ($dir in Get-ChildItem -LiteralPath $InvestigationRoot -Directory -ErrorAction SilentlyContinue) {
            if ($dir.Name -match '^pr-(\d+)(?:-(?:artifacts|fix-artifacts))?$') {
                [void]$tracked.Add([int]$Matches[1])
            }
        }
    }

    if ($RepoRoot -and (Test-Path -LiteralPath $RepoRoot -PathType Container)) {
        $branches = & git -C $RepoRoot branch --list 'pr-*' --format='%(refname:short)' 2>$null
        if ($LASTEXITCODE -eq 0) {
            foreach ($b in $branches) {
                if ($b -match '^pr-(\d+)-') {
                    [void]$tracked.Add([int]$Matches[1])
                }
            }
        }
        $wtLines = & git -C $RepoRoot worktree list --porcelain 2>$null
        if ($LASTEXITCODE -eq 0) {
            foreach ($line in $wtLines) {
                if ($line -match '^worktree\s+(.+)$') {
                    $leaf = Split-Path -Leaf $Matches[1]
                    if ($leaf -match '^pr-(\d+)$') {
                        [void]$tracked.Add([int]$Matches[1])
                    }
                }
            }
        }
    }

    return $tracked
}

function Convert-RestPrToNormalized {
    param(
        [Parameter(Mandatory)]
        $Item,

        [bool]$AutoMergeKnown = $true
    )

    $stateRaw = [string]$Item.state
    $isMerged = ($Item.PSObject.Properties['merged'] -and [bool]$Item.merged) -or
        ($Item.PSObject.Properties['merged_at'] -and -not [string]::IsNullOrWhiteSpace([string]$Item.merged_at))
    $state = if ($isMerged -or $stateRaw -ieq 'MERGED') {
        'MERGED'
    }
    elseif ($stateRaw -ieq 'CLOSED') {
        'CLOSED'
    }
    else {
        'OPEN'
    }

    $isDraft = if ($Item.PSObject.Properties['isDraft']) {
        [bool]$Item.isDraft
    }
    elseif ($Item.PSObject.Properties['draft']) {
        [bool]$Item.draft
    }
    else {
        $false
    }

    $baseRefName = if ($Item.PSObject.Properties['baseRefName'] -and $Item.baseRefName) {
        [string]$Item.baseRefName
    }
    elseif ($Item.PSObject.Properties['base'] -and $Item.base -and $Item.base.PSObject.Properties['ref']) {
        [string]$Item.base.ref
    }
    else {
        'master'
    }

    $headRefOid = if ($Item.PSObject.Properties['headRefOid'] -and $Item.headRefOid) {
        [string]$Item.headRefOid
    }
    elseif ($Item.PSObject.Properties['head'] -and $Item.head -and $Item.head.PSObject.Properties['sha']) {
        [string]$Item.head.sha
    }
    else {
        ''
    }

    $mergeStateStatus = if ($Item.PSObject.Properties['mergeStateStatus'] -and $Item.mergeStateStatus) {
        ([string]$Item.mergeStateStatus).ToUpperInvariant()
    }
    elseif ($Item.PSObject.Properties['mergeable_state'] -and $Item.mergeable_state) {
        ([string]$Item.mergeable_state).ToUpperInvariant()
    }
    else {
        $null
    }

    $authorObj = $null
    $rawAuthor = if ($Item.PSObject.Properties['author'] -and $Item.author) {
        $Item.author
    }
    elseif ($Item.PSObject.Properties['user'] -and $Item.user) {
        $Item.user
    }
    else {
        $null
    }
    if ($rawAuthor) {
        $typeName = if ($rawAuthor.PSObject.Properties['__typename'] -and $rawAuthor.__typename) {
            [string]$rawAuthor.__typename
        }
        elseif ($rawAuthor.PSObject.Properties['type'] -and $rawAuthor.type) {
            [string]$rawAuthor.type
        }
        else {
            'User'
        }
        $authorObj = [pscustomobject]@{
            login      = [string]$rawAuthor.login
            __typename = $typeName
        }
    }

    $autoMergeReq = $null
    if ($Item.PSObject.Properties['autoMergeRequest'] -and $null -ne $Item.autoMergeRequest) {
        $autoMergeReq = $Item.autoMergeRequest
    }
    elseif ($Item.PSObject.Properties['auto_merge'] -and $null -ne $Item.auto_merge) {
        $autoMergeReq = [pscustomobject]@{ enabledAt = 'enabled' }
    }

    $labelNodes = @()
    if ($Item.PSObject.Properties['labels'] -and $Item.labels) {
        if ($Item.labels.PSObject.Properties['nodes']) {
            $labelNodes = @($Item.labels.nodes)
        }
        else {
            $labelNodes = @($Item.labels | ForEach-Object {
                if ($_ -is [string]) { [pscustomobject]@{ name = $_ } }
                elseif ($_.PSObject.Properties['name']) { [pscustomobject]@{ name = [string]$_.name } }
            })
        }
    }

    return [pscustomobject]@{
        number           = [int]$Item.number
        state            = $state
        isDraft          = $isDraft
        createdAt        = Get-PrMetadataTimestamp -Item $Item -Name 'createdAt' -RestName 'created_at'
        updatedAt        = Get-PrMetadataTimestamp -Item $Item -Name 'updatedAt' -RestName 'updated_at'
        readyForReviewAt = $null
        baseRefName      = $baseRefName
        headRefOid       = $headRefOid
        mergeStateStatus = $mergeStateStatus
        reviewDecision   = if ($Item.PSObject.Properties['reviewDecision']) { $Item.reviewDecision } else { $null }
        author           = $authorObj
        autoMergeRequest = $autoMergeReq
        autoMergeKnown   = $AutoMergeKnown
        labels           = [pscustomobject]@{ nodes = $labelNodes }
        files            = [pscustomobject]@{ nodes = @() }
        commits          = [pscustomobject]@{ nodes = @() }
        headCommit       = [pscustomobject]@{ nodes = @() }
        reviews          = [pscustomobject]@{ nodes = @() }
        comments         = [pscustomobject]@{ nodes = @() }
        commentCount     = if ($Item.PSObject.Properties['comments'] -and $Item.comments -is [ValueType]) { [int]$Item.comments } else { $null }
        claHistory       = @()
        claHistoryComplete = $false
    }
}

function Populate-PrGitData {
    param(
        [Parameter(Mandatory)]
        [hashtable]$PrDetails,

        [Parameter(Mandatory)]
        [int[]]$PrNumbers
    )

    $failedNumbers = [System.Collections.Generic.List[int]]::new()
    if (-not $RepoRoot -or -not (Test-Path -LiteralPath $RepoRoot -PathType Container) -or $PrNumbers.Count -eq 0) {
        foreach ($n in $PrNumbers) { $failedNumbers.Add($n) }
        return @($failedNumbers)
    }

    $createdRefs = [System.Collections.Generic.List[string]]::new()
    try {
        # Fetch base master branch once
        $baseRef = 'refs/review-plan/base-master'
        & git -C $RepoRoot fetch --no-tags --quiet origin "+refs/heads/master:$baseRef" 2>$null
        if ($LASTEXITCODE -ne 0) {
            foreach ($n in $PrNumbers) { $failedNumbers.Add($n) }
            return @($failedNumbers)
        }
        $createdRefs.Add($baseRef)

        # Fetch PR heads in batches of 40
        $chunkSize = 40
        $fetchedSet = [System.Collections.Generic.HashSet[int]]::new()
        for ($i = 0; $i -lt $PrNumbers.Count; $i += $chunkSize) {
            $end = [Math]::Min($i + $chunkSize - 1, $PrNumbers.Count - 1)
            $chunk = @($PrNumbers[$i..$end])
            $refspecs = @($chunk | ForEach-Object { "+refs/pull/$_/head:refs/review-plan/pr-$_" })
            & git -C $RepoRoot fetch --no-tags --quiet origin @refspecs 2>$null
            if ($LASTEXITCODE -eq 0) {
                foreach ($n in $chunk) {
                    [void]$fetchedSet.Add($n)
                    $createdRefs.Add("refs/review-plan/pr-$n")
                }
            }
            else {
                # Retry individually so one missing ref does not fail the whole chunk
                foreach ($n in $chunk) {
                    & git -C $RepoRoot fetch --no-tags --quiet origin "+refs/pull/$n/head:refs/review-plan/pr-$n" 2>$null
                    if ($LASTEXITCODE -eq 0) {
                        [void]$fetchedSet.Add($n)
                        $createdRefs.Add("refs/review-plan/pr-$n")
                    }
                    else {
                        $failedNumbers.Add($n)
                    }
                }
            }
        }

        foreach ($n in $PrNumbers) {
            if (-not $fetchedSet.Contains($n)) { continue }
            if (-not $PrDetails.ContainsKey($n)) { continue }
            $prRef = "refs/review-plan/pr-$n"

            $diffPaths = @(& git -C $RepoRoot diff --name-only "$baseRef...$prRef" 2>$null)
            if ($LASTEXITCODE -eq 0) {
                $PrDetails[$n].files = [pscustomobject]@{
                    nodes = @($diffPaths | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | ForEach-Object { [pscustomobject]@{ path = $_ } })
                }
            }

            $logLines = @(& git -C $RepoRoot log -n 10 --reverse "--format=%H`t%cI`t%P`t%s" "$baseRef..$prRef" 2>$null)
            if ($LASTEXITCODE -eq 0) {
                $commitNodes = foreach ($line in $logLines) {
                    if ([string]::IsNullOrWhiteSpace($line)) { continue }
                    $parts = $line -split "`t", 4
                    if ($parts.Count -lt 4) { continue }
                    $parentCount = if ([string]::IsNullOrWhiteSpace($parts[2])) { 0 } else { @($parts[2] -split '\s+').Count }
                    [pscustomobject]@{
                        commit = [pscustomobject]@{
                            oid             = $parts[0]
                            committedDate   = $parts[1]
                            messageHeadline = $parts[3]
                            parents         = [pscustomobject]@{ totalCount = $parentCount }
                            author          = [pscustomobject]@{ user = $null }
                        }
                    }
                }
                $PrDetails[$n].commits = [pscustomobject]@{ nodes = @($commitNodes) }
            }
        }
    }
    finally {
        foreach ($r in $createdRefs) {
            & git -C $RepoRoot update-ref -d $r 2>$null
        }
    }

    return @($failedNumbers)
}

function Invoke-UnauthenticatedRestFallback {
    param(
        [Parameter(Mandatory)]
        [System.Collections.Generic.HashSet[int]]$TrackedNumbers
    )

    $headers = @{
        'User-Agent' = 'vcpkg-review-plan'
        'Accept'     = 'application/vnd.github+json'
    }

    $candidateSet = [System.Collections.Generic.HashSet[int]]::new()
    $prDetails = @{}
    $restSucceeded = $true

    try {
        # Page through open PRs sorted by updated desc until older than cutoff
        $page = 1
        $keepPaging = $true
        while ($keepPaging -and $page -le 5) {
            $uri = "https://api.github.com/repos/microsoft/vcpkg/pulls?state=open&sort=updated&direction=desc&per_page=100&page=$page"
            $rawItems = Invoke-RestMethod -Method Get -Uri $uri -Headers $headers -ErrorAction Stop
            $items = if ($rawItems -is [array]) { $rawItems } elseif ($null -ne $rawItems) { @($rawItems) } else { @() }
            if ($items.Count -eq 0) { break }

            foreach ($item in $items) {
                $num = [int]$item.number
                $updatedUtc = ([datetime]$item.updated_at).ToUniversalTime()
                $inWindow = $updatedUtc -ge $cutoffUtc
                $isCandidate = $inWindow -and (-not [bool]$item.draft)
                if ($isCandidate -or $TrackedNumbers.Contains($num)) {
                    $prDetails[$num] = Convert-RestPrToNormalized -Item $item -AutoMergeKnown $true
                    if ($isCandidate) {
                        [void]$candidateSet.Add($num)
                    }
                }
            }

            $lastUpdated = ([datetime]$items[$items.Count - 1].updated_at).ToUniversalTime()
            if ($items.Count -lt 100 -or $lastUpdated -lt $cutoffUtc) {
                $keepPaging = $false
            }
            $page++
        }

        # Check whether any locally tracked PRs were not in the open list
        $missingTracked = @($TrackedNumbers | Where-Object { -not $prDetails.ContainsKey($_) })
        if ($missingTracked.Count -gt 0) {
            $closedUri = 'https://api.github.com/repos/microsoft/vcpkg/pulls?state=closed&sort=updated&direction=desc&per_page=100&page=1'
            $rawClosed = Invoke-RestMethod -Method Get -Uri $closedUri -Headers $headers -ErrorAction Stop
            $closedItems = if ($rawClosed -is [array]) { $rawClosed } elseif ($null -ne $rawClosed) { @($rawClosed) } else { @() }
            foreach ($item in $closedItems) {
                $num = [int]$item.number
                if ($TrackedNumbers.Contains($num) -and -not $prDetails.ContainsKey($num)) {
                    $prDetails[$num] = Convert-RestPrToNormalized -Item $item -AutoMergeKnown $true
                }
            }
        }
    }
    catch {
        $restSucceeded = $false
    }

    foreach ($num in ($candidateSet | Sort-Object)) {
        $timelineUri = "https://api.github.com/repos/microsoft/vcpkg/issues/$num/timeline?per_page=100"
        try {
            $pages = Invoke-RestMethod -Uri $timelineUri -Headers $headers -FollowRelLink -ErrorAction Stop
        }
        catch [Microsoft.PowerShell.Commands.HttpResponseException] {
            Write-Warning "Unable to fetch ready-for-review events for PR #${num}: $($_.Exception.Message)"
            if ([int]$_.Exception.Response.StatusCode -in @(403, 429)) { break }
            continue
        }
        $events = @($pages | ForEach-Object { $_ })
        $prDetails[$num].readyForReviewAt = Get-PrReadyForReviewTimestamp -Pr ([pscustomobject]@{ timelineItems = $events })
    }

    $prsNeedingBasicInfo = @($TrackedNumbers | Where-Object { -not $prDetails.ContainsKey($_) } | Sort-Object)
    $candidateList = @($candidateSet | Sort-Object)

    # Fetch files & commits locally via unauthenticated git for open non-draft PRs (candidates + tracked retained)
    $openNumbers = @($prDetails.Keys | Where-Object { $prDetails[$_].state -eq 'OPEN' -and (-not $prDetails[$_].isDraft) } | Sort-Object)
    $prsNeedingGitData = @()
    if ($openNumbers.Count -gt 0) {
        $prsNeedingGitData = @(Populate-PrGitData -PrDetails $prDetails -PrNumbers $openNumbers)
    }

    # Write base data file under InvestigationRoot
    [IO.Directory]::CreateDirectory($InvestigationRoot) | Out-Null
    $baseOutPath = Join-Path $InvestigationRoot 'review-plan-base.json'
    $prsMap = [ordered]@{}
    foreach ($k in ($prDetails.Keys | Sort-Object)) {
        $prsMap["$k"] = $prDetails[$k]
    }
    $basePayload = [pscustomobject]@{
        discoveryDate = $DiscoveryDate.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
        cutoffDate    = $cutoffDate
        restSucceeded = $restSucceeded
        candidates    = $candidateList
        prs           = $prsMap
    }
    [IO.File]::WriteAllText($baseOutPath, (ConvertTo-Json -InputObject $basePayload -Depth 10) + "`n")

    $worklist = [pscustomobject]@{
        status        = 'needs-mcp-enrichment'
        reason        = 'GitHub GraphQL authentication unavailable (no GITHUB_TOKEN/GH_TOKEN and gh is not authenticated)'
        discoveryDate = $DiscoveryDate.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
        cutoffDate    = $cutoffDate
        host          = Get-HostInfo
        baseDataPath  = $baseOutPath
        restSucceeded = $restSucceeded
        mcpWorklist   = [pscustomobject]@{
            needsSearch                 = (-not $restSucceeded)
            searchQuery                 = "is:open draft:false updated:>=$cutoffDate"
            prsNeedingBasicInfo         = $prsNeedingBasicInfo
            prsNeedingReviewsAndComments = @(
                $prDetails.Keys | Where-Object {
                    $candidateSet.Contains($_) -or ($prDetails[$_].state -eq 'OPEN' -and $prDetails[$_].isDraft)
                } | Sort-Object
            )
            prsNeedingGitData           = $prsNeedingGitData
        }
    }

    return $worklist
}

function Merge-McpPrEntry {
    param(
        [Parameter(Mandatory)]
        [hashtable]$PrDetails,

        [Parameter(Mandatory)]
        $Entry
    )

    if ($null -eq $Entry -or -not $Entry.PSObject.Properties['number']) { return }
    $num = [int]$Entry.number

    if (-not $PrDetails.ContainsKey($num)) {
        $hasAutoMerge = $Entry.PSObject.Properties['autoMergeRequest'] -or $Entry.PSObject.Properties['auto_merge']
        $PrDetails[$num] = Convert-RestPrToNormalized -Item $Entry -AutoMergeKnown $hasAutoMerge
    }
    else {
        $existing = $PrDetails[$num]
        if ($Entry.PSObject.Properties['mergeable_state'] -and $Entry.mergeable_state) {
            $existing.mergeStateStatus = ([string]$Entry.mergeable_state).ToUpperInvariant()
        }
        elseif ($Entry.PSObject.Properties['mergeStateStatus'] -and $Entry.mergeStateStatus) {
            $existing.mergeStateStatus = ([string]$Entry.mergeStateStatus).ToUpperInvariant()
        }
        if ($Entry.PSObject.Properties['reviewDecision'] -and $Entry.reviewDecision) {
            $existing.reviewDecision = [string]$Entry.reviewDecision
        }
        $createdAt = Get-PrMetadataTimestamp -Item $Entry -Name 'createdAt' -RestName 'created_at'
        if ($createdAt) {
            $existing | Add-Member -NotePropertyName createdAt -NotePropertyValue $createdAt -Force
        }
        $updatedAt = Get-PrMetadataTimestamp -Item $Entry -Name 'updatedAt' -RestName 'updated_at'
        if ($updatedAt) {
            $existing.updatedAt = Get-LatestPrTimestamp @($existing.updatedAt, $updatedAt)
        }
        if ($Entry.PSObject.Properties['state'] -and $Entry.state -and [string]::IsNullOrWhiteSpace($existing.state)) {
            $norm = Convert-RestPrToNormalized -Item $Entry -AutoMergeKnown $existing.autoMergeKnown
            $existing.state = $norm.state
            $existing.isDraft = $norm.isDraft
        }
    }

    $target = $PrDetails[$num]
    if ($Entry.PSObject.Properties['headCommit'] -and $Entry.headCommit -and
        $Entry.headCommit.PSObject.Properties['nodes'] -and $Entry.headCommit.nodes.Count -gt 0) {
        $target.headCommit = $Entry.headCommit
    }
    $readyForReviewAt = Get-PrReadyForReviewTimestamp -Pr $Entry
    if ($readyForReviewAt) {
        $previousReadyForReviewAt = Get-PrReadyForReviewTimestamp -Pr $target
        $target | Add-Member -NotePropertyName readyForReviewAt -NotePropertyValue (
            Get-LatestPrTimestamp @($previousReadyForReviewAt, $readyForReviewAt)
        ) -Force
    }

    # Merge files
    if ($Entry.PSObject.Properties['files'] -and $Entry.files) {
        $rawFiles = if ($Entry.files.PSObject.Properties['nodes']) { @($Entry.files.nodes) } else { @($Entry.files) }
        $fileNodes = foreach ($f in $rawFiles) {
            if ($f -is [string]) { [pscustomobject]@{ path = $f } }
            elseif ($f.PSObject.Properties['path']) { [pscustomobject]@{ path = [string]$f.path } }
            elseif ($f.PSObject.Properties['filename']) { [pscustomobject]@{ path = [string]$f.filename } }
        }
        if (@($fileNodes).Count -gt 0) {
            $target.files = [pscustomobject]@{ nodes = @($fileNodes) }
        }
    }

    # Merge commits
    if ($Entry.PSObject.Properties['commits'] -and $Entry.commits) {
        $rawCommits = if ($Entry.commits.PSObject.Properties['nodes']) { @($Entry.commits.nodes) } else { @($Entry.commits) }
        $commitNodes = foreach ($c in $rawCommits) {
            if ($c.PSObject.Properties['commit'] -and $c.commit.PSObject.Properties['oid']) {
                $c
            }
            else {
                $oid = if ($c.PSObject.Properties['sha']) { [string]$c.sha } elseif ($c.PSObject.Properties['oid']) { [string]$c.oid } else { '' }
                $msg = if ($c.PSObject.Properties['commit'] -and $c.commit -and $c.commit.PSObject.Properties['message']) {
                    ([string]$c.commit.message -split "`r?`n", 2)[0]
                }
                elseif ($c.PSObject.Properties['messageHeadline']) {
                    [string]$c.messageHeadline
                }
                else { '' }
                $cDate = if ($c.PSObject.Properties['commit'] -and $c.commit -and $c.commit.PSObject.Properties['committer'] -and $c.commit.committer.date) {
                    $c.commit.committer.date
                }
                elseif ($c.PSObject.Properties['commit'] -and $c.commit -and $c.commit.PSObject.Properties['author'] -and $c.commit.author.date) {
                    $c.commit.author.date
                }
                elseif ($c.PSObject.Properties['committedDate']) {
                    $c.committedDate
                }
                else { '' }
                $pCount = if ($c.PSObject.Properties['parents']) {
                    if ($c.parents -is [array]) { $c.parents.Count }
                    elseif ($c.parents.PSObject.Properties['totalCount']) { [int]$c.parents.totalCount }
                    else { 1 }
                }
                else { 1 }
                $aLogin = if ($c.PSObject.Properties['author'] -and $c.author -and $c.author.PSObject.Properties['login']) {
                    [string]$c.author.login
                }
                else { $null }
                [pscustomobject]@{
                    commit = [pscustomobject]@{
                        oid             = $oid
                        committedDate   = $cDate
                        messageHeadline = $msg
                        parents         = [pscustomobject]@{ totalCount = $pCount }
                        author          = [pscustomobject]@{ user = if ($aLogin) { [pscustomobject]@{ login = $aLogin } } else { $null } }
                    }
                }
            }
        }
        if (@($commitNodes).Count -gt 0) {
            $target.commits = [pscustomobject]@{ nodes = @($commitNodes) }
        }
    }

    # Merge reviews (supports raw MCP get_reviews or GraphQL reviews.nodes)
    if ($Entry.PSObject.Properties['reviews'] -and $Entry.reviews) {
        $rawReviews = if ($Entry.reviews.PSObject.Properties['nodes']) { @($Entry.reviews.nodes) } else { @($Entry.reviews) }
        $reviewNodes = foreach ($r in $rawReviews) {
            $rAuthor = if ($r.PSObject.Properties['author'] -and $r.author) { $r.author }
                       elseif ($r.PSObject.Properties['user'] -and $r.user) { $r.user }
                       else { $null }
            $normAuthor = if ($rAuthor) {
                $tName = if ($rAuthor.PSObject.Properties['__typename'] -and $rAuthor.__typename) { [string]$rAuthor.__typename }
                         elseif ($rAuthor.PSObject.Properties['type'] -and $rAuthor.type) { [string]$rAuthor.type }
                         else { 'User' }
                [pscustomobject]@{ login = [string]$rAuthor.login; __typename = $tName }
            }
            else { $null }
            $assoc = if ($r.PSObject.Properties['authorAssociation'] -and $r.authorAssociation) { [string]$r.authorAssociation }
                     elseif ($r.PSObject.Properties['author_association'] -and $r.author_association) { [string]$r.author_association }
                     else { '' }
            $cOid = if ($r.PSObject.Properties['commit'] -and $r.commit -and $r.commit.PSObject.Properties['oid']) { [string]$r.commit.oid }
                    elseif ($r.PSObject.Properties['commit_id'] -and $r.commit_id) { [string]$r.commit_id }
                    else { $null }
            $hasCommentsProp = $r.PSObject.Properties['comments'] -and $null -ne $r.comments
            [pscustomobject]@{
                author            = $normAuthor
                authorAssociation = $assoc
                state             = ([string]$r.state).ToUpperInvariant()
                body              = if ($r.PSObject.Properties['body']) { [string]$r.body } else { '' }
                submittedAt       = Get-PrMetadataTimestamp -Item $r -Name 'submittedAt' -RestName 'submitted_at'
                commit            = if ($cOid) { [pscustomobject]@{ oid = $cOid } } else { $null }
                comments          = if ($hasCommentsProp) { $r.comments } else { $null }
                fromRest          = (-not $hasCommentsProp)
            }
        }
        $target.reviews = [pscustomobject]@{ nodes = @($reviewNodes) }
    }

    # Merge comments (supports raw MCP get_comments or GraphQL comments.nodes)
    if ($Entry.PSObject.Properties['comments'] -and $Entry.comments -is [ValueType]) {
        $target | Add-Member -NotePropertyName commentCount -NotePropertyValue ([int]$Entry.comments) -Force
    }
    elseif ($Entry.PSObject.Properties['comments'] -and $Entry.comments) {
        $commentConnection = $Entry.comments.PSObject.Properties['nodes']
        $rawComments = if ($commentConnection) { @($Entry.comments.nodes) } else { @($Entry.comments) }
        $commentNodes = @(Convert-PrComments -Comments $rawComments)
        $target.comments = [pscustomobject]@{ nodes = $commentNodes }
        if ($commentConnection) {
            if ($Entry.comments.PSObject.Properties['pageInfo']) {
                $target.comments | Add-Member -NotePropertyName pageInfo -NotePropertyValue $Entry.comments.pageInfo
            }
            if ($Entry.comments.PSObject.Properties['totalCount']) {
                $target | Add-Member -NotePropertyName commentCount -NotePropertyValue ([int]$Entry.comments.totalCount) -Force
            }
        }
    }
    if ($Entry.PSObject.Properties['claHistory'] -and $Entry.claHistory) {
        $history = if ($Entry.claHistory.PSObject.Properties['nodes']) { @($Entry.claHistory.nodes) } else { @($Entry.claHistory) }
        $previous = if ($target.PSObject.Properties['claHistory']) { @($target.claHistory) } else { @() }
        $target | Add-Member -NotePropertyName claHistory -NotePropertyValue (@($previous) + @(Convert-PrComments -Comments $history)) -Force
    }
    if ($Entry.PSObject.Properties['claHistoryComplete'] -and $Entry.claHistoryComplete) {
        $target | Add-Member -NotePropertyName claHistoryComplete -NotePropertyValue $true -Force
    }
    if ($Entry.PSObject.Properties['claHistoryPage'] -and $Entry.claHistoryPage) {
        $target | Add-Member -NotePropertyName claHistoryPage -NotePropertyValue ([int]$Entry.claHistoryPage) -Force
    }

    # Restore check-suite metadata when it was fetched independently of check runs.
    $headCommit = if ($target.headCommit.nodes.Count -gt 0) { $target.headCommit.nodes[0].commit } else { $null }
    $checkSuites = if ($headCommit -and $headCommit.PSObject.Properties['checkSuites']) { $headCommit.checkSuites } else { $null }

    # Merge check_runs and statuses into headCommit.statusCheckRollup.contexts
    $contexts = [System.Collections.Generic.List[pscustomobject]]::new()
    if ($Entry.PSObject.Properties['check_runs'] -and $Entry.check_runs) {
        $runs = if ($Entry.check_runs.PSObject.Properties['check_runs']) { @($Entry.check_runs.check_runs) } else { @($Entry.check_runs) }
        foreach ($cr in $runs) {
            if ($null -eq $cr) { continue }
            $contexts.Add([pscustomobject]@{
                __typename = 'CheckRun'
                name       = [string]$cr.name
                status     = if ($cr.PSObject.Properties['status'] -and $cr.status) { ([string]$cr.status).ToUpperInvariant() } else { '' }
                conclusion = if ($cr.PSObject.Properties['conclusion'] -and $cr.conclusion) { ([string]$cr.conclusion).ToUpperInvariant() } else { '' }
                title      = if ($cr.PSObject.Properties['title'] -and $cr.title) { [string]$cr.title }
                              elseif ($cr.PSObject.Properties['output'] -and $cr.output -and $cr.output.PSObject.Properties['title']) { [string]$cr.output.title }
                              else { '' }
                completedAt = Get-PrMetadataTimestamp -Item $cr -Name 'completedAt' -RestName 'completed_at'
            })
        }
    }
    if ($Entry.PSObject.Properties['statuses'] -and $Entry.statuses) {
        $sts = if ($Entry.statuses.PSObject.Properties['statuses']) { @($Entry.statuses.statuses) } else { @($Entry.statuses) }
        foreach ($st in $sts) {
            if ($null -eq $st) { continue }
            $contexts.Add([pscustomobject]@{
                __typename = 'StatusContext'
                context    = [string]$st.context
                state      = if ($st.PSObject.Properties['state'] -and $st.state) { ([string]$st.state).ToUpperInvariant() } else { '' }
                createdAt  = Get-PrMetadataTimestamp -Item $st -Name 'createdAt' -RestName 'created_at'
            })
        }
    }
    if ($contexts.Count -gt 0) {
        $target.headCommit = [pscustomobject]@{
            nodes = @(
                [pscustomobject]@{
                    commit = [pscustomobject]@{
                        checkSuites = $checkSuites
                        statusCheckRollup = [pscustomobject]@{
                            state    = $null
                            contexts = [pscustomobject]@{ nodes = @($contexts) }
                        }
                    }
                }
            )
        }
    }
}

function Convert-PrComments {
    param($Comments)

    foreach ($c in $Comments) {
        if ($null -eq $c) { continue }
        $cAuthor = if ($c.PSObject.Properties['author'] -and $c.author) { $c.author }
                   elseif ($c.PSObject.Properties['user'] -and $c.user) { $c.user }
                   else { $null }
        $normAuthor = if ($cAuthor) {
            $tName = if ($cAuthor.PSObject.Properties['__typename'] -and $cAuthor.__typename) { [string]$cAuthor.__typename }
                     elseif ($cAuthor.PSObject.Properties['type'] -and $cAuthor.type) { [string]$cAuthor.type }
                     else { 'User' }
            [pscustomobject]@{ login = [string]$cAuthor.login; __typename = $tName }
        }
        else { $null }
        $assoc = if ($c.PSObject.Properties['authorAssociation'] -and $c.authorAssociation) { [string]$c.authorAssociation }
                 elseif ($c.PSObject.Properties['author_association'] -and $c.author_association) { [string]$c.author_association }
                 else { '' }
        [pscustomobject]@{
            author            = $normAuthor
            authorAssociation = $assoc
            body              = if ($c.PSObject.Properties['body']) { [string]$c.body } else { '' }
            createdAt         = Get-PrMetadataTimestamp -Item $c -Name 'createdAt' -RestName 'created_at'
        }
    }
}

function Test-IsBot {
    param($Author)
    if ($null -eq $Author) { return $true }
    if ($Author.PSObject.Properties['__typename'] -and $Author.__typename -eq 'Bot') { return $true }
    $login = [string]$Author.login
    if ([string]::IsNullOrWhiteSpace($login)) { return $true }
    if ($login.EndsWith('[bot]', [StringComparison]::OrdinalIgnoreCase) -or
        $login -in @('copilot-pull-request-reviewer', 'github-actions', 'vcpkg-pr-bot', 'dependabot', 'microsoft-github-policy-service')) {
        return $true
    }
    return $false
}

function Get-ClaState {
    param($Pr, $HeadCommit)

    $prAuthor = if ($Pr.author) { [string]$Pr.author.login } else { '' }
    $requested = $false
    $signatureAt = $null
    $history = if ($Pr.PSObject.Properties['claHistory']) { @($Pr.claHistory) } else { @() }
    foreach ($comment in (@($Pr.comments.nodes) + $history)) {
        $login = if ($comment.author) { [string]$comment.author.login } else { '' }
        $body = [string]$comment.body
        if ($login -match '^microsoft-github-policy-service(?:\[bot\])?$' -and
            $body -match '(?i)please read the following Contributor License Agreement\s*\(CLA\)') {
            $requested = $true
        }
        elseif ($prAuthor -and $login -ieq $prAuthor -and
                $body -match '(?im)^[ \t]*@microsoft-github-policy-service(?:\[bot\])?[ \t]+agree(?:[ \t]+company[ \t]*=[ \t]*(?:"[^"\r\n]*"|''[^''\r\n]*''))?[ \t]*\r?$') {
            $at = Get-PrMetadataTimestamp -Item $comment -Name 'createdAt' -RestName 'created_at'
            if ($at) { $signatureAt = Get-LatestPrTimestamp @($signatureAt, $at) }
        }
    }

    $check = $null
    if ($HeadCommit -and $HeadCommit.PSObject.Properties['statusCheckRollup'] -and
        $HeadCommit.statusCheckRollup -and $HeadCommit.statusCheckRollup.contexts) {
        foreach ($ctx in $HeadCommit.statusCheckRollup.contexts.nodes) {
            if ($ctx.__typename -eq 'CheckRun' -and $ctx.name -ieq 'license/cla') {
                $check = $ctx
                break
            }
        }
    }
    $checkPassed = $null -ne $check -and $check.PSObject.Properties['conclusion'] -and $check.conclusion -ieq 'SUCCESS'
    $checkSaysUnsigned = $null -ne $check -and $check.PSObject.Properties['title'] -and
        $check.title -imatch 'Contributor License Agreement is not agreed yet'
    if ($checkPassed) { return $null }
    if ($signatureAt -and $null -ne $check) {
        return [pscustomobject]@{ status = 'needs-maintainer'; reason = "CLA signed by @$prAuthor; license/cla check has not passed"; signatureAt = $signatureAt }
    }
    if (-not $signatureAt) {
        $hasPrevious = Get-ClaHistoryCursor -Pr $Pr
        if ($hasPrevious -and ($requested -or $null -ne $check)) { return [pscustomobject]@{ status = 'needs-history'; cursor = $hasPrevious } }
        if ($requested -or $checkSaysUnsigned) {
            return [pscustomobject]@{ status = 'waiting-for-contributor'; reason = 'CLA bot requested a signature; contributor has not signed'; signatureAt = $null }
        }
    }
    return $null
}

function Get-ClaHistoryCursor {
    param($Pr)

    if ($Pr.PSObject.Properties['claHistoryComplete'] -and $Pr.claHistoryComplete) { return $null }
    $comments = $Pr.comments
    $count = @($comments.nodes).Count
    $pageInfo = if ($comments.PSObject.Properties['pageInfo']) { $comments.pageInfo } else { $null }
    if ($pageInfo -and $pageInfo.PSObject.Properties['hasPreviousPage']) {
        if ($pageInfo.hasPreviousPage) {
            if ($pageInfo.PSObject.Properties['startCursor'] -and $pageInfo.startCursor) { return [string]$pageInfo.startCursor }
            throw "Missing CLA comment history cursor for PR #$($Pr.number)."
        }
        return $null
    }
    $total = if ($Pr.PSObject.Properties['commentCount'] -and $null -ne $Pr.commentCount) { [int]$Pr.commentCount } else { $null }
    if ($null -ne $total) {
        $historyCount = if ($Pr.PSObject.Properties['claHistory']) { @($Pr.claHistory).Count } else { 0 }
        if ($count -ge $total -or $historyCount -ge $total) { return $null }
        return 'rest'
    }
    # MCP's get_comments defaults to 30; a full page is not proof of complete history.
    if ($count -ge 30) { return 'rest' }
    return $null
}

function Get-ClaHistory {
    param($Prs, $Auth)

    $query = @'
query {
  repository(owner: "microsoft", name: "vcpkg") {
    REPLACE
  }
}
'@
    $pending = @($Prs | Where-Object {
        $head = if ($_.headCommit.nodes.Count -gt 0) { $_.headCommit.nodes[0].commit } else { $null }
        $state = Get-ClaState -Pr $_ -HeadCommit $head
        $state -and $state.status -eq 'needs-history'
    })
    while ($pending.Count -gt 0) {
        $batch = @($pending | Select-Object -First 10)
        $fragments = foreach ($pr in $batch) {
            $cursor = Get-ClaHistoryCursor -Pr $pr
            if ($cursor -eq 'rest') { throw "Missing GraphQL CLA comment history cursor for PR #$($pr.number)." }
@"
    pr$($pr.number): pullRequest(number: $($pr.number)) {
      comments(last: 100, before: "$cursor") {
        pageInfo { hasPreviousPage startCursor }
        nodes { author { login __typename } authorAssociation body createdAt }
      }
    }
"@
        }
        $data = Invoke-GhGraphQl -Query ($query.Replace('REPLACE', ($fragments -join "`n"))) -Auth $Auth
        foreach ($pr in $batch) {
            $prop = "pr$($pr.number)"
            $comments = $data.repository.$prop.comments
            $pr.comments.pageInfo = $comments.pageInfo
            $previous = if ($pr.PSObject.Properties['claHistory']) { @($pr.claHistory) } else { @() }
            $pr | Add-Member -NotePropertyName claHistory -NotePropertyValue (@($previous) + @($comments.nodes)) -Force
            if (-not $comments.pageInfo.hasPreviousPage) {
                $pr | Add-Member -NotePropertyName claHistoryComplete -NotePropertyValue $true -Force
            }
        }
        $pending = @($pending | Where-Object {
            $pr = $_
            $head = if ($pr.headCommit.nodes.Count -gt 0) { $pr.headCommit.nodes[0].commit } else { $null }
            $state = Get-ClaState -Pr $pr -HeadCommit $head
            $state -and $state.status -eq 'needs-history'
        })
    }
}

function Get-PrMetadataTimestamp {
    param($Item, [string]$Name, [string]$RestName)

    foreach ($property in @($Name, $RestName)) {
        if ($Item.PSObject.Properties[$property] -and $Item.$property) {
            return ([datetime]$Item.$property).ToUniversalTime()
        }
    }
}

function Get-LatestPrTimestamp {
    param([object[]]$Timestamps)

    $latest = $null
    foreach ($timestamp in $Timestamps) {
        if (-not $timestamp) { continue }
        $at = ([datetime]$timestamp).ToUniversalTime()
        if ($null -eq $latest -or $at -gt $latest) {
            $latest = $at
        }
    }
    return $latest
}

function Get-EarliestPrTimestamp {
    param([object[]]$Timestamps)

    $earliest = $null
    foreach ($timestamp in $Timestamps) {
        if (-not $timestamp) { continue }
        $at = ([datetime]$timestamp).ToUniversalTime()
        if ($null -eq $earliest -or $at -lt $earliest) {
            $earliest = $at
        }
    }
    return $earliest
}

function Get-PrReadyForReviewTimestamp {
    param($Pr)

    return Get-LatestPrTimestamp @(
        Get-PrMetadataTimestamp -Item $Pr -Name 'readyForReviewAt' -RestName 'ready_for_review_at'
        if ($Pr.PSObject.Properties['timelineItems'] -and $Pr.timelineItems) {
            $events = if ($Pr.timelineItems.PSObject.Properties['nodes']) { $Pr.timelineItems.nodes } else { $Pr.timelineItems }
            foreach ($event in $events) {
                if (($event.PSObject.Properties['__typename'] -and $event.__typename -eq 'ReadyForReviewEvent') -or
                    ($event.PSObject.Properties['event'] -and $event.event -eq 'ready_for_review')) {
                    Get-PrMetadataTimestamp -Item $event -Name 'createdAt' -RestName 'created_at'
                }
            }
        }
    )
}

function Test-IsMaintainer {
    param(
        $Author,
        [string]$AuthorAssociation,
        [string]$PrAuthorLogin
    )
    if (Test-IsBot $Author) { return $false }
    $login = [string]$Author.login
    if (-not [string]::IsNullOrWhiteSpace($PrAuthorLogin) -and $login -ieq $PrAuthorLogin) {
        return $false
    }
    if ($maintainerSet.Contains($login)) { return $true }
    if ($AuthorAssociation -in @('OWNER', 'MEMBER', 'COLLABORATOR')) { return $true }
    return $false
}

function Test-IsMasterOrFixupMergeCommit {
    param(
        $Commit,
        [string]$BaseRefName
    )
    $headline = [string]$Commit.messageHeadline
    $parentCount = if ($Commit.parents) { [int]$Commit.parents.totalCount } else { 1 }
    if ($parentCount -le 1) { return $false }

    $baseMergePattern = '^Merge (?:branch|remote-tracking branch) ([''"]?)(?:origin/|upstream/)?{0}\1(?:$| (?:into|of) )' -f [regex]::Escape($BaseRefName)
    if ($headline -cmatch $baseMergePattern) {
        return $true
    }
    if ($headline -match "^Merge pull request #\d+ from ([^/\s]+)/") {
        $fromOwner = $Matches[1]
        if ($maintainerSet.Contains($fromOwner)) {
            return $true
        }
    }
    if ($Commit.author -and $Commit.author.user -and $Commit.author.user.login) {
        if ($maintainerSet.Contains([string]$Commit.author.user.login)) {
            return $true
        }
    }
    return $false
}

function Read-LocalResult {
    param([int]$Number)
    $dir = Join-Path $ReviewsRoot "pr-$Number"
    $resultPath = Join-Path $dir 'result.json'
    $reportPath = Join-Path $dir 'report.md'
    $hasReport = Test-Path -LiteralPath $reportPath -PathType Leaf
    if (-not (Test-Path -LiteralPath $resultPath -PathType Leaf)) {
        return [pscustomobject]@{ valid = $false; hasReport = $hasReport; data = $null }
    }
    try {
        $data = Get-Content -LiteralPath $resultPath -Raw | ConvertFrom-Json -NoEnumerate
        $valid = ($null -ne $data) -and
            ($data.verdict -cin $verdicts) -and
            ($data.reviewedHeadSha -is [string]) -and
            ($data.reviewedHeadSha -cmatch '^[0-9a-f]{40}$')
        return [pscustomobject]@{ valid = $valid; hasReport = $hasReport; data = $data }
    }
    catch {
        return [pscustomobject]@{ valid = $false; hasReport = $hasReport; data = $null }
    }
}

# 1. Discover locally tracked PRs and choose data acquisition mode
$trackedNumbers = Get-LocallyTrackedPrNumbers
$candidateSet = [System.Collections.Generic.HashSet[int]]::new()
$prDetails = @{}

if ($PreFetchedDataPath -and $PreFetchedDataPath.Count -gt 0) {
    # Mode C: Merge base data (if any) + MCP-collected JSON files
    if ($BaseDataPath -and (Test-Path -LiteralPath $BaseDataPath -PathType Leaf)) {
        $baseData = Get-Content -LiteralPath $BaseDataPath -Raw | ConvertFrom-Json -NoEnumerate
        if ($baseData.PSObject.Properties['candidates'] -and $baseData.candidates) {
            foreach ($c in $baseData.candidates) {
                [void]$candidateSet.Add([int]$c)
            }
        }
        if ($baseData.PSObject.Properties['prs'] -and $baseData.prs) {
            foreach ($prop in $baseData.prs.PSObject.Properties) {
                $prDetails[[int]$prop.Name] = $prop.Value
            }
        }
    }

    foreach ($path in $PreFetchedDataPath) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "PreFetchedDataPath not found: $path"
        }
        $chunk = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -NoEnumerate
        if ($chunk -is [array]) {
            foreach ($entry in $chunk) {
                Merge-McpPrEntry -PrDetails $prDetails -Entry $entry
            }
        }
        else {
            if ($chunk.PSObject.Properties['candidates'] -and $chunk.candidates) {
                foreach ($c in $chunk.candidates) {
                    [void]$candidateSet.Add([int]$c)
                }
            }
            if ($chunk.PSObject.Properties['prs'] -and $chunk.prs) {
                if ($chunk.prs -is [array]) {
                    foreach ($entry in $chunk.prs) {
                        Merge-McpPrEntry -PrDetails $prDetails -Entry $entry
                    }
                }
                else {
                    foreach ($prop in $chunk.prs.PSObject.Properties) {
                        $entry = $prop.Value
                        if (-not $entry.PSObject.Properties['number']) {
                            $entry | Add-Member -NotePropertyName number -NotePropertyValue ([int]$prop.Name)
                        }
                        Merge-McpPrEntry -PrDetails $prDetails -Entry $entry
                    }
                }
            }
        }
    }

    $allNumbers = [System.Collections.Generic.HashSet[int]]::new($candidateSet)
    foreach ($n in $trackedNumbers) { [void]$allNumbers.Add($n) }
    foreach ($n in $prDetails.Keys) { [void]$allNumbers.Add([int]$n) }
    $sortedNumbers = @($allNumbers | Sort-Object)
}
else {
    $auth = if ($ForceFallback) {
        [pscustomobject]@{ mode = 'none'; token = $null }
    }
    else {
        Get-GraphQlAuth
    }

    if ($auth.mode -eq 'none') {
        # Mode B: Unauthenticated REST + local git + emit compact MCP worklist
        $worklist = Invoke-UnauthenticatedRestFallback -TrackedNumbers $trackedNumbers
        ConvertTo-Json -InputObject $worklist -Depth 6
        exit 0
    }

    # Mode A: Fast path via authenticated GraphQL (GITHUB_TOKEN/GH_TOKEN or gh)
    $searchQueryString = "repo:microsoft/vcpkg is:pr is:open draft:false updated:>=$cutoffDate"
    $searchGraphQl = @'
query($q: String!, $cursor: String) {
  search(query: $q, type: ISSUE, first: 100, after: $cursor) {
    pageInfo { hasNextPage endCursor }
    nodes {
      ... on PullRequest { number }
    }
  }
}
'@

    $cursor = $null
    do {
        $vars = @{ q = $searchQueryString }
        if ($cursor) { $vars['cursor'] = $cursor }
        $data = Invoke-GhGraphQl -Query $searchGraphQl -Variables $vars -Auth $auth
        foreach ($node in $data.search.nodes) {
            if ($node -and $node.PSObject.Properties['number'] -and $node.number) {
                [void]$candidateSet.Add([int]$node.number)
            }
        }
        $hasNext = [bool]$data.search.pageInfo.hasNextPage
        $cursor = $data.search.pageInfo.endCursor
    } while ($hasNext -and $cursor)

    $allNumbers = [System.Collections.Generic.HashSet[int]]::new($candidateSet)
    foreach ($n in $trackedNumbers) { [void]$allNumbers.Add($n) }
    $sortedNumbers = @($allNumbers | Sort-Object)
    $batchSize = 10

    for ($i = 0; $i -lt $sortedNumbers.Count; $i += $batchSize) {
        $end = [Math]::Min($i + $batchSize - 1, $sortedNumbers.Count - 1)
        $batch = $sortedNumbers[$i..$end]

        $fragments = foreach ($num in $batch) {
@"
    pr$num`: pullRequest(number: $num) {
      number
      state
      isDraft
      createdAt
      updatedAt
      baseRefName
      headRefOid
      mergeStateStatus
      reviewDecision
      author { login __typename }
      autoMergeRequest { enabledAt }
      labels(first: 20) { nodes { name } }
      files(first: 100) { nodes { path } }
      commits(last: 10) {
        nodes {
          commit {
            oid
            committedDate
            messageHeadline
            parents(first: 3) { totalCount }
            author { user { login } }
          }
        }
      }
      headCommit: commits(last: 1) {
        nodes {
          commit {
            checkSuites(first: 100) {
              nodes { createdAt }
            }
            statusCheckRollup {
              state
              contexts(first: 100) {
                nodes {
                  __typename
                  ... on CheckRun { name status conclusion title completedAt }
                  ... on StatusContext { context state createdAt }
                }
              }
            }
          }
        }
      }
      timelineItems(itemTypes: [READY_FOR_REVIEW_EVENT], last: 1) {
        nodes {
          __typename
          ... on ReadyForReviewEvent { createdAt }
        }
      }
      reviews(last: 30) {
        nodes {
          author { login __typename }
          authorAssociation
          state
          body
          submittedAt
          commit { oid }
          comments { totalCount }
        }
      }
      comments(last: 100) {
        totalCount
        pageInfo { hasPreviousPage startCursor }
        nodes {
          author { login __typename }
          authorAssociation
          body
          createdAt
        }
      }
    }
"@
        }

        $query = "query { repository(owner: `"microsoft`", name: `"vcpkg`") {`n$($fragments -join "`n")`n} }"
        $data = Invoke-GhGraphQl -Query $query -Auth $auth
        foreach ($num in $batch) {
            $prop = "pr$num"
            if ($data.repository.PSObject.Properties[$prop] -and $data.repository.$prop) {
                $prDetails[$num] = $data.repository.$prop
            }
        }
    }
}

if (-not $Full) {
    $claPrs = @($sortedNumbers | ForEach-Object { $prDetails[$_] } | Where-Object {
        $_ -and $_.state -eq 'OPEN' -and (-not $_.isDraft) -and $candidateSet.Contains([int]$_.number)
    })
    if ($PreFetchedDataPath -and $PreFetchedDataPath.Count -gt 0) {
        $missingClaHistory = @($claPrs | Where-Object {
            $head = if ($_.headCommit.nodes.Count -gt 0) { $_.headCommit.nodes[0].commit } else { $null }
            $state = Get-ClaState -Pr $_ -HeadCommit $head
            $state -and $state.status -eq 'needs-history'
        })
        if ($missingClaHistory.Count -gt 0) {
            [IO.Directory]::CreateDirectory($InvestigationRoot) | Out-Null
            $baseOutPath = Join-Path $InvestigationRoot 'review-plan-base.json'
            $prsMap = [ordered]@{}
            foreach ($num in ($prDetails.Keys | Sort-Object)) { $prsMap["$num"] = $prDetails[$num] }
            $basePayload = [pscustomobject]@{
                discoveryDate = $DiscoveryDate.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
                cutoffDate = $cutoffDate
                candidates = @($candidateSet | Sort-Object)
                prs = $prsMap
            }
            [IO.File]::WriteAllText($baseOutPath, (ConvertTo-Json -InputObject $basePayload -Depth 10) + "`n")
            $worklist = [pscustomobject]@{
                status = 'needs-mcp-enrichment'
                reason = 'Targeted CLA comment history is required'
                baseDataPath = $baseOutPath
                mcpWorklist = [pscustomobject]@{
                    prsNeedingClaHistory = @($missingClaHistory | ForEach-Object {
                        $nextPage = if ($_.PSObject.Properties['claHistoryPage'] -and $_.claHistoryPage) { [int]$_.claHistoryPage + 1 } else { 1 }
                        [pscustomobject]@{ number = [int]$_.number; page = $nextPage }
                    })
                }
            }
            ConvertTo-Json -InputObject $worklist -Depth 6
            exit 0
        }
    }
    else {
        Get-ClaHistory -Prs $claPrs -Auth $auth
    }
}

# Recover incomplete validation recorded only in the previous index.
$legacyIncomplete = @{}
$indexPath = Join-Path $ReviewsRoot 'index.md'
if (Test-Path -LiteralPath $indexPath -PathType Leaf) {
    $section = ''
    $reportRow = '^-\s+\([^)]*\) .*\[#(?<number>\d+)\]\(https://github\.com/microsoft/vcpkg/pull/\k<number>\) - .+\(pr-\k<number>/report\.md\)'
    foreach ($line in [IO.File]::ReadLines($indexPath)) {
        if ($line -cmatch '^#{1,6}\s+(?<section>.+)$') {
            $section = $Matches.section.Trim()
        }
        elseif ($line -cmatch ($reportRow + '.*? \(review incomplete: (?<reason>.+)\)$') -or
                ($section -ceq 'skipped' -and $line -cmatch ($reportRow + ' \((?<reason>.+)\)$'))) {
            $legacyIncomplete[[int]$Matches.number] = $Matches.reason
        }
    }
}

# 4. Classify each PR
$cleanup = [System.Collections.Generic.List[pscustomobject]]::new()
$review = [System.Collections.Generic.List[pscustomobject]]::new()
$followUp = [System.Collections.Generic.List[pscustomobject]]::new()
$reuse = [System.Collections.Generic.List[pscustomobject]]::new()
$triage = [System.Collections.Generic.List[pscustomobject]]::new()
$waiting = [System.Collections.Generic.List[pscustomobject]]::new()
$nonCandidates = [System.Collections.Generic.List[pscustomobject]]::new()
$snapshot = [System.Collections.Generic.List[pscustomobject]]::new()

function Set-CurrentReviewMarker {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Entry,

        [Parameter(Mandatory)]
        [bool]$HasCurrentReview
    )

    if ($HasCurrentReview) {
        $Entry | Add-Member -NotePropertyName retainedReview -NotePropertyValue $true -Force
    }
}

foreach ($num in $sortedNumbers) {
    $pr = $prDetails[$num]
    if ($null -eq $pr) { continue }

    $ports = @(
        $pr.files.nodes |
            ForEach-Object { $_.path } |
            Where-Object { $_ -match '^ports/([^/]+)/' } |
            ForEach-Object { $Matches[1] } |
            Sort-Object -Unique
    )
    $local = Read-LocalResult -Number $num

    # Terminal states: merged or closed -> cleanup
    if ($pr.state -in @('MERGED', 'CLOSED')) {
        $cleanup.Add([pscustomobject]@{
            number = $num
            state  = $pr.state
            ports  = $ports
        })
        continue
    }

    $isCandidate = (-not $pr.isDraft) -and $candidateSet.Contains($num)
    $lastReplyAt = Get-LatestPrTimestamp @(
        foreach ($rev in $pr.reviews.nodes) { $rev.submittedAt }
        foreach ($comment in $pr.comments.nodes) { $comment.createdAt }
    )
    $readyForReviewAt = Get-PrReadyForReviewTimestamp -Pr $pr
    $entry = [pscustomobject]@{
        number                = $num
        candidate             = $isCandidate
        ports                 = $ports
        status                = $null
        reason                = $null
        maintainerAttentionAt = $null
        lastReplyAt           = $lastReplyAt
        lastActivityAt        = Get-LatestPrTimestamp @($pr.updatedAt, $lastReplyAt, $readyForReviewAt)
    }
    $snapshot.Add($entry)

    # Draft -> retain artifacts, non-candidate
    if ($pr.isDraft) {
        $entry.status = 'draft'
        $nonCandidates.Add($entry)
        continue
    }

    # Open, non-draft, outside 30-day window -> retained
    if (-not $isCandidate) {
        $entry.status = 'retained'
        $nonCandidates.Add($entry)
        continue
    }

    # Candidate PR analysis
    $prAuthor = if ($pr.author) { [string]$pr.author.login } else { '' }
    $labelNames = @(
        if ($pr.PSObject.Properties['labels'] -and $pr.labels -and $pr.labels.nodes) {
            $pr.labels.nodes | ForEach-Object { [string]$_.name }
        }
    )
    $hasTeamReviewLabel = @($labelNames | Where-Object { $_ -ieq 'requires:vcpkg-team-review' }).Count -gt 0
    $commits = @($pr.commits.nodes | ForEach-Object { $_.commit })
    $latestCommit = if ($commits.Count -gt 0) { $commits[$commits.Count - 1] } else { $null }
    $latestCommitAt = if ($latestCommit -and $latestCommit.committedDate) { ([datetime]$latestCommit.committedDate).ToUniversalTime() } else { [datetime]::MinValue }
    $headCommitNode = if ($pr.headCommit -and $pr.headCommit.nodes.Count -gt 0) { $pr.headCommit.nodes[0].commit } else { $null }
    # Suite creation approximates the push time; it is not used to decide whether an approval is current.
    $headCommitArrivalAt = if ($headCommitNode -and $headCommitNode.PSObject.Properties['checkSuites'] -and $headCommitNode.checkSuites) {
        Get-EarliestPrTimestamp @($headCommitNode.checkSuites.nodes | ForEach-Object { $_.createdAt })
    }
    if ($latestCommitAt -ne [datetime]::MinValue -and $latestCommitAt -gt $entry.lastActivityAt) {
        $entry.lastActivityAt = $latestCommitAt
    }

    # Failed checks summary on latest commit
    $failedChecks = [System.Collections.Generic.List[string]]::new()
    $failedCheckTimes = [System.Collections.Generic.List[datetime]]::new()
    if ($headCommitNode -and $headCommitNode.PSObject.Properties['statusCheckRollup'] -and
        $headCommitNode.statusCheckRollup -and $headCommitNode.statusCheckRollup.contexts) {
        foreach ($ctx in $headCommitNode.statusCheckRollup.contexts.nodes) {
            if ($ctx.__typename -eq 'CheckRun' -and $ctx.PSObject.Properties['conclusion'] -and
                $ctx.conclusion -in @('FAILURE', 'TIMED_OUT', 'ACTION_REQUIRED')) {
                $failedChecks.Add([string]$ctx.name)
                $at = Get-PrMetadataTimestamp -Item $ctx -Name 'completedAt' -RestName 'completed_at'
                if ($at) { $failedCheckTimes.Add($at) }
            }
            elseif ($ctx.__typename -eq 'StatusContext' -and $ctx.state -in @('FAILURE', 'ERROR')) {
                $failedChecks.Add([string]$ctx.context)
                $at = Get-PrMetadataTimestamp -Item $ctx -Name 'createdAt' -RestName 'created_at'
                if ($at) { $failedCheckTimes.Add($at) }
            }
        }
    }

    # Latest maintainer events & latest approval
    $latestApproval = $null
    $latestMaintainerEvent = $null
    $latestContributorComment = $null

    foreach ($rev in $pr.reviews.nodes) {
        if (-not $rev.submittedAt) { continue }
        $at = ([datetime]$rev.submittedAt).ToUniversalTime()
        $login = if ($rev.author) { [string]$rev.author.login } else { '' }
        $hasBody = (-not [string]::IsNullOrWhiteSpace([string]$rev.body)) -or
            ($rev.PSObject.Properties['comments'] -and $rev.comments -and [int]$rev.comments.totalCount -gt 0) -or
            ($rev.PSObject.Properties['fromRest'] -and [bool]$rev.fromRest -and $rev.state -eq 'COMMENTED')

        if (Test-IsMaintainer -Author $rev.author -AuthorAssociation ([string]$rev.authorAssociation) -PrAuthorLogin $prAuthor) {
            if ($rev.state -eq 'APPROVED') {
                if ($null -eq $latestApproval -or $at -gt $latestApproval.at) {
                    $latestApproval = [pscustomobject]@{
                        login     = $login
                        at        = $at
                        commitOid = if ($rev.commit) { [string]$rev.commit.oid } else { $null }
                    }
                }
            }
            # Dismissal revokes the decision, not feedback still visible on the PR.
            if ($rev.state -in @('CHANGES_REQUESTED', 'APPROVED') -or ($rev.state -in @('COMMENTED', 'DISMISSED') -and $hasBody)) {
                if ($null -eq $latestMaintainerEvent -or $at -gt $latestMaintainerEvent.at) {
                    $latestMaintainerEvent = [pscustomobject]@{
                        login = $login
                        at    = $at
                        kind  = if ($rev.state -eq 'DISMISSED') { 'COMMENT' } else { [string]$rev.state }
                    }
                }
            }
        }
        elseif (-not (Test-IsBot $rev.author) -and $login -ieq $prAuthor -and $hasBody) {
            if ($null -eq $latestContributorComment -or $at -gt $latestContributorComment.at) {
                $latestContributorComment = [pscustomobject]@{ login = $login; at = $at }
            }
        }
    }

    foreach ($c in $pr.comments.nodes) {
        if (-not $c.createdAt) { continue }
        $at = ([datetime]$c.createdAt).ToUniversalTime()
        $login = if ($c.author) { [string]$c.author.login } else { '' }
        if (Test-IsMaintainer -Author $c.author -AuthorAssociation ([string]$c.authorAssociation) -PrAuthorLogin $prAuthor) {
            if ($null -eq $latestMaintainerEvent -or $at -gt $latestMaintainerEvent.at) {
                $latestMaintainerEvent = [pscustomobject]@{
                    login = $login
                    at    = $at
                    kind  = 'COMMENT'
                }
            }
        }
        elseif (-not (Test-IsBot $c.author) -and $login -ieq $prAuthor) {
            if ($null -eq $latestContributorComment -or $at -gt $latestContributorComment.at) {
                $latestContributorComment = [pscustomobject]@{ login = $login; at = $at }
            }
        }
    }

    $entry.maintainerAttentionAt = Get-LatestPrTimestamp @(
        if ($pr.PSObject.Properties['createdAt']) { $pr.createdAt }
        if ($headCommitArrivalAt) { $headCommitArrivalAt }
        elseif ($latestCommitAt -ne [datetime]::MinValue) { $latestCommitAt }
        if ($latestContributorComment) { $latestContributorComment.at }
        $readyForReviewAt
    )

    # Check whether maintainer approval is current (not superseded by CHANGES_REQUESTED or unseen commits)
    $approvalActive = $false
    $approvalHasFixupOrMasterOnly = $false
    if ($null -ne $latestApproval -and $pr.reviewDecision -ne 'CHANGES_REQUESTED') {
        $supersededByChangesRequested = ($null -ne $latestMaintainerEvent) -and
            ($latestMaintainerEvent.kind -eq 'CHANGES_REQUESTED') -and
            ($latestMaintainerEvent.at -gt $latestApproval.at)
        if (-not $supersededByChangesRequested) {
            if ($latestApproval.commitOid -eq $pr.headRefOid) {
                $approvalActive = $true
            }
            else {
                $commitsAfterApproval = @($commits | Where-Object { ([datetime]$_.committedDate).ToUniversalTime() -gt $latestApproval.at })
                if ($commitsAfterApproval.Count -gt 0) {
                    $allBenign = $true
                    foreach ($c in $commitsAfterApproval) {
                        if (-not (Test-IsMasterOrFixupMergeCommit -Commit $c -BaseRefName $pr.baseRefName)) {
                            $allBenign = $false
                            break
                        }
                    }
                    if ($allBenign) {
                        $approvalActive = $true
                        $approvalHasFixupOrMasterOnly = $true
                    }
                }
            }
        }
    }

    # A current approval can leave a maintainer action outstanding even in a full run.
    if ($approvalActive) {
        $entry.maintainerAttentionAt = Get-LatestPrTimestamp @(
            $entry.maintainerAttentionAt
            $latestApproval.at
            $failedCheckTimes
        )
    }

    if ($Full) {
        $review.Add([pscustomobject]@{
            number                  = $num
            ports                   = $ports
            headRefOid              = $pr.headRefOid
            baseRefName             = $pr.baseRefName
            previousReviewedHeadSha = if ($local.valid) { $local.data.reviewedHeadSha } else { $null }
            reason                  = 'full'
        })
        $entry.status = 'pending'
        continue
    }

    $claState = Get-ClaState -Pr $pr -HeadCommit $headCommitNode
    $hasReview = $local.valid -and $local.hasReport
    $incompleteReason = $null
    if ($hasReview) {
        $incompleteReason = if ($local.data.PSObject.Properties['reviewIncompleteReason']) {
            $local.data.reviewIncompleteReason
        }
        else {
            $legacyIncomplete[$num]
        }
        if ($null -ne $incompleteReason -and (
            $incompleteReason -isnot [string] -or [string]::IsNullOrWhiteSpace($incompleteReason) -or $incompleteReason -match '[\r\n]'
        )) {
            throw "Invalid reviewIncompleteReason for PR #${num}; expected a single-line reason or null."
        }
    }

    $hasCurrentReview = $hasReview -and $local.data.reviewedHeadSha -eq $pr.headRefOid
    if ($hasCurrentReview -and $incompleteReason) {
        $followUp.Add([pscustomobject]@{
            number                 = $num
            ports                  = $ports
            headRefOid             = $pr.headRefOid
            baseRefName            = $pr.baseRefName
            verdict                = $local.data.verdict
            reviewIncompleteReason = $incompleteReason
        })
    }

    if ($claState) {
        $entry.status = $claState.status
        $entry.reason = $claState.reason
        if ($claState.status -eq 'needs-maintainer') {
            $entry.maintainerAttentionAt = Get-LatestPrTimestamp @($entry.maintainerAttentionAt, $claState.signatureAt)
            $triage.Add($entry)
        }
        else {
            $waiting.Add($entry)
        }
        continue
    }

    if ($approvalActive) {
        Set-CurrentReviewMarker -Entry $entry -HasCurrentReview $hasCurrentReview
        $blockers = [System.Collections.Generic.List[string]]::new()
        if ($pr.mergeStateStatus -eq 'DIRTY') {
            $blockers.Add('merge conflict')
        }
        if ($failedChecks.Count -gt 0) {
            $blockers.Add("failed checks: $($failedChecks -join ', ')")
        }

        if ($null -ne $pr.autoMergeRequest) {
            if ($blockers.Count -gt 0) {
                $entry.status = 'needs-maintainer'
                $entry.reason = "auto-complete blocked: $($blockers -join '; ')"
                $triage.Add($entry)
            }
            else {
                $entry.status = 'auto-complete'
                $waiting.Add($entry)
            }
            continue
        }
        else {
            if ($blockers.Count -gt 0) {
                $entry.reason = "approved by @$($latestApproval.login) without auto-complete; $($blockers -join '; ')"
            }
            elseif ($latestContributorComment -and $latestContributorComment.at -gt $latestApproval.at) {
                $entry.reason = "contributor replied after @$($latestApproval.login)'s approval"
            }
            elseif ($approvalHasFixupOrMasterOnly) {
                $entry.reason = "merged fixup/master after @$($latestApproval.login)'s approval"
            }
            else {
                $entry.status = 'approved-no-autocomplete'
                $autoMergeUnverified = ($pr.PSObject.Properties['autoMergeKnown'] -and (-not [bool]$pr.autoMergeKnown))
                $entry.reason = if ($autoMergeUnverified) {
                    "approved by @$($latestApproval.login) (auto-complete status unverified via MCP)"
                }
                else {
                    "approved by @$($latestApproval.login), no auto-complete"
                }
            }
            if (-not $entry.status) { $entry.status = 'needs-maintainer' }
            $triage.Add($entry)
            continue
        }
    }

    # Check requires:vcpkg-team-review label (valid SLA exit, awaits team discussion)
    if ($hasTeamReviewLabel) {
        $entry.status = 'team-review'
        $entry.reason = 'requires:vcpkg-team-review'
        Set-CurrentReviewMarker -Entry $entry -HasCurrentReview $hasCurrentReview
        $waiting.Add($entry)
        continue
    }

    # Check maintainer-responded (waiting-for-contributor) vs contributor reply / fixup merge
    if ($null -ne $latestMaintainerEvent) {
        $maintainerDate = $latestMaintainerEvent.at.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
        $noNewCommits = $latestCommitAt -le $latestMaintainerEvent.at
        $noNewContributorReply = ($null -eq $latestContributorComment) -or ($latestContributorComment.at -le $latestMaintainerEvent.at)

        if ($noNewCommits -and $noNewContributorReply) {
            $ageHours = ($discoveryUtc - $latestMaintainerEvent.at).TotalHours
            $entry.status = 'waiting-for-contributor'
            $entry.reason = if ($ageHours -gt 24) {
                "@$($latestMaintainerEvent.login) responded $maintainerDate (>1d, consider draft)"
            }
            else {
                "@$($latestMaintainerEvent.login) responded $maintainerDate"
            }
            Set-CurrentReviewMarker -Entry $entry -HasCurrentReview $hasCurrentReview
            $waiting.Add($entry)
            continue
        }

        if ($noNewCommits -and (-not $noNewContributorReply)) {
            $entry.status = 'needs-maintainer'
            $entry.reason = "contributor replied after @$($latestMaintainerEvent.login) (no new commits)"
            Set-CurrentReviewMarker -Entry $entry -HasCurrentReview $hasCurrentReview
            $triage.Add($entry)
            continue
        }

        # Commits were pushed after maintainer event: check if only master/fixup merges
        $commitsAfterMaintainer = @($commits | Where-Object { ([datetime]$_.committedDate).ToUniversalTime() -gt $latestMaintainerEvent.at })
        if ($commitsAfterMaintainer.Count -gt 0) {
            $allBenign = $true
            foreach ($c in $commitsAfterMaintainer) {
                if (-not (Test-IsMasterOrFixupMergeCommit -Commit $c -BaseRefName $pr.baseRefName)) {
                    $allBenign = $false
                    break
                }
            }
            if ($allBenign) {
                $entry.status = 'needs-maintainer'
                $entry.reason = "merged fixup/master after @$($latestMaintainerEvent.login)"
                Set-CurrentReviewMarker -Entry $entry -HasCurrentReview $hasCurrentReview
                $triage.Add($entry)
                continue
            }
        }
    }

    if ($hasCurrentReview) {
        if ($incompleteReason) {
            $entry | Add-Member -NotePropertyName reviewIncompleteReason -NotePropertyValue $incompleteReason
            continue
        }
        $reuse.Add([pscustomobject]@{
            number  = $num
            ports   = $ports
            verdict = $local.data.verdict
        })
        continue
    }

    # Needs AI review (new PR, unseen commits pushed, stale approval, or incomplete report)
    $reviewReason = if (-not $local.valid -or -not $local.hasReport) {
        'no-report'
    }
    elseif ($null -ne $latestApproval -and -not $approvalActive) {
        'unseen-commits-after-approval'
    }
    else {
        'head-changed'
    }
    $review.Add([pscustomobject]@{
        number                  = $num
        ports                   = $ports
        headRefOid              = $pr.headRefOid
        baseRefName             = $pr.baseRefName
        previousReviewedHeadSha = if ($local.valid) { $local.data.reviewedHeadSha } else { $null }
        reason                  = $reviewReason
        reviewIncompleteReason  = $incompleteReason
    })
    $entry.status = 'pending'
}

if ($SnapshotOutPath) {
    $parent = Split-Path -Parent $SnapshotOutPath
    if ($parent) { [IO.Directory]::CreateDirectory($parent) | Out-Null }
    $snapshotJson = ConvertTo-Json -InputObject @($snapshot) -Depth 5
    [IO.File]::WriteAllText($SnapshotOutPath, $snapshotJson + "`n")
}

$plan = [pscustomobject]@{
    discoveryDate = $DiscoveryDate.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
    cutoffDate    = $cutoffDate
    host          = Get-HostInfo
    summary       = [pscustomobject]@{
        candidates    = $candidateSet.Count
        cleanup       = $cleanup.Count
        review        = $review.Count
        followUp      = $followUp.Count
        reuse         = $reuse.Count
        triage        = $triage.Count
        waiting       = $waiting.Count
        nonCandidates = $nonCandidates.Count
    }
    cleanup       = @($cleanup)
    review        = @($review)
    followUp      = @($followUp)
    reuse         = @($reuse)
    triage        = @($triage)
    waiting       = @($waiting)
    nonCandidates = @($nonCandidates)
}

ConvertTo-Json -InputObject $plan -Depth 6
