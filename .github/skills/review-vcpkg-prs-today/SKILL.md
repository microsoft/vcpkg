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
| `concurrency` | No | Maximum number of concurrent PR reviews, including validation-only follow-ups. Supply a positive integer. The coordinator still sizes the worker pool to the host and never exceeds this cap. If omitted, use host-based sizing alone. |
| `time-budget` | No | Time allowed for launching new PR reviews once the queue is ready. Supply a positive integer followed by `s`, `m`, or `h` (for example, `30m`). Workers already started may finish after the cutoff. If omitted, there is no launch deadline. |

If either scheduling option is supplied without a valid value, report the option and its expected format and stop before discovery.

### Example invocations

- `/review-vcpkg-prs-today investigation-root D:/vcpkg-prs`
- `/review-vcpkg-prs-today full`
- `/review-vcpkg-prs-today concurrency 4 time-budget 30m`

## Review execution

Invoking this skill requests building PR ports and compiling and running consumer examples. Use a disposable review VM or equivalent environment suitable for contributor code. Protect credentials and avoid system configuration changes as described in the review guide.

### Host check

Before launching workers, the coordinator checks once whether the current Windows host is a virtual machine. `Get-CimInstance Win32_ComputerSystem` reports a `Model` or `Manufacturer` such as `Virtual Machine`, `VMware*`, `VirtualBox`, `KVM`, `QEMU`, or `Xen`. `HypervisorPresent` alone is not sufficient because physical hosts with Hyper-V or VBS also report it.

Resolve execution before dispatching reviews or deciding to leave feasible missing validation unrun:

- If execution is permitted and the host is confirmed as the review VM, proceed without asking. A maintainer's confirmation for the current run can establish that this is the intended review environment.
- If execution is otherwise permitted but host suitability is uncertain, use `ask_user` once before launching workers. State what the probe found and why suitability is still uncertain, and ask whether to proceed with PR port builds and consumer example runs on this host. This includes a positive VM result if the coordinator still cannot establish that the VM is suitable. Do not silently choose a static-only review in that case. Proceed only on an affirmative answer; a negative or declined answer is an opt-out.
- If execution is explicitly blocked by policy or tools, or the maintainer opts out, continue without executing contributor code. Record the reason and the validation skipped; do not present a static-only review as complete. Maintainer confirmation cannot override a policy or tool restriction.

Pass the host-check result and execution decision to every worker so workers neither repeat the check nor ask.

## Procedure

