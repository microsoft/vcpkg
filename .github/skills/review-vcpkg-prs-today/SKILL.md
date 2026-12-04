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

If discovery leaves any PRs requiring a new review, apply the [review execution check](../shared/review-environment.md#review-execution) before replacing existing review artifacts or launching workers. The coordinator asks once for the batch if confirmation is needed. A metadata-only refresh does not need confirmation.

1. Before changing directories, resolve `investigation-root`, `reviews/`, `.github/skills/shared/review-vcpkg-pr-guide.md`, and the helper scripts in this skill directory ([Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1), [Remove-StaleReviewArtifacts.ps1](Remove-StaleReviewArtifacts.ps1), [Initialize-ReviewWorktrees.ps1](Initialize-ReviewWorktrees.ps1), and [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1)) against the caller's original directory to absolute paths. Keep the resolved reviews directory as `reviews-root`; never rebase it onto a worker's workspace. If any candidate may need Linux or Android validation the host cannot perform, the coordinator runs [the review environment probe](../shared/review-environment.md) once before launching workers.
2. Run [Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1) in `pwsh` with `-ReviewsRoot`, `-InvestigationRoot`, `-RepoRoot`, `-SnapshotOutPath` (under `investigation-root`), and `-Full` when requested. This batches GitHub discovery (`repo:microsoft/vcpkg is:pr is:open draft:false updated:>=<today minus 30 days>`), port extraction (`ports/<portname>/`), local artifact discovery, host hardware info (`host.logicalProcessors` and `host.totalMemoryGb` for sizing worker concurrency), and SLA state classification into a single compact JSON plan and initial index snapshot. When `GITHUB_TOKEN`/`GH_TOKEN` or authenticated `gh` is available, it completes in one fast GraphQL pass.
   - **If `Get-ReviewRunPlan.ps1` returns `"status": "needs-mcp-enrichment"`:** it already ran unauthenticated REST (`auto_merge`, labels, draft/open/closed state) and local unauthenticated `git fetch` (changed ports and commits), wrote `baseDataPath`, and returned an `mcpWorklist` of only the missing fields. Launch parallel lightweight `task` subagents (chunking `prsNeedingReviewsAndComments` into batches of ~10–15 PRs per subagent; do **not** use `general-purpose` for this metadata step) with access to the GitHub MCP server:
     - If `mcpWorklist.needsSearch` is `true`, one subagent first calls `github-mcp-server-list_pull_requests` (`state: "open"`, `sort: "updated"`, `direction: "desc"`, `perPage: 100`) to find candidates updated on or after `cutoffDate`.
     - For each PR in `prsNeedingBasicInfo`, call `github-mcp-server-pull_request_read` (`method: "get"`).
     - For each PR in `prsNeedingReviewsAndComments`, call `github-mcp-server-pull_request_read` with `method: "get_reviews"` and `method: "get_comments"`. Only if a maintainer `APPROVED` review is present, also call `method: "get"` (for `mergeable_state`), `method: "get_check_runs"`, and `method: "get_status"`.
     - For any PR in `prsNeedingGitData`, also call `method: "get_files"` and `method: "get_commits"`.
     - Each `task` subagent returns a single compact JSON object (no markdown fences or prose) of the form `{ "prs": [ { "number": <N>, "reviews": [...], "comments": [...], ... } ] }`, omitting review/comment body text (use `"body": "x"` if non-empty, `""` if empty) and including only failed `check_runs`/`statuses` when fetched. The coordinator writes each returned chunk to `mcp-chunk-<N>.json` under `investigation-root`.
     - Re-run [Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1) with the same arguments plus `-BaseDataPath <baseDataPath> -PreFetchedDataPath <chunk1>,<chunk2>,...` to merge and run the deterministic SLA classifier.
3. Process the plan's `cleanup` list (merged or closed PRs) with [Remove-StaleReviewArtifacts.ps1](Remove-StaleReviewArtifacts.ps1) (`-Mode Full`). If the script reports any `needsApproval` items (dirty worktrees or unverified local fix branches), list all such items to the user in one prompt and skip anything not approved. For PRs in `review` that have an existing report, verify whether the PR's diff against its merge base is equivalent before re-reviewing (see `Refreshing a previous run` below); for those that will be re-reviewed anew, run `Remove-StaleReviewArtifacts.ps1 -Mode ReReview` to clear stale review artifacts while preserving distinct fix worktrees and fix branches.
4. Render the initial `index.md` using [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1), even if `index.md` is missing or this is a first run, with PRs slated for AI review marked `pending`.
5. Prepare isolated workspaces for the PRs slated for AI review using [Initialize-ReviewWorktrees.ps1](Initialize-ReviewWorktrees.ps1) (do not discard any `dirty` worktree without user confirmation). Review candidates in parallel using independent `general-purpose` workers with their default high-capability model; do not override them with a fast or lightweight model. Scale concurrency to the host's CPU cores and memory (for example, keep 4–8+ workers running concurrently on a multi-core review VM rather than reviewing 1–2 PRs at a time), launching new workers as earlier ones finish until all candidates are covered. Require each worker to read the entire guide and follow every instruction, including building ports and compiling/running consumer examples in the review environment. Keep GitHub credentials out of builds and examples. Leave cross-PR competition grouping to the index formatter. Pass each worker:
   - PR number (`{{PR_NUMBER}}`).
   - Absolute worktree (`pr-{{PR_NUMBER}}` under `investigation-root`) and worker-local `investigation-root` (`pr-{{PR_NUMBER}}-artifacts` under `investigation-root`).
   - Absolute `{{REPORT_DIR}}` (`pr-{{PR_NUMBER}}` under `reviews-root`).
   - Absolute guide path.
   - The coordinator's review execution decision and environment probe results, if probed. Workers use this decision rather than trying to detect the VM or asking again.
6. As each review completes, verify `report.md` and `result.json` exist in `{{REPORT_DIR}}` and confirm the reviewed revision still matches the live PR or qualifies for reuse. Clear the PR's `pending` status in the coordinator snapshot (or mark it `failed` with a reason) and re-render `index.md` before waiting for another result, including when a review is skipped or fails. Reconcile the final results and render the index once more when all reviews finish. The coordinator is the sole index writer.

## Rendering the index

Resolve [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1) to an absolute path (`$indexWriter`) before changing directories. Write a temporary live-state JSON snapshot under `investigation-root` as an array with one object per PR, omitting merged and closed PRs:

```json
[
  { "number": 12345, "candidate": true, "ports": ["zlib"], "status": "pending" },
  { "number": 12346, "candidate": true, "ports": ["curl"] },
  { "number": 12347, "candidate": true, "ports": ["fmt"], "status": "waiting-for-contributor", "reason": "@BillyONeal responded 2026-12-01 (>1d, consider draft)" }
]
```

- `number`: positive integer PR number.
- `candidate`: boolean indicating whether the PR is in the live candidate search. Must be `false` for `draft` and `retained` rows and `true` otherwise.
- `ports`: array of changed port names; use `[]` if no port directories changed.
- `status`: optional. Omit it (or set it to `null`) for AI-reviewed candidates so the formatter reads `verdict` from `pr-<number>/result.json`. Otherwise supply one of:
  - Maintainer-triage states: `approved-no-autocomplete`, `needs-maintainer`, `fixing`, `pending`, `failed`.
  - Waiting / non-triage states: `auto-complete`, `waiting-for-contributor`, `team-review`, `skipped`, `draft`, `retained`.
- `reason`: string required for `needs-maintainer`, `skipped`, and `failed`; optional for `approved-no-autocomplete`, `fixing`, `auto-complete`, `waiting-for-contributor`, `team-review`, `draft`, and `retained` (for `retained`, defaults to the verdict in `pr-<number>/result.json` when present). Omit routine verification notes.

`Write-ReviewIndex.ps1` renders sections under three top-level groups in maintainer-workflow order:
1. `## Notices`: `Competing PRs by port`, `No modified port directories`.
2. `## SLA-required (Maintainer Triage)` (ready-to-go first): `approve`, `approve-with-notes`, `approved-no-autocomplete`, `needs-maintainer`, `request-changes`, `unknown`, `fixing`, `pending`, `failed`.
3. `## Not SLA-required (Waiting / Retained)`: `auto-complete`, `waiting-for-contributor`, `team-review`, `skipped`, `draft`, `retained`.

Statuses other than AI verdicts (`approve`, `approve-with-notes`, `request-changes`, `unknown`) do not require a `report.md`; when an existing `report.md` is present, the formatter links to it automatically. Coverage and competing-port groups are limited to candidates.

In `pwsh`, pass the fixed `reviews-root`, the snapshot path, and the discovery date:

```powershell
& $indexWriter -ReviewsRoot $reviewsRoot -ResultsPath $resultsPath -DiscoveryDate $discoveryDate
```

## Refreshing a previous run

GitHub is authoritative for current PR state, conversation, and revisions; each PR's `result.json` is authoritative for what was reviewed and what workspace/container artifacts exist, including containers later preserved by fix workflows. Later runs must be able to rebuild the index without the previous run's snapshot.

Fetch the current state of each PR in the existing index, with a report under `reviews-root`, or with identifiable review-owned worktrees, artifact directories, or refs. This includes artifacts left by a run interrupted before publishing its report or index entry.

- **Merged or closed:** run [Remove-StaleReviewArtifacts.ps1](Remove-StaleReviewArtifacts.ps1) with `-Mode Full`, which reads `result.json` first if present to identify review and fix worktrees, artifact directories, and preserved containers, then removes the report directory, index entry, worktrees (`git worktree remove`), artifact directories, preserved containers, review-owned refs, and verified local `pr-<NUMBER>-*` fix branches.
- **Converted to draft:** retain all artifacts and list it as `draft` (`candidate: false`).
- **Approved by a maintainer (current for PR head):** check GitHub's live reviews, auto-merge request, mergeability, conversation, and check summary (handled by [Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1)). A GitHub approval is considered **stale** if the contributor pushed unseen commits after the approval (commits other than merging `master` or a maintainer's fixup PR); treat stale approvals as needing AI re-review. When the approval is still current and `full` was not given:
  - **Auto-complete enabled:** if unblocked, retain artifacts and list as `auto-complete` (pending CI alone is not a blocker). If blocked by failed checks or merge conflicts, list as `needs-maintainer` with the blocker reason so a maintainer can decide whether to merge through a baseline failure, request changes, or re-run AI review.
  - **No auto-complete enabled:** if there are no blockers, contributor replies, or post-approval merges, retain artifacts and list as `approved-no-autocomplete` (nudging the maintainer in `index.md`). If the contributor replied, merged a fixup/`master` commit, or CI failed, list as `needs-maintainer` with the reason.
  - Reclassify on every refresh; a report's `approve` verdict alone does not establish GitHub approval.
