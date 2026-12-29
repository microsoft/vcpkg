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
    $retryNumbers = 8..15
    foreach ($number in $retryNumbers) {
        $dir = Join-Path $reviews "pr-$number"
        [IO.Directory]::CreateDirectory($dir) | Out-Null
        Set-Content -LiteralPath (Join-Path $dir 'report.md') -Value 'Review report'
        $result = @{
            verdict = 'approve-with-notes'
            reviewedHeadSha = switch ($number) {
                8 { '8' * 40 }
                11 { 'b' * 40 }
                default { 'a' * 40 }
            }
        }
        if ($number -eq 8) { $result.reviewIncompleteReason = 'Android consumer was not run' }
        if ($number -eq 10) { $result.reviewIncompleteReason = $null }
        if ($number -eq 13) { $result.reviewIncompleteReason = 'Windows consumer was not run' }
        $result | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'result.json')
    }
    @(
        '### approve-with-notes'
        ''
        foreach ($number in 10..11) {
            "- (1d) [#$number](https://github.com/microsoft/vcpkg/pull/$number) - [report](pr-$number/report.md) (review incomplete: Linux build timed out (Debug))"
        }
        '### pending'
        '- (1d) [#12](https://github.com/microsoft/vcpkg/pull/12) - [report](pr-12/report.md) (previous verdict: approve-with-notes) (review incomplete: Linux build timed out (Debug))'
        '### skipped'
        '- (1d) [#9](https://github.com/microsoft/vcpkg/pull/9) - [report](pr-9/report.md) (Linux toolchain missing (ARM64))'
        '### waiting-for-contributor'
        '- (1d) [#14](https://github.com/microsoft/vcpkg/pull/14) - [report](pr-14/report.md) (@maintainer responded 2026-12-07 (>1d, consider draft)) (review incomplete: Android consumer was not run)'
        '- (1d) [#15](https://github.com/microsoft/vcpkg/pull/15) - [report](pr-15/report.md) (@maintainer responded 2026-12-07 (>1d, consider draft))'
    ) | Set-Content -LiteralPath $legacyIndex
    $retryPrs = @(
        $prs | Where-Object { $_.number -eq 8 }
        foreach ($number in 9..15) {
            $pr = if ($number -eq 13) {
                New-TestPr -Number $number -Author 'contributor' -ReplyFrom 'contributor'
            }
            elseif ($number -in @(14, 15)) {
                $waitingPr = New-TestPr -Number $number -Author 'contributor' -ReplyFrom 'contributor'
                $waitingPr.comments = @($waitingPr.comments[0])
                $waitingPr
            }
            else {
                @{ number = $number; state = 'OPEN'; updatedAt = '2026-12-09T08:00:00Z' }
            }
            $pr.headRefOid = 'a' * 40
            $pr
        }
    )
    @{ candidates = @($retryNumbers); prs = $retryPrs } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $fixture
    $plan = & (Join-Path $PSScriptRoot 'Get-ReviewRunPlan.ps1') -ReviewsRoot $reviews `
        -InvestigationRoot $root -RepoRoot $root -DiscoveryDate '2026-12-10' `
        -PreFetchedDataPath $fixture -SnapshotOutPath $snapshot | ConvertFrom-Json
    if (($plan.followUp.number -join ',') -ne '8,9,12,13,14' -or ($plan.reuse.number -join ',') -ne '10' -or
        ($plan.review.number -join ',') -ne '11') {
        throw 'Expected exact-head incomplete reviews in followUp regardless of SLA status, completed reviews in reuse, and changed head in review.'
    }
    $rows = Get-Content -LiteralPath $snapshot -Raw | ConvertFrom-Json
    $expectedNotes = @{
        8 = 'Android consumer was not run'
        9 = 'Linux toolchain missing (ARM64)'
        12 = 'Linux build timed out (Debug)'
        13 = 'Windows consumer was not run'
        14 = 'Android consumer was not run'
    }
    foreach ($work in $plan.followUp) {
        if ($work.reviewIncompleteReason -cne $expectedNotes[[int]$work.number]) {
            throw "PR $($work.number) lost its incomplete note during planning."
        }
    }
    foreach ($row in ($rows | Where-Object number -in @(9, 12))) {
        if ($null -ne $row.status -or $row.reviewIncompleteReason -cne $expectedNotes[[int]$row.number]) {
            throw "PR $($row.number) lost its verdict categorization or incomplete note during planning."
        }
    }
    foreach ($row in ($rows | Where-Object number -in @(8, 13))) {
        if ($row.status -ne 'needs-maintainer' -or !$row.reason) {
            throw "PR $($row.number) lost its SLA classification when queued for validation."
        }
    }
    $waiting = $rows | Where-Object number -EQ 14
    if ($waiting.status -ne 'waiting-for-contributor' -or !$waiting.reason) {
        throw 'Recovering an incomplete note from the index must preserve the waiting status and reason.'
    }
    $retainedWaiting = $rows | Where-Object number -EQ 15
    if ($retainedWaiting.status -ne 'waiting-for-contributor' -or !$retainedWaiting.retainedReview) {
        throw 'An exact-head report for a waiting PR must remain marked as a verified review.'
    }
    $retainedTriage = $rows | Where-Object number -EQ 13
    if ($retainedTriage.status -ne 'needs-maintainer' -or !$retainedTriage.retainedReview) {
        throw 'An exact-head report for a triage PR must remain marked as a verified review.'
    }
    $changed = $rows | Where-Object number -eq 11
    if ($changed.status -ne 'pending' -or $changed.reviewIncompleteReason) {
        throw 'A previously incomplete report must not keep its verdict on an unverified new head.'
    }

    $claBot = 'microsoft-github-policy-service[bot]'
    $claPrompt = '@contributor please read the following Contributor License Agreement(CLA).'
    $claSignature = '@microsoft-github-policy-service agree'
    $claTitle = 'Contributor License Agreement is not agreed yet.'
    $claPrs = @(
        foreach ($number in 21..33) {
            $pr = @{
                number = $number
                state = 'OPEN'
                headRefOid = 'c' * 40
                author = @{ login = 'contributor'; __typename = 'User' }
                created_at = '2026-12-06T17:00:00Z'
                updated_at = '2026-12-09T08:00:00Z'
                comments = @()
                check_runs = @()
            }
            if ($number -in @(21, 22, 23, 24, 25, 28, 29, 30, 33)) {
                $pr.comments += @{ author = @{ login = $claBot; type = 'Bot' }; body = $claPrompt; createdAt = '2026-12-08T10:00:00Z' }
            }
            if ($number -in @(22, 23, 24, 26, 29, 32)) {
                $pr.comments += @{ author = @{ login = 'contributor'; type = 'User' }; body = $claSignature; createdAt = '2026-12-08T12:00:00Z' }
            }
            if ($number -eq 25) {
                $pr.comments += @{ author = @{ login = 'contributor'; type = 'User' }; body = "Thanks!`n> $claSignature"; createdAt = '2026-12-08T12:00:00Z' }
            }
            if ($number -eq 27) {
                $pr.comments += @{ author = @{ login = 'bystander'; type = 'User' }; body = $claSignature; createdAt = '2026-12-08T12:00:00Z' }
            }
            if ($number -eq 29) {
                $pr.comments[1].body = '@microsoft-github-policy-service agree company="Example Co"'
            }
            if ($number -eq 30) {
                $pr.comments += @{ author = @{ login = 'maintainer'; type = 'User' }; authorAssociation = 'MEMBER'; body = 'Please fix'; createdAt = '2026-12-08T09:00:00Z' }
                $pr.comments[0].createdAt = '2026-12-08T11:00:00Z'
            }
            if ($number -in @(21, 22, 23, 24, 25, 26, 27, 28, 29, 31, 33)) {
                $pr.check_runs += @{
                    name = 'license/cla'
                    status = 'queued'
                    conclusion = $null
                    output = @{ title = $claTitle }
                }
            }
            if ($number -in @(24, 33)) {
                $pr.check_runs[0].status = 'completed'
                $pr.check_runs[0].conclusion = 'success'
            }
            if ($number -in @(28, 32)) {
                $pr.check_runs = @()
            }
            if ($number -eq 29) {
                $pr.check_runs[0].status = 'completed'
                $pr.check_runs[0].conclusion = 'failure'
            }
            if ($number -eq 23) {
                $pr.headCommit = @{ nodes = @(@{ commit = @{ statusCheckRollup = @{ contexts = @{ nodes = @(
                    @{ __typename = 'CheckRun'; name = 'license/cla'; status = 'QUEUED'; title = $claTitle }
                ) } } } }) }
                $pr.check_runs = @()
            }
            if ($number -eq 31) {
                $pr.check_runs[0].output.title = 'Checking'
            }
            $pr
        }
    )
    @{ candidates = @(21..33); prs = $claPrs } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $fixture
    $claPlan = & (Join-Path $PSScriptRoot 'Get-ReviewRunPlan.ps1') -ReviewsRoot (Join-Path $root 'reviews') `
        -InvestigationRoot $root -RepoRoot $root -DiscoveryDate '2026-12-10' `
        -PreFetchedDataPath $fixture -SnapshotOutPath $snapshot | ConvertFrom-Json
    $claRows = Get-Content -LiteralPath $snapshot -Raw | ConvertFrom-Json
    foreach ($number in @(21, 25, 27, 28, 30)) {
        $row = $claRows | Where-Object number -eq $number
        if ($row.status -ne 'waiting-for-contributor' -or $row.reason -ne 'CLA bot requested a signature; contributor has not signed') {
            throw "PR #${number}: expected an unsigned CLA to wait for the contributor."
        }
    }
    foreach ($number in @(22, 23, 26, 29)) {
        $row = $claRows | Where-Object number -eq $number
        if ($row.status -ne 'needs-maintainer' -or $row.reason -ne 'CLA signed by @contributor; license/cla check has not passed' -or
            $null -eq $row.maintainerAttentionAt -or
            ([datetime]$row.maintainerAttentionAt).ToUniversalTime() -ne ([datetime]'2026-12-08T12:00:00Z').ToUniversalTime()) {
            throw "PR #${number}: expected a signed CLA with a non-passing check to need maintainer action."
        }
    }
    foreach ($number in @(24, 31, 32, 33)) {
        $row = $claRows | Where-Object number -eq $number
        if ($row.status -ne 'pending' -or $row.reason) {
            throw "PR #${number}: a successful CLA check or insufficient CLA evidence must not create a blocker."
        }
    }

    $paginationPrs = @(
        foreach ($number in 41..45) {
            $recent = @(
                @{ author = @{ login = $claBot; __typename = 'Bot' }; body = $claPrompt; createdAt = '2026-12-08T10:00:00Z' }
                foreach ($i in 1..99) {
                    @{ author = @{ login = 'activity[bot]'; __typename = 'Bot' }; body = 'activity'; createdAt = '2026-12-08T11:00:00Z' }
                }
            )
            $check = @{ name = 'license/cla'; status = 'queued'; conclusion = $null; output = @{ title = $claTitle } }
            if ($number -eq 43) { $check.conclusion = 'success'; $check.status = 'completed' }
            if ($number -eq 44) { $recent[0].body = 'unrelated'; $check.output.title = 'Checking' }
            if ($number -eq 45) { $recent[0].body = 'unrelated'; $check = $null }
            @{
                number = $number
                state = 'OPEN'
                headRefOid = 'c' * 40
                author = @{ login = 'contributor'; __typename = 'User' }
                comments = @{ nodes = $recent; pageInfo = @{ hasPreviousPage = $true; startCursor = "cursor-$number" } }
                check_runs = if ($check) { @($check) } else { @() }
            }
        }
    )
    @{ candidates = @(41..45); prs = $paginationPrs } | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $fixture
    $first = & (Join-Path $PSScriptRoot 'Get-ReviewRunPlan.ps1') -ReviewsRoot (Join-Path $root 'reviews') `
        -InvestigationRoot $root -RepoRoot $root -DiscoveryDate '2026-12-10' `
        -PreFetchedDataPath $fixture -SnapshotOutPath $snapshot | ConvertFrom-Json
    if ($first.status -ne 'needs-mcp-enrichment' -or
        (($first.mcpWorklist.prsNeedingClaHistory.number | Sort-Object) -join ',') -ne '41,42,44' -or
        @($first.mcpWorklist.prsNeedingClaHistory | Where-Object page -ne 1).Count -ne 0) {
        throw 'Only PRs with CLA evidence and truncated history should require targeted pagination.'
    }

    $historyFixture = Join-Path $root 'cla-history.json'
    $signature = @{ author = @{ login = 'contributor'; __typename = 'User' }; body = $claSignature; createdAt = '2026-12-07T12:00:00Z' }
    $history = @(
        @{ number = 41; claHistoryPage = 1; claHistory = @(@{ author = @{ login = 'activity[bot]'; __typename = 'Bot' }; body = 'activity' }) }
        @{ number = 42; claHistoryPage = 1; claHistoryComplete = $true; claHistory = @(@{ author = @{ login = 'activity[bot]'; __typename = 'Bot' }; body = 'activity' }) }
        @{ number = 44; claHistoryPage = 1; claHistoryComplete = $true; claHistory = @() }
    )
    @{ prs = $history } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $historyFixture
    $second = & (Join-Path $PSScriptRoot 'Get-ReviewRunPlan.ps1') -ReviewsRoot (Join-Path $root 'reviews') `
        -InvestigationRoot $root -RepoRoot $root -DiscoveryDate '2026-12-10' `
        -BaseDataPath $first.baseDataPath -PreFetchedDataPath $historyFixture -SnapshotOutPath $snapshot | ConvertFrom-Json
    if ($second.status -ne 'needs-mcp-enrichment' -or
        ($second.mcpWorklist.prsNeedingClaHistory.number -join ',') -ne '41' -or
        $second.mcpWorklist.prsNeedingClaHistory[0].page -ne 2) {
        throw 'An exhausted page without a signature must advance to the next targeted history page.'
    }

    @{ prs = @(@{ number = 41; claHistoryPage = 2; claHistoryComplete = $true; claHistory = @($signature) }) } |
        ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $historyFixture
    $last = & (Join-Path $PSScriptRoot 'Get-ReviewRunPlan.ps1') -ReviewsRoot (Join-Path $root 'reviews') `
        -InvestigationRoot $root -RepoRoot $root -DiscoveryDate '2026-12-10' `
        -BaseDataPath $second.baseDataPath -PreFetchedDataPath $historyFixture -SnapshotOutPath $snapshot | ConvertFrom-Json
    $historyRows = Get-Content -LiteralPath $snapshot -Raw | ConvertFrom-Json
    $signed = $historyRows | Where-Object number -eq 41
    if ($signed.status -ne 'needs-maintainer' -or $signed.reason -notmatch 'CLA signed' -or
        ([datetime]$signed.maintainerAttentionAt).ToUniversalTime() -ne ([datetime]'2026-12-07T12:00:00Z').ToUniversalTime()) {
        throw 'An older exact author signature must override the non-passing CLA check.'
    }
    if (($historyRows | Where-Object number -eq 42).status -ne 'waiting-for-contributor' -or
        ($historyRows | Where-Object number -eq 43).status -ne 'pending' -or
        ($historyRows | Where-Object number -eq 44).status -ne 'pending' -or
        ($historyRows | Where-Object number -eq 45).status -ne 'pending') {
        throw 'Exhausted history, successful checks, and absent CLA evidence must retain their distinct classifications.'
    }
}
finally {
    Remove-Item -LiteralPath $fixture, $snapshot -ErrorAction SilentlyContinue
    if ($historyFixture) { Remove-Item -LiteralPath $historyFixture -ErrorAction SilentlyContinue }
    if ($reviews -and (Test-Path -LiteralPath $reviews)) {
        [IO.Directory]::Delete($reviews, $true)
    }
    Remove-Item -LiteralPath (Join-Path $root 'review-plan-base.json') -ErrorAction SilentlyContinue
    [IO.Directory]::Delete($root)
}

'Review planner classification tests passed.'
