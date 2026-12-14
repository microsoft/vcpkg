#Requires -Version 7.0
param(
    [Parameter(Mandatory)]
    [string]$TestRoot
)

$ErrorActionPreference = 'Stop'
$root = Join-Path $TestRoot "plan-test-$([guid]::NewGuid().ToString('N'))"
[IO.Directory]::CreateDirectory($root) | Out-Null
$fixture = Join-Path $root 'prs.json'
$snapshot = Join-Path $root 'snapshot.json'

function New-TestPr {
    param([int]$Number, [string]$Author, [string]$ReplyFrom, [string]$MergeHeadline)

    $commits = @()
    if ($MergeHeadline) {
        $commits = @(@{
            sha = 'a' * 40
            committedDate = '2026-12-07T21:00:00Z'
            messageHeadline = $MergeHeadline
            parents = @{ totalCount = 2 }
            author = @{ login = $Author }
        })
    }

    @{
        number = $Number
        state = 'OPEN'
        created_at = '2026-12-06T17:00:00Z'
        updated_at = '2026-12-09T08:00:00Z'
        baseRefName = 'master'
        author = @{ login = $Author; __typename = 'User' }
        comments = @(
            @{ author = @{ login = 'maintainer' }; authorAssociation = 'MEMBER'; createdAt = '2026-12-07T19:00:00Z' }
            @{ author = @{ login = $ReplyFrom }; authorAssociation = 'NONE'; createdAt = '2026-12-07T23:00:00Z' }
        )
        commits = $commits
    }
}

