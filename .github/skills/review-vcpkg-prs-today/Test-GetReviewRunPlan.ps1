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
    )
    @{ candidates = @(1, 2, 3, 4, 6, 7); prs = $prs } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $fixture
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
    $approvedRow = Get-Content -LiteralPath $snapshot -Raw | ConvertFrom-Json | Where-Object number -eq 6
    $approvedReview = $fullPlan.review | Where-Object number -eq 6
    if ($approvedRow.status -ne 'pending' -or $approvedReview.reason -ne 'full') {
        throw 'PR #6: expected the current approval not to prevent a full review.'
    }
    if ($null -eq $approvedRow.maintainerAttentionAt -or
        ([datetime]$approvedRow.maintainerAttentionAt).ToUniversalTime() -ne ([datetime]$expected[6][2]).ToUniversalTime()) {
        throw "PR #6: expected maintainerAttentionAt $($expected[6][2]) in a full run, got $($approvedRow.maintainerAttentionAt)"
    }
}
finally {
    Remove-Item -LiteralPath $fixture, $snapshot -ErrorAction SilentlyContinue
    [IO.Directory]::Delete($root)
}

'Review planner classification tests passed.'