1. Before changing directories, resolve `investigation-root`, `reviews/`, `.github/skills/shared/review-vcpkg-pr-guide.md`, and the helper scripts in this skill directory ([Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1), [Remove-StaleReviewArtifacts.ps1](Remove-StaleReviewArtifacts.ps1), [Initialize-ReviewWorktrees.ps1](Initialize-ReviewWorktrees.ps1), and [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1)) against the caller's original directory to absolute paths. Treat these helpers as executable interfaces: run them and inspect their documented parameters and outputs, but do not read their source or pass it to per-PR workers unless a helper fails and diagnosis requires it or that helper's source is part of the PR being reviewed. This keeps coordinator mechanics out of normal review context while preserving diagnosis and review of changed helpers. Keep the resolved reviews directory as `reviews-root`; never rebase it onto a worker's workspace.
2. Run [Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1) in `pwsh` with `-ReviewsRoot`, `-InvestigationRoot`, `-RepoRoot`, `-SnapshotOutPath` (under `investigation-root`), and `-Full` when requested. This batches GitHub discovery (`repo:microsoft/vcpkg is:pr is:open draft:false updated:>=<today minus 30 days>`), port extraction (`ports/<portname>/`), local artifact discovery, host hardware info (`host.logicalProcessors` and `host.totalMemoryGb` for sizing worker concurrency), ready-for-review timeline timestamps, and SLA state classification into a single compact JSON plan and initial index snapshot. When `GITHUB_TOKEN`/`GH_TOKEN` or authenticated `gh` is available, it completes in one fast GraphQL pass.
   - **If `Get-ReviewRunPlan.ps1` returns `"status": "needs-mcp-enrichment"`:** it already ran unauthenticated REST (`auto_merge`, labels, draft/open/closed state) and local unauthenticated `git fetch` (changed ports and commits), wrote `baseDataPath`, and returned an `mcpWorklist` of only the missing fields. Launch parallel lightweight `task` subagents (chunking `prsNeedingReviewsAndComments` into batches of ~10–15 PRs per subagent; do **not** use `general-purpose` for this metadata step) with access to the GitHub MCP server:
     - If `mcpWorklist.needsSearch` is `true`, one subagent first calls `github-mcp-server-list_pull_requests` (`state: "open"`, `sort: "updated"`, `direction: "desc"`, `perPage: 100`) to find candidates updated on or after `cutoffDate`.
     - For each PR in `prsNeedingBasicInfo`, call `github-mcp-server-pull_request_read` (`method: "get"`), retaining `created_at` and `updated_at`.
     - For each PR in `prsNeedingReviewsAndComments`, each candidate found by the MCP search, and any open draft found in `prsNeedingBasicInfo`, call `github-mcp-server-pull_request_read` with `method: "get_reviews"` and `method: "get_comments"`. Retain submission and comment timestamps even for replies that do not affect SLA classification. For non-draft candidates only, if a maintainer `APPROVED` review is present, also call `method: "get"` (for `mergeable_state`), `method: "get_check_runs"`, and `method: "get_status"`.
     - For any PR in `prsNeedingGitData`, also call `method: "get_files"` and `method: "get_commits"`.
     - Each `task` subagent returns a single compact JSON object (no markdown fences or prose) of the form `{ "prs": [ { "number": <N>, "reviews": [...], "comments": [...], ... } ] }`, omitting review/comment body text (use `"body": "x"` if non-empty, `""` if empty) and including only failed `check_runs`/`statuses` when fetched. Keep `completed_at` on failed check runs and `created_at` on failed commit statuses. The fallback uses the commit timestamp when no check-suite creation time is available. The coordinator writes each returned chunk to `mcp-chunk-<N>.json` under `investigation-root`.
     - Re-run [Get-ReviewRunPlan.ps1](Get-ReviewRunPlan.ps1) with the same arguments plus `-BaseDataPath <baseDataPath> -PreFetchedDataPath <chunk1>,<chunk2>,...` to merge and run the deterministic SLA classifier.
   - Before cleanup, determine whether `plan.review`, `plan.followUp`, or reviews being considered for reuse may need Linux or Android validation the host cannot perform. If so, run [the required-container review gate](../shared/review-environment.md#required-container-review-gate) once for the batch. If the gate fails, report the blocker immediately and stop the batch before cleanup, index refresh, worktree setup, or review worker dispatch. Do not run a Windows-only subset or categorize any PR as skipped or failed.
3. Process the plan's `cleanup` list (merged or closed PRs) with [Remove-StaleReviewArtifacts.ps1](Remove-StaleReviewArtifacts.ps1) (`-Mode Full`). If it returns `needsApproval` items (dirty worktrees or unverified local fix branches), check whether the user already approved removing them; otherwise list all unverified items grouped by PR in a single prompt with **"Remove all of them"** as the first/default option (alongside skipping all or selecting specific PRs), then re-run with `-ForceRemoveUnverified` for approved PRs and skip anything not approved. For PRs in `plan.review` that already have `report.md` and a valid `result.json` and were not forced with `full`, compare the current head with `reviewedHeadSha` by diffing each against its merge base with the target branch (if the reviewed SHA cannot be fetched, treat them as different). Reuse the report and verdict only if the PR's own changes are equivalent for review purposes and target-branch changes do not materially affect findings or validation; a target-branch advance alone is not a reason to re-review. Otherwise queue the PR for re-review and defer `ReReview` cleanup until its worker starts in step 5. Before finalizing reuse, inspect the validation evidence in `report.md` for **every** candidate in `plan.reuse` and every equivalent-head report retained above. A matching SHA and verdict establish which changes were reviewed, not which checks ran. Reuse completed checks, but queue missing required builds or consumer checks that the current environment can perform. If there are such checks, resolve execution under [Host check](#host-check) even when no new PR reviews remain. If authorized, queue follow-up validation at the live PR head and update the existing report and result with the outcome when it returns. Do not remove the existing report or its artifacts just to resume validation. If authorization or the required platform is unavailable, retain the report and note the specific blocker in `reviewIncompleteReason` as described below. Do not treat all `unknown` verdicts as missing validation; use the evidence in each report.
   - Consider every `plan.followUp` entry for the validation-only queue, **even if `plan.review` is empty**. These entries have a usable review for the exact live head and known missing validation; do not treat them as completed reuse. Consult the report to determine which checks remain, queue retries of the checks the authorized environment now supports, and record a specific blocker for checks that still cannot run. Carry forward `reviewIncompleteReason` from a changed-head entry only if the existing review is verified equivalent in step 3; in that case, also queue it for follow-up. Persist any legacy incomplete note recovered by the planner from the previous index to the matching `result.json` when retaining that review, before replacing the index.
4. Render the initial `index.md` using [Write-ReviewIndex.ps1](Write-ReviewIndex.ps1) (`& $indexWriter -ReviewsRoot $reviewsRoot -ResultsPath $resultsPath -DiscoveryDate $discoveryDate`), even if `index.md` is missing or this is a first run. Leave PRs slated for a new review `pending` without a `reviewIncompleteReason`.
   - For a retained report verified in step 3, keep the planner's SLA `status` and `reason`. If the planner supplied no SLA category (including an equivalent-head review initially marked `pending` for re-review), use no status or reason so the formatter reads the verdict from `result.json`.
   - If an authorized validation retry is queued, save those baseline fields in coordinator state before temporarily setting the snapshot `status` to `pending` and removing `reason`. Set a single-line `reviewIncompleteReason` naming the outstanding checks. This displays the previous verdict and report link while preserving the `fixing` marker. Keep the existing report and result intact until the retry returns (apart from persisting a legacy incomplete note as described above).
   - If no retry can run, leave the status and reason as determined above. Before rendering, record the same single-line blocker in `reviewIncompleteReason` in both the snapshot row and `result.json`, preserving all other result fields.
5. Take the launch queue from the PR links under `### pending` in the initial `index.md`, in the order listed. This includes both new reviews and authorized validation retries. The index already orders this section oldest first by the timestamp behind the displayed age, with unknown ages last. Use the row order, not the rounded ages, GitHub's raw `updatedAt`, or the plan's order. Keep this queue order as the index is refreshed.

   If the queue is empty, skip worktree setup and dispatch. Otherwise prepare isolated linked worktrees for the queued PRs using [Initialize-ReviewWorktrees.ps1](Initialize-ReviewWorktrees.ps1) (invoking this skill explicitly requests these worktrees; ask before discarding any `dirty` worktree it reports).

   Use independent `general-purpose` workers with their default high-capability model; do not override them with a fast or lightweight model. Size the pool to the host's CPU cores and memory (for example, 4–8+ workers on a suitable multi-core host), reduced to `concurrency` if that cap is lower.

   If a `time-budget` was supplied, start one elapsed-time clock after setup, immediately before the first dispatch. Take the next PR from the queue only when a slot is free. Check the budget immediately before each worker launch, including when refilling a free slot. At or after the cutoff, start no more reviews. Let all started reviews finish and process their results normally; do not cancel them.

   Require each worker to read the entire guide and follow it within the coordinator's execution decision. Keep GitHub credentials out of builds and examples. Leave cross-PR competition grouping to the index formatter. Pass each worker:
   - PR number (`{{PR_NUMBER}}`).
   - Absolute worktree (`pr-{{PR_NUMBER}}` under `investigation-root`) and worker-local `investigation-root` (`pr-{{PR_NUMBER}}-artifacts` under `investigation-root`).
   - Absolute `{{REPORT_DIR}}` (`pr-{{PR_NUMBER}}` under `reviews-root`).
   - Absolute guide path.
   - For follow-up validation, the required checks still missing from the retained report.
   - For a PR marked for `ReReview` cleanup in step 3, pass the absolute cleanup helper path and the caller's repo, reviews, and investigation roots. The worker runs the helper with `-Mode ReReview` and its own PR number before reviewing, then recreates its artifact directory if removed. When writing the replacement `result.json`, carry forward retained fix inventory (`fixWorktreePath`, `fixArtifactsPath`, `containers`) and clear removed inventory fields.
   - The host-check result and execution decision from `## Review execution`, plus environment probe results, if probed. If authorized, tell the worker to run the supported builds and examples. If not, give the reason and require the worker to document the checks skipped. Workers must still honor any execution restrictions that apply to them.
6. As each review or follow-up returns, verify `report.md` and `result.json` exist in `{{REPORT_DIR}}` and confirm the reviewed revision still matches the live PR or qualifies for reuse. Verify which required builds and consumer examples ran. If the worker omitted authorized validation without a blocker, re-run the missing checks. Update only that PR's entry in the snapshot JSON produced by `Get-ReviewRunPlan.ps1`:
   - If a usable review exists, restore any saved SLA `status` and `reason` when a validation retry ends, including on failure. If there is no SLA category, omit `status` or set it to `null` so `Write-ReviewIndex.ps1` reads the verdict from `pr-<number>/result.json`. Local validation can change the verdict or validation note, but does not by itself change who needs to act on the PR. Change an SLA category only when fresh PR evidence justifies it (for example, a contributor replied or pushed new commits), and record the reason.
   - If required validation is still incomplete, set `reviewIncompleteReason` in both the snapshot row and `result.json` to a single line naming the missing checks and the blocker, including when a validation-only retry failed but the review still applies. Preserve the other result fields. Once all required checks are accounted for, remove the snapshot note and explicitly set `result.json`'s `reviewIncompleteReason` to `null` so an older index note cannot schedule another retry.
   - Only when no usable review exists, set `status` to `skipped` if the review was not performed, or `failed` if the review attempt failed. Supply a single-line `reason`.

   Re-render `index.md` before waiting for another result. After the queue is exhausted or the cutoff has been reached, reconcile and render once more when all started reviews finish. For PRs deferred by the cutoff, preserve existing review artifacts. Leave unstarted new reviews `pending` with a single-line reason that the time budget was reached. Restore the saved `status` and `reason` for unstarted validation retries, keeping the outstanding checks in `reviewIncompleteReason` in both the snapshot and `result.json`. Report how many reviews were deferred by the budget. The coordinator is the sole index writer.

## Safety constraints

- Do not run mutable review steps in the caller's working tree unless only one worker is active and the user explicitly allows it.
- Never remove `VCPKG_DOWNLOADS`, unrelated worktrees, or unrecorded containers.
- If `VCPKG_DOWNLOADS` is already nonempty, preserve it for all workers and review commands. Use that shared directory only through vcpkg; never clean or delete it. Otherwise, do not set it.

## Required output layout

Write only final deliverables under the fixed `reviews-root`, not under `investigation-root`:

1. `index.md` at `reviews-root`.
2. `report.md` and `result.json` in each worker's `{{REPORT_DIR}}`, following the shared guide's output schema.

The index shows an age before each PR link (`<1h`, whole hours, or whole days), links each existing `report.md` wherever that PR appears, and lists PRs within each category oldest first by the underlying timestamp, with unknown ages last.
For SLA-required rows it measures from the most recent actionable event: opening the PR, marking it ready for review, updating its commits, a non-bot contributor reply, a current maintainer approval, or a check failure blocking an approved PR. The earliest check suite on the head commit estimates when it reached the PR; without that timestamp, the planner uses the commit date. All other rows, including `waiting-for-contributor` and `draft`, measure from the latest PR activity. Preserve the snapshot's activity timestamps when updating row statuses; each render recalculates the display age.
Reviews with outstanding validation show a `review incomplete` note beside the report link. A retained incomplete review in an explicit SLA category counts as both reviewed and in that category; a queued or running validation retry counts as pending only.

Do not stop until the index and every reviewed PR's report and `result.json` exist at these absolute destinations and are complete. Reviews not started before the cutoff are left for a later run.
