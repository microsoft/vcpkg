<#
.SYNOPSIS
Safely removes review and fix artifacts for merged, closed, or re-reviewed PRs.

.DESCRIPTION
Reads pr-<N>/result.json when present to discover review/fix worktrees,
artifact directories, and preserved evaluation containers, and also cleans up
identifiable review-owned paths and local pr-<N>-* branches left by interrupted
runs. Refuses to touch VCPKG_DOWNLOADS, RepoRoot, dirty worktrees, or local fix
branches with unverified commits unless -ForceRemoveUnverified is supplied.

.PARAMETER RepoRoot
Absolute or relative path to the caller's git repository root.

.PARAMETER ReviewsRoot
Directory containing per-PR review reports (pr-<N>/).

.PARAMETER InvestigationRoot
Directory containing per-PR worktrees and intermediate artifact directories.

.PARAMETER PrNumbers
One or more pull request numbers to clean up.

.PARAMETER Mode
'Full' (default) removes all review and fix artifacts for merged/closed PRs.
'ReReview' removes only old report, review/fix artifact directories, and
recorded containers while preserving any distinct fix worktree and pr-<N>-*
fix branches.

.PARAMETER ForceRemoveUnverified
Permit removal of dirty worktrees or local fix branches whose commits are not
verified to be reachable from a remote or present in the target branch.

.PARAMETER DryRun
Report what would be removed or flagged for approval without modifying disk,
git, or containers.
#>

#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$RepoRoot,

    [Parameter(Mandatory)]
    [string]$ReviewsRoot,

    [Parameter(Mandatory)]
    [string]$InvestigationRoot,

    [Parameter(Mandatory)]
    [int[]]$PrNumbers,

    [ValidateSet('Full', 'ReReview')]
    [string]$Mode = 'Full',

    [switch]$ForceRemoveUnverified,

    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($RepoRoot)
$ReviewsRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($ReviewsRoot)
$InvestigationRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($InvestigationRoot)