- **Labeled `requires:vcpkg-team-review` (`team-review`):** if the PR carries the `requires:vcpkg-team-review` label (and is not already `auto-complete` or `full`), retain artifacts and list as `team-review` (no `report.md` required). Applying this label satisfies the daily maintainer SLA until team discussion concludes and the label is removed.
- **Maintainer responded (`waiting-for-contributor`):** if a maintainer (excluding bots and the PR author) posted the latest review (`CHANGES_REQUESTED` or comment) or PR comment after the contributor's latest commit and latest comment, and `full` was not given, retain artifacts and list as `waiting-for-contributor` (no `report.md` required). A dismissed review with feedback still counts as a reply at its original submission time, not as an approval or a change request. Include who responded and when; note `>1d, consider draft` when more than 24 hours have elapsed.
- **Contributor replied or merged fixup/`master` (no unseen code changes):** if the contributor responded to a maintainer only with a comment/question, or pushed only commits that merge a maintainer's fixup PR or `master`, and `full` was not given, retain artifacts and list as `needs-maintainer` with the reason rather than automatically requesting a new AI review.
- **Open and a candidate needing review:** Re-review it if it has no complete report, previously failed, has unseen contributor commits, or `full` was given. Otherwise compare its current head with the report's reviewed head SHA by diffing each against its merge base with the target branch. If the reviewed SHA cannot be fetched, treat the changes as different. Reuse the report and its verdict only if the PR's own changes are equivalent for review purposes and changes on the target branch do not materially affect its findings or validation. A target-branch advance alone is not a reason to re-review. Otherwise re-review anew: run `Remove-StaleReviewArtifacts.ps1 -Mode ReReview` to remove its old report, review/fix artifact directories, and preserved containers while preserving any distinct fix worktree and fix branches; detach its review worktree at the new head; and carry forward the retained fix inventory when writing the replacement report while clearing removed inventory fields.
- **Open but no longer a candidate:** retain its artifacts and list it in the snapshot with `candidate: false`, `status: "retained"`, and its prior verdict as the default `reason`.

