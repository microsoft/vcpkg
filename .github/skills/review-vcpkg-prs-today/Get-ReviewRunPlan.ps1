<#
.SYNOPSIS
Discovers candidate and tracked vcpkg PRs and produces a compact run plan.

.DESCRIPTION
Queries GitHub in batched GraphQL requests for all open non-draft
microsoft/vcpkg PRs updated in the last 30 days plus any PRs tracked locally
under ReviewsRoot, InvestigationRoot, or local pr-<N>-* git branches/worktrees.
Classifies each PR against the vcpkg PR SLA state machine and optionally writes
an initial snapshot JSON for Write-ReviewIndex.ps1.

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

    [string]$SnapshotOutPath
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

function Invoke-GhGraphQl {
    param(
        [Parameter(Mandatory)]
        [string]$Query,

        [hashtable]$Variables = @{}
    )

    $args = @('api', 'graphql', '-f', "query=$Query")
    foreach ($key in $Variables.Keys) {
        $val = $Variables[$key]
        if ($null -ne $val) {
            $args += @('-f', "$key=$val")
        }
    }

    $maxAttempts = 3
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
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

function Test-IsBot {
    param($Author)
    if ($null -eq $Author) { return $true }
    if ($Author.PSObject.Properties['__typename'] -and $Author.__typename -eq 'Bot') { return $true }
    $login = [string]$Author.login
    if ([string]::IsNullOrWhiteSpace($login)) { return $true }
    if ($login -like '*[bot]' -or $login -in @('copilot-pull-request-reviewer', 'github-actions', 'vcpkg-pr-bot', 'dependabot')) {
        return $true
    }
    return $false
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

    if ($headline -match "^Merge (branch|remote-tracking branch) ['`"]?(origin/|upstream/)?$([regex]::Escape($BaseRefName))['`"]?") {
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

# 1. Discover live candidates via GitHub search
$candidateSet = [System.Collections.Generic.HashSet[int]]::new()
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
    $data = Invoke-GhGraphQl -Query $searchGraphQl -Variables $vars
    foreach ($node in $data.search.nodes) {
        if ($node -and $node.PSObject.Properties['number'] -and $node.number) {
            [void]$candidateSet.Add([int]$node.number)
        }
    }
    $hasNext = [bool]$data.search.pageInfo.hasNextPage
    $cursor = $data.search.pageInfo.endCursor
} while ($hasNext -and $cursor)

# 2. Discover locally tracked PRs (reviews, investigation dirs, worktrees, fix branches)
$allNumbers = [System.Collections.Generic.HashSet[int]]::new($candidateSet)

if (Test-Path -LiteralPath $ReviewsRoot -PathType Container) {
    foreach ($dir in Get-ChildItem -LiteralPath $ReviewsRoot -Directory -ErrorAction SilentlyContinue) {
        if ($dir.Name -match '^pr-(\d+)$') {
            [void]$allNumbers.Add([int]$Matches[1])
        }
    }
}

if (Test-Path -LiteralPath $InvestigationRoot -PathType Container) {
    foreach ($dir in Get-ChildItem -LiteralPath $InvestigationRoot -Directory -ErrorAction SilentlyContinue) {
        if ($dir.Name -match '^pr-(\d+)(?:-(?:artifacts|fix-artifacts))?$') {
            [void]$allNumbers.Add([int]$Matches[1])
        }
    }
}

if ($RepoRoot -and (Test-Path -LiteralPath $RepoRoot -PathType Container)) {
    $branches = & git -C $RepoRoot branch --list 'pr-*' --format='%(refname:short)' 2>$null
    if ($LASTEXITCODE -eq 0) {
        foreach ($b in $branches) {
            if ($b -match '^pr-(\d+)-') {
                [void]$allNumbers.Add([int]$Matches[1])
            }
        }
    }
    $wtLines = & git -C $RepoRoot worktree list --porcelain 2>$null
    if ($LASTEXITCODE -eq 0) {
        foreach ($line in $wtLines) {
            if ($line -match '^worktree\s+(.+)$') {
                $leaf = Split-Path -Leaf $Matches[1]
                if ($leaf -match '^pr-(\d+)$') {
                    [void]$allNumbers.Add([int]$Matches[1])
                }
            }
        }
    }
}

# 3. Fetch live PR metadata in batched GraphQL queries
$prDetails = @{}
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
            statusCheckRollup {
              state
              contexts(first: 100) {
                nodes {
                  __typename
                  ... on CheckRun { name status conclusion }
                  ... on StatusContext { context state }
                }
              }
            }
          }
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
      comments(last: 30) {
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
    $data = Invoke-GhGraphQl -Query $query
    foreach ($num in $batch) {
        $prop = "pr$num"
        if ($data.repository.PSObject.Properties[$prop] -and $data.repository.$prop) {
            $prDetails[$num] = $data.repository.$prop
        }
    }
}

# 4. Classify each PR
$cleanup = [System.Collections.Generic.List[pscustomobject]]::new()
$review = [System.Collections.Generic.List[pscustomobject]]::new()
$reuse = [System.Collections.Generic.List[pscustomobject]]::new()
$triage = [System.Collections.Generic.List[pscustomobject]]::new()
$waiting = [System.Collections.Generic.List[pscustomobject]]::new()
$nonCandidates = [System.Collections.Generic.List[pscustomobject]]::new()
$snapshot = [System.Collections.Generic.List[pscustomobject]]::new()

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

    # Draft -> retain artifacts, non-candidate
    if ($pr.isDraft) {
        $entry = [pscustomobject]@{
            number    = $num
            candidate = $false
            ports     = $ports
            status    = 'draft'
        }
        $nonCandidates.Add($entry)
        $snapshot.Add($entry)
        continue
    }

    # Open, non-draft, outside 30-day window -> retained
    $isCandidate = $candidateSet.Contains($num)
    if (-not $isCandidate) {
        $entry = [pscustomobject]@{
            number    = $num
            candidate = $false
            ports     = $ports
            status    = 'retained'
        }
        $nonCandidates.Add($entry)
        $snapshot.Add($entry)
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
    $latestCommitAt = if ($latestCommit) { ([datetime]$latestCommit.committedDate).ToUniversalTime() } else { [datetime]::MinValue }

    # Failed checks summary on latest commit
    $failedChecks = [System.Collections.Generic.List[string]]::new()
    $headCommitNode = if ($pr.headCommit -and $pr.headCommit.nodes.Count -gt 0) { $pr.headCommit.nodes[0].commit } else { $null }
    if ($headCommitNode -and $headCommitNode.statusCheckRollup -and $headCommitNode.statusCheckRollup.contexts) {
        foreach ($ctx in $headCommitNode.statusCheckRollup.contexts.nodes) {
            if ($ctx.__typename -eq 'CheckRun' -and $ctx.conclusion -in @('FAILURE', 'TIMED_OUT', 'ACTION_REQUIRED')) {
                $failedChecks.Add([string]$ctx.name)
            }
            elseif ($ctx.__typename -eq 'StatusContext' -and $ctx.state -in @('FAILURE', 'ERROR')) {
                $failedChecks.Add([string]$ctx.context)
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
            ($rev.PSObject.Properties['comments'] -and $rev.comments -and [int]$rev.comments.totalCount -gt 0)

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
            if ($rev.state -in @('CHANGES_REQUESTED', 'APPROVED') -or ($rev.state -eq 'COMMENTED' -and $hasBody)) {
                if ($null -eq $latestMaintainerEvent -or $at -gt $latestMaintainerEvent.at) {
                    $latestMaintainerEvent = [pscustomobject]@{
                        login = $login
                        at    = $at
                        kind  = [string]$rev.state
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

    if ($Full) {
        $review.Add([pscustomobject]@{
            number                  = $num
            ports                   = $ports
            headRefOid              = $pr.headRefOid
            baseRefName             = $pr.baseRefName
            previousReviewedHeadSha = if ($local.valid) { $local.data.reviewedHeadSha } else { $null }
            reason                  = 'full'
        })
        $snapshot.Add([pscustomobject]@{
            number    = $num
            candidate = $true
            ports     = $ports
            status    = 'pending'
        })
        continue
    }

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

    if ($approvalActive) {
        $blockers = [System.Collections.Generic.List[string]]::new()
        if ($pr.mergeStateStatus -eq 'DIRTY') {
            $blockers.Add('merge conflict')
        }
        if ($failedChecks.Count -gt 0) {
            $blockers.Add("failed checks: $($failedChecks -join ', ')")
        }

        if ($null -ne $pr.autoMergeRequest) {
            if ($blockers.Count -gt 0) {
                $reason = "auto-complete blocked: $($blockers -join '; ')"
                $entry = [pscustomobject]@{
                    number    = $num
                    candidate = $true
                    ports     = $ports
                    status    = 'needs-maintainer'
                    reason    = $reason
                }
                $triage.Add($entry)
                $snapshot.Add($entry)
            }
            else {
                $entry = [pscustomobject]@{
                    number    = $num
                    candidate = $true
                    ports     = $ports
                    status    = 'auto-complete'
                }
                $waiting.Add($entry)
                $snapshot.Add($entry)
            }
            continue
        }
        else {
            if ($blockers.Count -gt 0) {
                $reason = "approved by @$($latestApproval.login) without auto-complete; $($blockers -join '; ')"
                $entry = [pscustomobject]@{
                    number    = $num
                    candidate = $true
                    ports     = $ports
                    status    = 'needs-maintainer'
                    reason    = $reason
                }
                $triage.Add($entry)
                $snapshot.Add($entry)
            }
            elseif ($latestContributorComment -and $latestContributorComment.at -gt $latestApproval.at) {
                $reason = "contributor replied after @$($latestApproval.login)'s approval"
                $entry = [pscustomobject]@{
                    number    = $num
                    candidate = $true
                    ports     = $ports
                    status    = 'needs-maintainer'
                    reason    = $reason
                }
                $triage.Add($entry)
                $snapshot.Add($entry)
            }
            elseif ($approvalHasFixupOrMasterOnly) {
                $reason = "merged fixup/master after @$($latestApproval.login)'s approval"
                $entry = [pscustomobject]@{
                    number    = $num
                    candidate = $true
                    ports     = $ports
                    status    = 'needs-maintainer'
                    reason    = $reason
                }
                $triage.Add($entry)
                $snapshot.Add($entry)
            }
            else {
                $reason = "approved by @$($latestApproval.login), no auto-complete"
                $entry = [pscustomobject]@{
                    number    = $num
                    candidate = $true
                    ports     = $ports
                    status    = 'approved-no-autocomplete'
                    reason    = $reason
                }
                $triage.Add($entry)
                $snapshot.Add($entry)
            }
            continue
        }
    }

    # Check requires:vcpkg-team-review label (valid SLA exit, awaits team discussion)
    if ($hasTeamReviewLabel) {
        $entry = [pscustomobject]@{
            number    = $num
            candidate = $true
            ports     = $ports
            status    = 'team-review'
            reason    = 'requires:vcpkg-team-review'
        }
        $waiting.Add($entry)
        $snapshot.Add($entry)
        continue
    }

    # Check maintainer-responded (waiting-for-contributor) vs contributor reply / fixup merge
    if ($null -ne $latestMaintainerEvent) {
        $maintainerDate = $latestMaintainerEvent.at.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
        $noNewCommits = $latestCommitAt -le $latestMaintainerEvent.at
        $noNewContributorReply = ($null -eq $latestContributorComment) -or ($latestContributorComment.at -le $latestMaintainerEvent.at)

        if ($noNewCommits -and $noNewContributorReply) {
            $ageHours = ($discoveryUtc - $latestMaintainerEvent.at).TotalHours
            $reason = if ($ageHours -gt 24) {
                "@$($latestMaintainerEvent.login) responded $maintainerDate (>1d, consider draft)"
            }
            else {
                "@$($latestMaintainerEvent.login) responded $maintainerDate"
            }
            $entry = [pscustomobject]@{
                number    = $num
                candidate = $true
                ports     = $ports
                status    = 'waiting-for-contributor'
                reason    = $reason
            }
            $waiting.Add($entry)
            $snapshot.Add($entry)
            continue
        }

        if ($noNewCommits -and (-not $noNewContributorReply)) {
            $entry = [pscustomobject]@{
                number    = $num
                candidate = $true
                ports     = $ports
                status    = 'needs-maintainer'
                reason    = "contributor replied after @$($latestMaintainerEvent.login) (no new commits)"
            }
            $triage.Add($entry)
            $snapshot.Add($entry)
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
                $entry = [pscustomobject]@{
                    number    = $num
                    candidate = $true
                    ports     = $ports
                    status    = 'needs-maintainer'
                    reason    = "merged fixup/master after @$($latestMaintainerEvent.login)"
                }
                $triage.Add($entry)
                $snapshot.Add($entry)
                continue
            }
        }
    }

    # Check if existing AI report can be reused directly (exact head SHA match)
    if ($local.valid -and $local.hasReport -and $local.data.reviewedHeadSha -eq $pr.headRefOid) {
        $reuse.Add([pscustomobject]@{
            number  = $num
            ports   = $ports
            verdict = $local.data.verdict
        })
        $snapshot.Add([pscustomobject]@{
            number    = $num
            candidate = $true
            ports     = $ports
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
    })
    $snapshot.Add([pscustomobject]@{
        number    = $num
        candidate = $true
        ports     = $ports
        status    = 'pending'
    })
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
        reuse         = $reuse.Count
        triage        = $triage.Count
        waiting       = $waiting.Count
        nonCandidates = $nonCandidates.Count
    }
    cleanup       = @($cleanup)
    review        = @($review)
    reuse         = @($reuse)
    triage        = @($triage)
    waiting       = @($waiting)
    nonCandidates = @($nonCandidates)
}

ConvertTo-Json -InputObject $plan -Depth 6
