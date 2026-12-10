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
    )
    @{ candidates = @($prs.number); prs = $prs } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $fixture
    & (Join-Path $PSScriptRoot 'Get-ReviewRunPlan.ps1') -ReviewsRoot (Join-Path $root 'reviews') `
        -InvestigationRoot $root -RepoRoot $root -DiscoveryDate '2026-12-10' `
        -PreFetchedDataPath $fixture -SnapshotOutPath $snapshot | Out-Null

    $rows = Get-Content -LiteralPath $snapshot -Raw | ConvertFrom-Json
    $expected = @{ 1 = 'needs-maintainer'; 2 = 'waiting-for-contributor'; 3 = 'pending'; 4 = 'needs-maintainer' }
    $failures = foreach ($number in ($expected.Keys | Sort-Object)) {
        $actual = @($rows | Where-Object number -eq $number).status
        if ($actual -ne $expected[$number]) {
            "PR #${number}: expected $($expected[$number]), got $actual"
        }
    }
    if ($failures) { throw ($failures -join "`n") }
}
finally {
    Remove-Item -LiteralPath $fixture, $snapshot -ErrorAction SilentlyContinue
    [IO.Directory]::Delete($root)
}

'Review planner classification tests passed.'
