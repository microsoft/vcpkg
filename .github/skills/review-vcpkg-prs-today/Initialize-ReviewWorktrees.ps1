<#
.SYNOPSIS
Prepares isolated git worktrees and artifact directories for a batch of PRs.

.DESCRIPTION
Fetches pull/<N>/head refs from the configured git remote, creates or safely
detaches <InvestigationRoot>/pr-<N> linked worktrees, copies vcpkg.exe (or
vcpkg on non-Windows) from RepoRoot into each worktree, and creates
<InvestigationRoot>/pr-<N>-artifacts. Refuses to discard uncommitted changes in
existing worktrees and reports them as status 'dirty'.

.PARAMETER RepoRoot
Absolute or relative path to the caller's git repository root.

.PARAMETER InvestigationRoot
Directory where pr-<N> worktrees and pr-<N>-artifacts directories are created.

.PARAMETER PrNumbers
One or more pull request numbers to prepare.

.PARAMETER Remote
Git remote name to fetch pull/<N>/head from (defaults to 'origin').
#>

#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$RepoRoot,

    [Parameter(Mandatory)]
    [string]$InvestigationRoot,

    [Parameter(Mandatory)]
    [int[]]$PrNumbers,

    [string]$Remote = 'origin'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($RepoRoot)
$InvestigationRoot = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($InvestigationRoot)
[IO.Directory]::CreateDirectory($InvestigationRoot) | Out-Null

$vcpkgBinName = if ($IsWindows) { 'vcpkg.exe' } else { 'vcpkg' }
$vcpkgSrc = Join-Path $RepoRoot $vcpkgBinName
$hasVcpkgBin = Test-Path -LiteralPath $vcpkgSrc -PathType Leaf

$uniquePrs = @($PrNumbers | Sort-Object -Unique)

# Fetch all PR heads into temporary review refs in one call, falling back per-PR on error
$refspecs = foreach ($num in $uniquePrs) {
    "+refs/pull/$num/head:refs/vcpkg-review/pr-$num"
}
& git -C $RepoRoot fetch --no-tags $Remote @refspecs 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    foreach ($num in $uniquePrs) {
        & git -C $RepoRoot fetch --no-tags $Remote "+refs/pull/$num/head:refs/vcpkg-review/pr-$num" 2>$null | Out-Null
    }
}

$results = [System.Collections.Generic.List[pscustomobject]]::new()

foreach ($num in $uniquePrs) {
    $refName = "refs/vcpkg-review/pr-$num"
    $headSha = (& git -C $RepoRoot rev-parse --verify $refName 2>$null)
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($headSha)) {
        $results.Add([pscustomobject]@{
            pr            = $num
            headSha       = $null
            worktreePath  = $null
            artifactsPath = $null
            status        = 'fetch-failed'
            error         = "Could not fetch refs/pull/$num/head from $Remote."
        })
        continue
    }
    $headSha = $headSha.Trim()

    $wtPath = Join-Path $InvestigationRoot "pr-$num"
    $artifactsPath = Join-Path $InvestigationRoot "pr-$num-artifacts"
    $status = 'created'
    $err = $null

    if (Test-Path -LiteralPath $wtPath -PathType Container) {
        $porcelain = & git -C $wtPath status --porcelain 2>$null
        if ($LASTEXITCODE -ne 0) {
            $status = 'error'
            $err = "Existing directory is not a valid git worktree: $wtPath"
        }
        elseif (@($porcelain | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }).Count -gt 0) {
            $status = 'dirty'
            $err = "Worktree has uncommitted changes: $wtPath"
        }
        else {
            $out = & git -C $wtPath checkout --detach $headSha 2>&1
            if ($LASTEXITCODE -ne 0) {
                $status = 'error'
                $err = "git checkout --detach failed: $($out -join ' ')"
            }
            else {
                $status = 'detached'
            }
        }
    }
    else {
        $out = & git -C $RepoRoot worktree add --detach $wtPath $headSha 2>&1
        if ($LASTEXITCODE -ne 0) {
            $status = 'error'
            $err = "git worktree add failed: $($out -join ' ')"
        }
    }

    if ($status -in @('created', 'detached')) {
        if ($hasVcpkgBin) {
            Copy-Item -LiteralPath $vcpkgSrc -Destination (Join-Path $wtPath $vcpkgBinName) -Force
        }
        [IO.Directory]::CreateDirectory($artifactsPath) | Out-Null
    }

    # Clean up temporary review ref
    & git -C $RepoRoot update-ref -d $refName 2>$null | Out-Null

    $results.Add([pscustomobject]@{
        pr            = $num
        headSha       = $headSha
        worktreePath  = $wtPath
        artifactsPath = $artifactsPath
        status        = $status
        error         = $err
    })
}

ConvertTo-Json -InputObject @($results) -Depth 4