$protectedPaths = [System.Collections.Generic.List[string]]::new()
$protectedPaths.Add([IO.Path]::GetFullPath($RepoRoot).TrimEnd('\', '/'))
if (-not [string]::IsNullOrWhiteSpace($env:VCPKG_DOWNLOADS)) {
    $protectedPaths.Add([IO.Path]::GetFullPath($env:VCPKG_DOWNLOADS).TrimEnd('\', '/'))
}

function Test-IsProtectedPath {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $true }
    $full = [IO.Path]::GetFullPath($Path).TrimEnd('\', '/')
    foreach ($p in $protectedPaths) {
        if ($full -ieq $p) { return $true }
        if ($p.StartsWith($full + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
            return $true
        }
    }
    return $false
}

function Test-WorktreeDirty {
    param([string]$WorktreePath)
    $status = & git -C $WorktreePath status --porcelain 2>$null
    if ($LASTEXITCODE -ne 0) { return $true }
    return (@($status | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }).Count -gt 0)
}

function Get-TreeChanges {
    param(
        [string]$Base,
        [string]$Tip
    )

    $changes = & git -C $RepoRoot diff --raw --no-abbrev --no-renames $Base $Tip -- 2>$null
    if ($LASTEXITCODE -ne 0) { return $null }
    return @($changes)
}

function Test-TreeChangesEqual {
    param(
        [object[]]$Left,
        [object[]]$Right
    )

    if ($Left.Count -eq 0 -or $Left.Count -ne $Right.Count) { return $false }
    for ($i = 0; $i -lt $Left.Count; ++$i) {
        if ([string]$Left[$i] -cne [string]$Right[$i]) { return $false }
    }
    return $true
}

function Test-BranchVerifiedReachable {
    param(
        [string]$Branch,
        [string]$TargetBranch
    )
    $sha = (& git -C $RepoRoot rev-parse --verify "refs/heads/$Branch" 2>$null)
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($sha)) { return $true }
    $sha = $sha.Trim()

    # 1. Reachable directly from any remote-tracking branch
    $remotes = & git -C $RepoRoot branch -r --contains $sha 2>$null
    if ($LASTEXITCODE -eq 0 -and (@($remotes | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }).Count -gt 0)) {
        return $true
    }

    # 2. Check exact cherry-pick or squash equivalence against origin/<TargetBranch>.
    # The raw blob transitions preserve whitespace and other meaningful content differences
    # that patch-id based checks discard.
    if ([string]::IsNullOrWhiteSpace($TargetBranch)) { return $false }
    $remoteTarget = "refs/remotes/origin/$TargetBranch"
    & git -C $RepoRoot rev-parse --verify $remoteTarget 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { return $false }

    $mergeBase = (& git -C $RepoRoot merge-base $remoteTarget $sha 2>$null)
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($mergeBase)) { return $false }
    $mergeBase = $mergeBase.Trim()

    $branchCommits = @(& git -C $RepoRoot rev-list --reverse "$mergeBase..$sha" 2>$null)
    if ($LASTEXITCODE -ne 0 -or $branchCommits.Count -eq 0) { return $false }
    $targetCommits = @(& git -C $RepoRoot rev-list --reverse "$mergeBase..$remoteTarget" 2>$null)
    if ($LASTEXITCODE -ne 0 -or $targetCommits.Count -eq 0) { return $false }

    $aggregateChanges = @(Get-TreeChanges -Base $mergeBase -Tip $sha)
    $branchChanges = [System.Collections.Generic.List[object[]]]::new()
    foreach ($branchCommit in $branchCommits) {
        $branchChanges.Add([object[]]@(Get-TreeChanges -Base "${branchCommit}^1" -Tip $branchCommit))
    }

    $matchedBranchChanges = [bool[]]::new($branchChanges.Count)
    foreach ($targetCommit in $targetCommits) {
        $targetChanges = @(Get-TreeChanges -Base "${targetCommit}^1" -Tip $targetCommit)
        if (Test-TreeChangesEqual -Left $aggregateChanges -Right $targetChanges) {
            return $true
        }
        for ($i = 0; $i -lt $branchChanges.Count; ++$i) {
            if (-not $matchedBranchChanges[$i] -and
                (Test-TreeChangesEqual -Left $branchChanges[$i] -Right $targetChanges)) {
                $matchedBranchChanges[$i] = $true
            }
        }
        if (-not ($matchedBranchChanges -contains $false)) {
            return $true
        }
    }

    return $false
}

function Remove-ContainerByName {
    param([string]$ContainerName)
    foreach ($runtime in @('wslc', 'docker', 'podman')) {
        if (Get-Command $runtime -ErrorAction SilentlyContinue) {
            $inspect = & $runtime container inspect $ContainerName 2>$null
            if ($LASTEXITCODE -eq 0) {
                if (-not $DryRun) {
                    $out = & $runtime rm -f $ContainerName 2>&1
                    if ($LASTEXITCODE -ne 0) {
                        return [pscustomobject]@{ removed = $false; warning = "$runtime rm -f $ContainerName failed: $($out -join ' ')" }
                    }
                }
                return [pscustomobject]@{ removed = $true; warning = $null }
            }
        }
    }
    return [pscustomobject]@{ removed = $false; warning = $null }
}

$allResults = [System.Collections.Generic.List[pscustomobject]]::new()

foreach ($num in ($PrNumbers | Sort-Object -Unique)) {
    $removed = [System.Collections.Generic.List[string]]::new()
    $needsApproval = [System.Collections.Generic.List[string]]::new()
    $warnings = [System.Collections.Generic.List[string]]::new()

    $reportDir = Join-Path $ReviewsRoot "pr-$num"
    $resultJsonPath = Join-Path $reportDir 'result.json'
    $resultData = $null
    if (Test-Path -LiteralPath $resultJsonPath -PathType Leaf) {
        try {
            $resultData = Get-Content -LiteralPath $resultJsonPath -Raw | ConvertFrom-Json -NoEnumerate
        }
        catch {
            $warnings.Add("Could not parse ${resultJsonPath}: $($_.Exception.Message)")
        }
    }

    $targetBranch = if ($resultData -and $resultData.PSObject.Properties['targetBranch'] -and $resultData.targetBranch) {
        [string]$resultData.targetBranch
    }
    else {
        'master'
    }

    # Collect artifact directories
    $artifactDirs = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    [void]$artifactDirs.Add((Join-Path $InvestigationRoot "pr-$num-artifacts"))
    [void]$artifactDirs.Add((Join-Path $InvestigationRoot "pr-$num-fix-artifacts"))
    if ($resultData) {
        foreach ($prop in @('artifactsPath', 'fixArtifactsPath')) {
            if ($resultData.PSObject.Properties[$prop] -and -not [string]::IsNullOrWhiteSpace([string]$resultData.$prop)) {
                [void]$artifactDirs.Add([string]$resultData.$prop)
            }
        }
    }

    # Collect worktrees (Full mode only)
    $worktreePaths = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    if ($Mode -eq 'Full') {
        [void]$worktreePaths.Add((Join-Path $InvestigationRoot "pr-$num"))
        if ($resultData) {
            foreach ($prop in @('worktreePath', 'fixWorktreePath')) {
                if ($resultData.PSObject.Properties[$prop] -and -not [string]::IsNullOrWhiteSpace([string]$resultData.$prop)) {
                    [void]$worktreePaths.Add([string]$resultData.$prop)
                }
            }
        }
    }

    # 1. Remove recorded containers
    if ($resultData -and $resultData.PSObject.Properties['containers'] -and $resultData.containers) {
        foreach ($c in $resultData.containers) {
            $cname = if ($c -is [string]) { $c } elseif ($c.PSObject.Properties['name']) { [string]$c.name } else { $null }
            if ([string]::IsNullOrWhiteSpace($cname)) { continue }
            $res = Remove-ContainerByName -ContainerName $cname
            if ($res.removed) { $removed.Add("container:$cname") }
            if ($res.warning) { $warnings.Add($res.warning) }
        }
    }

    # 2. Remove worktrees (Full mode only)
    foreach ($wt in $worktreePaths) {
        if (-not (Test-Path -LiteralPath $wt -PathType Container)) { continue }
        if (Test-IsProtectedPath $wt) {
            $warnings.Add("Skipped protected path: $wt")
            continue
        }
        $isDirty = Test-WorktreeDirty -WorktreePath $wt
        if ($isDirty -and -not $ForceRemoveUnverified) {
            $needsApproval.Add("dirty worktree: $wt")
            continue
        }
        if (-not $DryRun) {
            $out = & git -C $RepoRoot worktree remove --force $wt 2>&1
            if ($LASTEXITCODE -ne 0) {
                # Fall back if directory is not a registered git worktree
                if (-not (Test-Path -LiteralPath (Join-Path $wt '.git'))) {
                    Remove-Item -LiteralPath $wt -Recurse -Force
                }
                else {
                    $warnings.Add("git worktree remove failed for ${wt}: $($out -join ' ')")
                    continue
                }
            }
        }
        $removed.Add("worktree:$wt")
    }

    # 3. Remove artifact directories
    foreach ($dir in $artifactDirs) {
        if (-not (Test-Path -LiteralPath $dir -PathType Container)) { continue }
        if (Test-IsProtectedPath $dir) {
            $warnings.Add("Skipped protected path: $dir")
            continue
        }
        if (-not $DryRun) {
            Remove-Item -LiteralPath $dir -Recurse -Force
        }
        $removed.Add("artifacts:$dir")
    }

    # 4. Remove report directory
    if (Test-Path -LiteralPath $reportDir -PathType Container) {
        if (Test-IsProtectedPath $reportDir) {
            $warnings.Add("Skipped protected path: $reportDir")
        }
        else {
            if (-not $DryRun) {
                Remove-Item -LiteralPath $reportDir -Recurse -Force
            }
            $removed.Add("report:$reportDir")
        }
    }

    # 5. Remove local pr-<N>-* branches (Full mode only)
    if ($Mode -eq 'Full') {
        $branches = @(& git -C $RepoRoot branch --list "pr-$num-*" --format='%(refname:short)' 2>$null)
        if ($LASTEXITCODE -eq 0) {
            foreach ($branch in $branches) {
                if ([string]::IsNullOrWhiteSpace($branch)) { continue }
                $verified = Test-BranchVerifiedReachable -Branch $branch -TargetBranch $targetBranch
                if (-not $verified -and -not $ForceRemoveUnverified) {
                    $needsApproval.Add("unverified branch: $branch")
                    continue
                }
                if (-not $DryRun) {
                    $out = & git -C $RepoRoot branch -D $branch 2>&1
                    if ($LASTEXITCODE -ne 0) {
                        $warnings.Add("git branch -D $branch failed: $($out -join ' ')")
                        continue
                    }
                }
                $removed.Add("branch:$branch")
            }
        }
    }

    $allResults.Add([pscustomobject]@{
        pr            = $num
        removed       = @($removed)
        needsApproval = @($needsApproval)
        warnings      = @($warnings)
    })
}

if (-not $DryRun -and $Mode -eq 'Full') {
    & git -C $RepoRoot worktree prune 2>$null | Out-Null
}

ConvertTo-Json -InputObject ([pscustomobject]@{
    mode    = $Mode
    dryRun  = [bool]$DryRun
    results = @($allResults)
}) -Depth 5
