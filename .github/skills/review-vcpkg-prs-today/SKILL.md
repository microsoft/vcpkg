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

1. Before changing directories, resolve `investigation-root`, `reviews/`, and `.github/skills/shared/review-vcpkg-pr-guide.md` against the caller's original directory to absolute paths. Keep the resolved reviews directory as `reviews-root`; never rebase it onto a worker's workspace. If any candidate may need Linux or Android validation the host cannot perform, the coordinator runs [the review environment probe](../shared/review-environment.md) once before launching workers.
2. Discover candidates using GitHub search (`gh api` or the Search API), not the generic pulls list: `repo:microsoft/vcpkg is:pr is:open draft:false updated:>=<today minus 30 days>`. Prefer authentication via `gh` or `GITHUB_TOKEN` to avoid low unauthenticated limits.
3. Fetch each candidate's changed files; identify ports from `ports/<portname>/`.
4. Refresh any previous review artifacts as described below, even if `index.md` is missing. Mark candidates that need review as `pending` and render the initial index, including on a first run.
5. Prepare isolated workspaces as below. Review every candidate that needs review independently with a `general-purpose` worker using its default high-capability model; do not override it with a fast or lightweight model. Require it to read the entire guide and follow every instruction. Leave cross-PR competition grouping to the index formatter. Pass each worker:
   - PR number (`{{PR_NUMBER}}`).
   - Absolute worktree (`pr-{{PR_NUMBER}}` under `investigation-root`) and worker-local `investigation-root` (`pr-{{PR_NUMBER}}-artifacts` under `investigation-root`).
   - Absolute `{{REPORT_DIR}}` (`pr-{{PR_NUMBER}}` under `reviews-root`).
   - Absolute guide path.
   - The environment probe results, if the coordinator probed.
6. As each review completes, verify `report.md` and `result.json` exist in `{{REPORT_DIR}}` and confirm the reviewed revision still matches the live PR or qualifies for reuse. Clear the PR's `pending` status in the coordinator snapshot (or mark it `failed` with a reason) and re-render `index.md` before waiting for another result, including when a review is skipped or fails. Reconcile the final results and render the index once more when all reviews finish. The coordinator is the sole index writer.

## Rendering the index

Resolve [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1) to an absolute path (`$indexWriter`) before changing directories. Write a temporary live-state JSON snapshot under `investigation-root` as an array with one object per PR, omitting merged and closed PRs:

```json
[
  { "number": 12345, "candidate": true, "ports": ["zlib"], "status": "pending" },
  { "number": 12346, "candidate": true, "ports": ["curl"] }
]
```

- `number`: positive integer PR number.
- `candidate`: boolean indicating whether the PR is in the live candidate search. Must be `false` for `draft` and `retained` rows and `true` otherwise.
- `ports`: array of changed port names; use `[]` if no port directories changed.
- `status`: optional. Omit it (or set it to `null`) for reviewed candidates so the formatter reads `verdict` from `pr-<number>/result.json`. Otherwise supply `auto-complete`, `pending`, `draft`, `skipped`, `failed`, or `retained`.
- `reason`: string required for `skipped` and `failed`; optional for `retained` (defaults to the verdict in `pr-<number>/result.json` when present). Omit routine verification notes.

Coverage and competing-port groups are limited to candidates. Coverage counts `auto-complete` as skipped.

In `pwsh`, pass the fixed `reviews-root`, the snapshot path, and the discovery date:

```powershell
& $indexWriter -ReviewsRoot $reviewsRoot -ResultsPath $resultsPath -DiscoveryDate $discoveryDate
```

## Refreshing a previous run

GitHub is authoritative for current PR state and revisions; each PR's `result.json` is authoritative for what was reviewed and what workspace/container artifacts exist, including containers later preserved by fix workflows. Later runs must be able to rebuild the index without the previous run's snapshot.

Fetch the current state of each PR in the existing index, with a report under `reviews-root`, or with identifiable review-owned worktrees, artifact directories, or refs. This includes artifacts left by a run interrupted before publishing its report or index entry.

- **Merged or closed:** read its `result.json` first if present to identify its review and fix worktrees, artifacts directories, and preserved containers, then remove its report directory, index entry, worktrees (`git worktree remove`), artifacts directories, preserved containers, review-owned refs, and local `pr-<NUMBER>-*` fix branches.
- **Converted to draft:** retain all artifacts and list it as `draft`.
- **Approved with auto-complete enabled:** check GitHub's live review decision, auto-merge request, mergeability, and check summary (for example, `gh pr view --json reviewDecision,autoMergeRequest,mergeStateStatus,statusCheckRollup`). If approved and awaiting automatic merge with no known blocker, retain artifacts and list it as `auto-complete`; skip another review unless `full` was given. If auto-complete is blocked by failed checks, conflicts, or another unmet requirement, surface the reason under the applicable review status and investigate as needed. Pending CI alone is not a blocker. Reclassify on every refresh; a report's `approve` verdict alone does not establish GitHub approval.
- **Open and a candidate:** Re-review it if it has no complete report, previously failed, or `full` was given. Otherwise compare its current head with the report's reviewed head SHA by diffing each against its merge base with the target branch. If the reviewed SHA cannot be fetched, treat the changes as different. Reuse the report and its verdict only if the PR's own changes are equivalent for review purposes and changes on the target branch do not materially affect its findings or validation. A target-branch advance alone is not a reason to re-review. Otherwise re-review anew: remove its old report, review artifacts directory, fix artifacts directory, and preserved containers; detach its review worktree at the new head as below; preserve any distinct fix worktree and fix branches; and carry forward the retained fix inventory when writing the replacement report while clearing removed inventory fields.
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