try {
    $prs = @(
        New-TestPr -Number 1 -Author 'x-labb' -ReplyFrom 'x-labb'
        New-TestPr -Number 2 -Author 'automation[bot]' -ReplyFrom 'automation[bot]'
        New-TestPr -Number 3 -Author 'contributor' -ReplyFrom 'bystander' -MergeHeadline "Merge branch 'master-fixes'"
        New-TestPr -Number 4 -Author 'contributor' -ReplyFrom 'bystander' -MergeHeadline "Merge remote-tracking branch 'origin/master' into feature"
        @{
            number = 5
            state = 'open'
            draft = $true
            updated_at = '2026-12-09T08:00:00Z'
            comments = @(@{ user = @{ login = 'contributor' }; created_at = '2026-12-07T18:00:00Z' })
            reviews = @(@{ user = @{ login = 'reviewer' }; state = 'COMMENTED'; submitted_at = '2026-12-07T22:00:00Z' })
        }
        @{
            number = 6
            state = 'OPEN'
            headRefOid = 'a' * 40
            createdAt = '2026-12-06T17:00:00Z'
            updatedAt = '2026-12-09T08:00:00Z'
            reviews = @(@{
                author = @{ login = 'maintainer' }
                authorAssociation = 'MEMBER'
                state = 'APPROVED'
                submittedAt = '2026-12-07T20:00:00Z'
                commit = @{ oid = 'a' * 40 }
            })
        }
        @{
            number = 7
            state = 'OPEN'
            created_at = '2026-12-06T17:00:00Z'
            updated_at = '2026-12-09T08:00:00Z'
        }
        @{
            number = 8
            state = 'OPEN'
            created_at = '2026-12-06T17:00:00Z'
            updated_at = '2026-12-09T08:00:00Z'
            headRefOid = '8' * 40
            author = @{ login = 'contributor'; __typename = 'User' }
            autoMergeRequest = @{ enabledAt = '2026-12-07T20:00:00Z' }
            commits = @(@{
                sha = '8' * 40
                committedDate = '2026-12-07T21:00:00Z'
                messageHeadline = 'update package'
                parents = @{ totalCount = 1 }
                author = @{ login = 'contributor' }
            })
            reviews = @(@{
                author = @{ login = 'maintainer' }
                authorAssociation = 'MEMBER'
                state = 'APPROVED'
                submittedAt = '2026-12-07T20:00:00Z'
                commit = @{ oid = '8' * 40 }
            })
            check_runs = @(@{
                name = 'build'
                status = 'completed'
                conclusion = 'failure'
                completed_at = '2026-12-08T15:00:00Z'
            }, @{
                name = 'passing check'
                status = 'completed'
                conclusion = 'success'
                completed_at = '2026-12-08T16:00:00Z'
            })
        }
        @{
            number = 9
            state = 'OPEN'
            created_at = '2026-12-06T17:00:00Z'
            updated_at = '2026-12-09T08:00:00Z'
            headRefOid = '9' * 40
            commits = @(@{
                sha = '9' * 40
                committedDate = '2026-12-07T10:00:00Z'
                messageHeadline = 'update package'
                parents = @{ totalCount = 1 }
                author = @{ login = 'contributor' }
            })
            headCommit = @{ nodes = @(@{
                commit = @{ checkSuites = @{ nodes = @(
                    @{ createdAt = '2026-12-08T18:30:00Z' }
                    @{ createdAt = '2026-12-08T18:00:00Z' }
                ) } }
            }) }
            check_runs = @(@{
                name = 'build'
                status = 'completed'
                conclusion = 'success'
                completed_at = '2026-12-08T19:00:00Z'
                check_suite = @{ id = 123 }
            })
        }
        @{
            number = 10
            state = 'OPEN'
            created_at = '2026-12-06T17:00:00Z'
            updated_at = '2026-12-09T08:00:00Z'
            timelineItems = @{ nodes = @(
                @{
                    __typename = 'ReadyForReviewEvent'
                    createdAt = '2026-12-08T12:00:00Z'
                }
                @{
                    event = 'ready_for_review'
                    created_at = '2026-12-08T11:00:00Z'
                }
            ) }
        }
    )
    @{ candidates = @(1, 2, 3, 4, 6, 7, 8, 9, 10); prs = $prs } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $fixture
    & (Join-Path $PSScriptRoot 'Get-ReviewRunPlan.ps1') -ReviewsRoot (Join-Path $root 'reviews') `
        -InvestigationRoot $root -RepoRoot $root -DiscoveryDate '2026-12-10' `
        -PreFetchedDataPath $fixture -SnapshotOutPath $snapshot | Out-Null

    $rows = Get-Content -LiteralPath $snapshot -Raw | ConvertFrom-Json
    $expected = @{
        1 = @('needs-maintainer', 'maintainerAttentionAt', '2026-12-07T23:00:00Z')
        2 = @('waiting-for-contributor', 'lastActivityAt', '2026-12-09T08:00:00Z')
        3 = @('pending', 'maintainerAttentionAt', '2026-12-07T21:00:00Z')
        4 = @('needs-maintainer', 'maintainerAttentionAt', '2026-12-07T21:00:00Z')
        5 = @('draft', 'lastActivityAt', '2026-12-09T08:00:00Z')
        6 = @('approved-no-autocomplete', 'maintainerAttentionAt', '2026-12-07T20:00:00Z')
        7 = @('pending', 'maintainerAttentionAt', '2026-12-06T17:00:00Z')
        8 = @('needs-maintainer', 'maintainerAttentionAt', '2026-12-08T15:00:00Z')
        9 = @('pending', 'maintainerAttentionAt', '2026-12-08T18:00:00Z')
        10 = @('pending', 'maintainerAttentionAt', '2026-12-08T12:00:00Z')
    }
    $failures = foreach ($number in ($expected.Keys | Sort-Object)) {
        $status, $field, $timestamp = $expected[$number]
        $actual = $rows | Where-Object number -eq $number
        if ($actual.status -ne $status) {
            "PR #${number}: expected status $status, got $($actual.status)"
        }
        if ($null -eq $actual.$field -or ([datetime]$actual.$field).ToUniversalTime() -ne ([datetime]$timestamp).ToUniversalTime()) {
            "PR #${number}: expected $field $timestamp, got $($actual.$field)"
        }
        if ($null -eq $actual.lastActivityAt -or ([datetime]$actual.lastActivityAt).ToUniversalTime() -ne ([datetime]'2026-12-09T08:00:00Z').ToUniversalTime()) {
            "PR #${number}: expected latest PR activity to include non-reply updates"
        }
    }
    if ($failures) { throw ($failures -join "`n") }

    $fullPlan = & (Join-Path $PSScriptRoot 'Get-ReviewRunPlan.ps1') -ReviewsRoot (Join-Path $root 'reviews') `
        -InvestigationRoot $root -RepoRoot $root -DiscoveryDate '2026-12-10' `
        -PreFetchedDataPath $fixture -SnapshotOutPath $snapshot -Full | ConvertFrom-Json
    $fullRows = Get-Content -LiteralPath $snapshot -Raw | ConvertFrom-Json
    foreach ($number in @(6, 8)) {
        $approvedRow = $fullRows | Where-Object number -eq $number
        $approvedReview = $fullPlan.review | Where-Object number -eq $number
        if ($approvedRow.status -ne 'pending' -or $approvedReview.reason -ne 'full') {
            throw "PR #${number}: expected the current approval not to prevent a full review."
        }
        if ($null -eq $approvedRow.maintainerAttentionAt -or
            ([datetime]$approvedRow.maintainerAttentionAt).ToUniversalTime() -ne ([datetime]$expected[$number][2]).ToUniversalTime()) {
            throw "PR #${number}: expected maintainerAttentionAt $($expected[$number][2]) in a full run, got $($approvedRow.maintainerAttentionAt)"
        }
    }

    $reviews = Join-Path $root 'reviews'
    $legacyIndex = Join-Path $reviews 'index.md'
    $retryNumbers = 8..11
    foreach ($number in $retryNumbers) {
        $dir = Join-Path $reviews "pr-$number"
        [IO.Directory]::CreateDirectory($dir) | Out-Null
        Set-Content -LiteralPath (Join-Path $dir 'report.md') -Value 'Review report'
        $result = @{
            verdict = 'approve-with-notes'
            reviewedHeadSha = if ($number -eq 11) { 'b' * 40 } else { 'a' * 40 }
        }
        if ($number -eq 8) { $result.reviewIncompleteReason = 'Android consumer was not run' }
        if ($number -eq 10) { $result.reviewIncompleteReason = $null }
        $result | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'result.json')
    }
    @(
        '### approve-with-notes'
        ''
        foreach ($number in 9..11) {
            "- (1d) [#$number](https://github.com/microsoft/vcpkg/pull/$number) - [report](pr-$number/report.md) (review incomplete: Linux build timed out (Debug))"
        }
    ) | Set-Content -LiteralPath $legacyIndex
    $prs = foreach ($number in $retryNumbers) {
        @{ number = $number; state = 'OPEN'; headRefOid = 'a' * 40; updatedAt = '2026-12-09T08:00:00Z' }
    }
    @{ candidates = @($retryNumbers); prs = @($prs) } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $fixture
    $plan = & (Join-Path $PSScriptRoot 'Get-ReviewRunPlan.ps1') -ReviewsRoot $reviews `
        -InvestigationRoot $root -RepoRoot $root -DiscoveryDate '2026-12-10' `
        -PreFetchedDataPath $fixture -SnapshotOutPath $snapshot | ConvertFrom-Json
    if (($plan.followUp.number -join ',') -ne '8,9' -or ($plan.reuse.number -join ',') -ne '10' -or
        ($plan.review.number -join ',') -ne '11') {
        throw 'Expected only exact-head incomplete reviews in followUp, explicit completion in reuse, and changed head in review.'
    }
    $rows = Get-Content -LiteralPath $snapshot -Raw | ConvertFrom-Json
    $expectedNotes = @{ 8 = 'Android consumer was not run'; 9 = 'Linux build timed out (Debug)' }
    foreach ($row in ($rows | Where-Object number -in @(8, 9))) {
        if ($null -ne $row.status -or $row.reviewIncompleteReason -cne $expectedNotes[[int]$row.number]) {
            throw "PR $($row.number) lost its verdict categorization or incomplete note during planning."
        }
    }
    $changed = $rows | Where-Object number -eq 11
    if ($changed.status -ne 'pending' -or $changed.reviewIncompleteReason) {
        throw 'A previously incomplete report must not keep its verdict on an unverified new head.'
    }
}
finally {
    Remove-Item -LiteralPath $fixture, $snapshot -ErrorAction SilentlyContinue
    if ($reviews -and (Test-Path -LiteralPath $reviews)) {
        [IO.Directory]::Delete($reviews, $true)
    }
    [IO.Directory]::Delete($root)
}

'Review planner classification tests passed.'
