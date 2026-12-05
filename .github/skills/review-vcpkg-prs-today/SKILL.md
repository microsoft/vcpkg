---
name: review-vcpkg-prs-today
description: Review open non-draft microsoft/vcpkg pull requests updated in the last 30 days, refreshing any previous run's results. Use when asked for batch triage, per-PR review reports, an index grouped by verdict, or grouping competing PRs that modify the same port.
disable-model-invocation: true
---

## Inputs

| Input | Required | Meaning |
|---|---|---|
| `investigation-root` | No | Directory for PR worktrees and intermediate artifacts: sources, builds, installs, logs, and examples. Defaults to `.worktrees` at the root of the caller's working tree, which is the path printed by `git rev-parse --show-toplevel` in the caller's original directory. Never use the Copilot session directory or an arbitrary long temp path. |
| `full` | No | Re-review every candidate even if its reviewed head is unchanged. |

### Example invocations

- `/review-vcpkg-prs-today investigation-root D:/vcpkg-prs`
- `/review-vcpkg-prs-today full`

## Procedure

1. Before changing directories, resolve `investigation-root`, `reviews/`, `.github/skills/shared/review-vcpkg-pr-guide.md`, and the helper scripts in this skill directory ([Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1), [Remove-StaleReviewArtifacts.ps1](Remove-StaleReviewArtifacts.ps1), [Initialize-ReviewWorktrees.ps1](Initialize-ReviewWorktrees.ps1), and [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1)) against the caller's original directory to absolute paths. Keep the resolved reviews directory as `reviews-root`; never rebase it onto a worker's workspace. If any candidate may need Linux or Android validation the host cannot perform, the coordinator runs [the review environment probe](../shared/review-environment.md) once before launching workers.
2. Run [Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1) in `pwsh` with `-ReviewsRoot`, `-InvestigationRoot`, `-RepoRoot`, `-SnapshotOutPath` (under `investigation-root`), and `-Full` when requested. This batches GitHub discovery (`repo:microsoft/vcpkg is:pr is:open draft:false updated:>=<today minus 30 days>`), port extraction (`ports/<portname>/`), local artifact discovery, host hardware info (`host.logicalProcessors` and `host.totalMemoryGb` for sizing worker concurrency), and SLA state classification into a single compact JSON plan and initial index snapshot. When `GITHUB_TOKEN`/`GH_TOKEN` or authenticated `gh` is available, it completes in one fast GraphQL pass.
   - **If `Get-ReviewRunPlan.ps1` returns `"status": "needs-mcp-enrichment"`:** it already ran unauthenticated REST (`auto_merge`, labels, draft/open/closed state) and local unauthenticated `git fetch` (changed ports and commits), wrote `baseDataPath`, and returned an `mcpWorklist` of only the missing fields. Launch parallel lightweight `task` subagents (chunking `prsNeedingReviewsAndComments` into batches of ~10–15 PRs per subagent; do **not** use `general-purpose` for this metadata step) with access to the GitHub MCP server:
     - If `mcpWorklist.needsSearch` is `true`, one subagent first calls `github-mcp-server-list_pull_requests` (`state: "open"`, `sort: "updated"`, `direction: "desc"`, `perPage: 100`) to find candidates updated on or after `cutoffDate`.
     - For each PR in `prsNeedingBasicInfo`, call `github-mcp-server-pull_request_read` (`method: "get"`).
     - For each PR in `prsNeedingReviewsAndComments`, call `github-mcp-server-pull_request_read` with `method: "get_reviews"` and `method: "get_comments"`. Only if a maintainer `APPROVED` review is present, also call `method: "get"` (for `mergeable_state`), `method: "get_check_runs"`, and `method: "get_status"`.
     - For any PR in `prsNeedingGitData`, also call `method: "get_files"` and `method: "get_commits"`.
     - Each `task` subagent returns a single compact JSON object (no markdown fences or prose) of the form `{ "prs": [ { "number": <N>, "reviews": [...], "comments": [...], ... } ] }`, omitting review/comment body text (use `"body": "x"` if non-empty, `""` if empty) and including only failed `check_runs`/`statuses` when fetched. The coordinator writes each returned chunk to `mcp-chunk-<N>.json` under `investigation-root`.
     - Re-run [Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1) with the same arguments plus `-BaseDataPath <baseDataPath> -PreFetchedDataPath <chunk1>,<chunk2>,...` to merge and run the deterministic SLA classifier.