Never remove `VCPKG_DOWNLOADS`, unrelated worktrees, or containers not recorded for that PR. For cleanup, treat fix commits as reachable if their changes are present in the remote target branch after a squash merge, even if the original commit SHAs are not ancestors of that branch. Compare the local fix changes with the merged changes to verify that the fix was included; a merged PR alone does not establish that local follow-up changes landed. Before removing uncommitted changes or fix commits whose changes are not verified to be reachable from any remote, check whether the user has already approved that removal; otherwise list all such items in one prompt and skip anything not approved.

## Parallel execution safety

1. Give each concurrent worker its own linked worktree of the caller's repository, not a clone or copy. Never share a writable repository path between workers. Invoking this skill explicitly requests these worktrees.
2. Create all worktrees at their PR heads with `git worktree add --detach` before launching workers. If one already exists, detach it at the PR head instead; preserve its branches and commits, and ask before discarding uncommitted changes whose origin is unclear. Copy the caller's `vcpkg.exe` (Windows) or `vcpkg` (non-Windows) into each worktree root.
3. Use the caller's working tree only when exactly one worker is active and the user explicitly allows it.
4. If `VCPKG_DOWNLOADS` is already nonempty, preserve it for all workers and review commands. Use that shared directory only through vcpkg; never clean or delete it. Otherwise, do not set it.

## Required output layout

Write only final deliverables under the fixed `reviews-root`, not under `investigation-root`:

1. `index.md` at `reviews-root`.
2. `report.md` and `result.json` in each worker's `{{REPORT_DIR}}`, following the shared guide's output schema.

Do not stop until the index and every reviewed PR's report and `result.json` exist at these absolute destinations and are complete.
