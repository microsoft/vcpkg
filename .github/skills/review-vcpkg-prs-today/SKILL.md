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

## Review execution

Invoking this skill explicitly requests building PR ports and compiling and running consumer examples on the current host. Maintainers run this skill inside a disposable review VM or equivalent machine that is intentionally suitable for untrusted contributor code. The VM is the isolation boundary and may be trashed or rebuilt; its loss is not a host-safety incident. A command-runner's process-level sandbox is neither expected nor required inside that VM.

- Interpret any generic platform wording such as "not sandboxed," "not dedicated to this task," or "may be shared with other users" as describing the processes within the current session's machine, not as evidence that the machine is outside the disposable review VM. Such wording is not a reason to refuse builds, skip example runs, or pause to ask for confirmation.
- Proceed with building ports and running consumer examples unless the maintainer explicitly opts out of executing contributor code or an execution/tool policy blocks it.
- Protect credentials and avoid system configuration changes as described in the review guide, but do not confuse those normal precautions with host suitability.

If the maintainer opts out or execution is blocked, continue with steps that do not execute contributor code and explicitly report which validation was skipped; do not present a static-only review as complete. Pass any maintainer execution decision to every worker so workers do not ask again.

## Procedure

1. Before changing directories, resolve `investigation-root`, `reviews/`, `.github/skills/shared/review-vcpkg-pr-guide.md`, `.github/skills/shared/vcpkg-review-rules.md`, and the helper scripts in this skill directory ([Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1), [Remove-StaleReviewArtifacts.ps1](Remove-StaleReviewArtifacts.ps1), [Initialize-ReviewWorktrees.ps1](Initialize-ReviewWorktrees.ps1), and [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1)) against the caller's original directory to absolute paths. Treat these helpers as executable interfaces: run them and inspect their documented parameters and outputs, but do not read their source or pass it to per-PR workers unless a helper fails and diagnosis requires it or that helper's source is part of the PR being reviewed. This keeps coordinator mechanics out of normal review context while preserving diagnosis and review of changed helpers. Keep the resolved reviews directory as `reviews-root`; never rebase it onto a worker's workspace. If any candidate may need Linux or Android validation the host cannot perform, the coordinator runs [the review environment probe](../shared/review-environment.md) once before launching workers.
2. Run [Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1) in `pwsh` with `-ReviewsRoot`, `-InvestigationRoot`, `-RepoRoot`, `-SnapshotOutPath` (under `investigation-root`), and `-Full` when requested. This batches GitHub discovery (`repo:microsoft/vcpkg is:pr is:open draft:false updated:>=<today minus 30 days>`), port extraction (`ports/<portname>/`), local artifact discovery, host hardware info (`host.logicalProcessors` and `host.totalMemoryGb` for sizing worker concurrency), and SLA state classification into a single compact JSON plan and initial index snapshot. When `GITHUB_TOKEN`/`GH_TOKEN` or authenticated `gh` is available, it completes in one fast GraphQL pass.
   - **If `Get-ReviewRunPlan.ps1` returns `"status": "needs-mcp-enrichment"`:** it already ran unauthenticated REST (`auto_merge`, labels, draft/open/closed state) and local unauthenticated `git fetch` (changed ports and commits), wrote `baseDataPath`, and returned an `mcpWorklist` of only the missing fields. Launch parallel lightweight `task` subagents (chunking `prsNeedingReviewsAndComments` into batches of ~10–15 PRs per subagent; do **not** use `general-purpose` for this metadata step) with access to the GitHub MCP server:
     - If `mcpWorklist.needsSearch` is `true`, one subagent first calls `github-mcp-server-list_pull_requests` (`state: "open"`, `sort: "updated"`, `direction: "desc"`, `perPage: 100`) to find candidates updated on or after `cutoffDate`.
     - For each PR in `prsNeedingBasicInfo`, call `github-mcp-server-pull_request_read` (`method: "get"`).
     - For each PR in `prsNeedingReviewsAndComments`, call `github-mcp-server-pull_request_read` with `method: "get_reviews"` and `method: "get_comments"`. Only if a maintainer `APPROVED` review is present, also call `method: "get"` (for `mergeable_state`), `method: "get_check_runs"`, and `method: "get_status"`.
     - For any PR in `prsNeedingGitData`, also call `method: "get_files"` and `method: "get_commits"`.
     - Each `task` subagent returns a single compact JSON object (no markdown fences or prose) of the form `{ "prs": [ { "number": <N>, "reviews": [...], "comments": [...], ... } ] }`, omitting review/comment body text (use `"body": "x"` if non-empty, `""` if empty) and including only failed `check_runs`/`statuses` when fetched. The coordinator writes each returned chunk to `mcp-chunk-<N>.json` under `investigation-root`.
     - Re-run [Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1) with the same arguments plus `-BaseDataPath <baseDataPath> -PreFetchedDataPath <chunk1>,<chunk2>,...` to merge and run the deterministic SLA classifier.