3. Process the plan's `cleanup` list (merged or closed PRs) with [Remove-StaleReviewArtifacts.ps1](Remove-StaleReviewArtifacts.ps1) (`-Mode Full`). If the script reports any `needsApproval` items (dirty worktrees or unverified local fix branches), ask once for the whole batch (see `Refreshing a previous run` below) and skip anything not approved. For PRs in `review` that have an existing report, verify whether the PR's diff against its merge base is equivalent before re-reviewing (see `Refreshing a previous run` below); for those that will be re-reviewed anew, run `Remove-StaleReviewArtifacts.ps1 -Mode ReReview` to clear stale review artifacts while preserving distinct fix worktrees and fix branches.
4. Render the initial `index.md` using [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1), even if `index.md` is missing or this is a first run, with PRs slated for AI review marked `pending`.
5. Prepare isolated workspaces for the PRs slated for AI review using [Initialize-ReviewWorktrees.ps1](Initialize-ReviewWorktrees.ps1) (do not discard any `dirty` worktree without user confirmation). Review candidates in parallel using independent `general-purpose` workers with their default high-capability model; do not override them with a fast or lightweight model. Scale concurrency to the host's CPU cores and memory (for example, keep 4–8+ workers running concurrently on a multi-core host rather than reviewing 1–2 PRs at a time), launching new workers as earlier ones finish until all candidates are covered. Require each worker to read the entire guide and follow every instruction, including building ports and compiling/running consumer examples in the review environment. Keep GitHub credentials out of builds and examples. Leave cross-PR competition grouping to the index formatter. Pass each worker:
   - PR number (`{{PR_NUMBER}}`).
   - Absolute worktree (`pr-{{PR_NUMBER}}` under `investigation-root`) and worker-local `investigation-root` (`pr-{{PR_NUMBER}}-artifacts` under `investigation-root`).
   - Absolute `{{REPORT_DIR}}` (`pr-{{PR_NUMBER}}` under `reviews-root`).
   - Absolute guide path.
   - Any maintainer execution opt-out and environment probe results, if probed.
6. As each review completes, verify `report.md` and `result.json` exist in `{{REPORT_DIR}}` and confirm the reviewed revision still matches the live PR or qualifies for reuse. Clear the PR's `pending` status in the coordinator snapshot (or mark it `failed` with a reason) and re-render `index.md` before waiting for another result, including when a review is skipped or fails. Reconcile the final results and render the index once more when all reviews finish. The coordinator is the sole index writer.

## Rendering the index

[Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1) writes the initial snapshot JSON to `-SnapshotOutPath` under `investigation-root`. As reviews finish, update only the reviewed PR's entry in that snapshot:
- Remove `"status": "pending"` (or set `"status": null`) once `report.md` and `result.json` are complete so [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1) reads the verdict from `pr-<number>/result.json`.
- Set `"status": "failed"` or `"status": "skipped"` with a single-line `"reason"` when a review fails or is skipped.

In `pwsh`, pass the fixed `reviews-root`, the snapshot path, and the discovery date:

```powershell
& $indexWriter -ReviewsRoot $reviewsRoot -ResultsPath $resultsPath -DiscoveryDate $discoveryDate
```

## Refreshing a previous run

[Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1) handles live GitHub discovery and SLA classification, and [Remove-StaleReviewArtifacts.ps1](Remove-StaleReviewArtifacts.ps1) handles cleanup for merged, closed, and re-reviewed PRs. The coordinator handles two remaining checks:

- **Reusing vs. re-reviewing an existing report:** For PRs in `plan.review` that already have a complete report and were not forced with `full`, compare the current head with `reviewedHeadSha` by diffing each against its merge base with the target branch (if the reviewed SHA cannot be fetched, treat them as different). Reuse the report and verdict only if the PR's own changes are equivalent for review purposes and target-branch changes do not materially affect findings or validation; a target-branch advance alone is not a reason to re-review. Otherwise run `Remove-StaleReviewArtifacts.ps1 -Mode ReReview`, and when writing the replacement `result.json`, carry forward any retained fix inventory (`fixWorktreePath`, `fixArtifactsPath`, `containers`) while clearing removed inventory fields and resetting `"fixing": false`.
- **Approval for unverified local state:** Never remove `VCPKG_DOWNLOADS`, unrelated worktrees, or unrecorded containers. If `Remove-StaleReviewArtifacts.ps1` returns `needsApproval` items (dirty worktrees or unverified local fix branches), check whether the user already approved removing them; otherwise list all of them in a single prompt with **"Remove all of them"** as the first/default option (alongside skipping all or selecting specific items), then re-run with `-ForceRemoveUnverified` for approved PRs and skip anything not approved.

## Parallel execution safety

1. Prepare each worker's isolated linked worktree with [Initialize-ReviewWorktrees.ps1](Initialize-ReviewWorktrees.ps1) before launching workers (invoking this skill explicitly requests these worktrees). Never share a writable repository path between workers, and ask before discarding any `dirty` worktree the script reports.
2. Use the caller's working tree only when exactly one worker is active and the user explicitly allows it.
3. If `VCPKG_DOWNLOADS` is already nonempty, preserve it for all workers and review commands. Use that shared directory only through vcpkg; never clean or delete it. Otherwise, do not set it.

## Required output layout

Write only final deliverables under the fixed `reviews-root`, not under `investigation-root`:

1. `index.md` at `reviews-root`.
2. `report.md` and `result.json` in each worker's `{{REPORT_DIR}}`, following the shared guide's output schema.

Do not stop until the index and every reviewed PR's report and `result.json` exist at these absolute destinations and are complete.