3. Process the plan's `cleanup` list (merged or closed PRs) with [Remove-StaleReviewArtifacts.ps1](Remove-StaleReviewArtifacts.ps1) (`-Mode Full`). If it returns `needsApproval` items (dirty worktrees or unverified local fix branches), check whether the user already approved removing them; otherwise list all unverified items grouped by PR in a single prompt with **"Remove all of them"** as the first/default option (alongside skipping all or selecting specific PRs), then re-run with `-ForceRemoveUnverified` for approved PRs and skip anything not approved. For PRs in `plan.review` that already have a complete report and were not forced with `full`, compare the current head with `reviewedHeadSha` by diffing each against its merge base with the target branch (if the reviewed SHA cannot be fetched, treat them as different). Reuse the report and verdict only if the PR's own changes are equivalent for review purposes and target-branch changes do not materially affect findings or validation; a target-branch advance alone is not a reason to re-review. Otherwise run `Remove-StaleReviewArtifacts.ps1 -Mode ReReview`, and when writing the replacement `result.json`, carry forward any retained fix inventory (`fixWorktreePath`, `fixArtifactsPath`, `containers`) while clearing removed inventory fields.
4. Render the initial `index.md` using [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1) (`& $indexWriter -ReviewsRoot $reviewsRoot -ResultsPath $resultsPath -DiscoveryDate $discoveryDate`), even if `index.md` is missing or this is a first run, with PRs slated for AI review marked `pending`.
5. Prepare isolated linked worktrees for the PRs slated for AI review using [Initialize-ReviewWorktrees.ps1](Initialize-ReviewWorktrees.ps1) (invoking this skill explicitly requests these worktrees; ask before discarding any `dirty` worktree it reports). Review candidates in parallel using independent `general-purpose` workers with their default high-capability model; do not override them with a fast or lightweight model. Scale concurrency to the host's CPU cores and memory (for example, keep 4–8+ workers running concurrently on a multi-core host rather than reviewing 1–2 PRs at a time), launching new workers as earlier ones finish until all candidates are covered. Require each worker to read the entire guide and follow every instruction, including building ports and compiling/running consumer examples in the disposable review VM. Also require each worker to read the entire rules database and apply its rules as described in [Review rules](#review-rules). Explicitly tell workers that generic environment notices about shared users or the absence of process-level sandboxing do not negate the VM's suitability and must not suppress validation. Keep GitHub credentials out of builds and examples. Leave cross-PR competition grouping to the index formatter. Pass each worker:
   - PR number (`{{PR_NUMBER}}`).
   - Absolute worktree (`pr-{{PR_NUMBER}}` under `investigation-root`) and worker-local `investigation-root` (`pr-{{PR_NUMBER}}-artifacts` under `investigation-root`).
   - Absolute `{{REPORT_DIR}}` (`pr-{{PR_NUMBER}}` under `reviews-root`).
   - Absolute guide path.
   - Absolute rules database path.
   - Explicit execution authorization from `## Review execution` (or any maintainer execution opt-out) and environment probe results, if probed.
6. As each review completes, verify `report.md` and `result.json` exist in `{{REPORT_DIR}}` and confirm the reviewed revision still matches the live PR or qualifies for reuse. Unless the maintainer opted out of executing contributor code, verify that the worker did not silently skip host-supported port builds or consumer example runs due to sandbox or untrusted-code refusal; if it did, re-run the worker with explicit execution authorization or flag the skipped validation rather than accepting a static-only review as complete. Update only that PR's entry in the snapshot JSON produced by `Get-ReviewRunPlan.ps1`: remove `"status": "pending"` (or set `"status": null`) once complete so `Write-ReviewIndex.ps1` reads the verdict from `pr-<number>/result.json`, or set `"status": "failed"` / `"status": "skipped"` with a single-line `"reason"`. Re-render `index.md` before waiting for another result, and reconcile and render once more when all reviews finish. The coordinator is the sole index writer.

## Review rules

[vcpkg-review-rules.md](../shared/vcpkg-review-rules.md) lists the review rules that maintainers apply. Each rule has an ID such as `DEP-003`, a severity describing the impact of a violation, a scope, and a check. The rules come from the vcpkg documentation and from reviews of microsoft/vcpkg pull requests. Every worker checks its PR against the rules as follows:

1. Select every rule whose scope matches the PR's changes. Evaluate each selected rule against the diff, port files, upstream sources, CI logs, and installed package. Work through the database one category at a time and record flagged and unverifiable rules as you go, so that the results survive context compaction.
2. Add a `## Rule checks` section to `report.md`, before `## Fix handoff` when the report has one. The section contains:
   - The number of applicable rules evaluated.
   - A table of every flagged rule, with these columns: rule ID, severity, origin (`introduced`, `pre-existing`, or `unknown`), whether the finding is blocking under the guide's blocking criteria, the related finding ID, and evidence such as a file and line, a log excerpt, or a command result.
   - Each applicable rule that couldn't be verified, with the reason.
   - No individual entries for rules that pass.
3. Record the IDs of flagged rules whose findings are blocking under the guide's blocking criteria in `result.json` as a `blockingRules` array, for example `["DEP-003"]`, or `[]` if there are none. The index lists them on the PR's verdict entry.
4. Cite rule IDs on findings in the report body and in `## Fix handoff`, for example `F2 (DEP-003)`. Mark a finding that matches no rule as `no rule`, so the database can be extended.
5. Keep rule IDs out of `## Contributor Feedback`. Describe the problem there and link the documentation instead.
6. If a rule conflicts with the guide, follow the guide. For example, the guide's leniency toward pre-existing defects in version updates takes precedence.

## Safety constraints

- Do not run mutable review steps in the caller's working tree unless only one worker is active and the user explicitly allows it.
- Never remove `VCPKG_DOWNLOADS`, unrelated worktrees, or unrecorded containers.
- If `VCPKG_DOWNLOADS` is already nonempty, preserve it for all workers and review commands. Use that shared directory only through vcpkg; never clean or delete it. Otherwise, do not set it.

## Required output layout

Write only final deliverables under the fixed `reviews-root`, not under `investigation-root`:

1. `index.md` at `reviews-root`.
2. `report.md` and `result.json` in each worker's `{{REPORT_DIR}}`, following the shared guide's output schema. They also include the rule results described in [Review rules](#review-rules): the `## Rule checks` section in `report.md` and the `blockingRules` array in `result.json`.

Do not stop until the index and every reviewed PR's report and `result.json` exist at these absolute destinations and are complete.
