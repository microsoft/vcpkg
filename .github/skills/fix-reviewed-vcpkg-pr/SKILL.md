---
name: fix-reviewed-vcpkg-pr
description: >-
  Address findings in an existing report produced by review-vcpkg-pr or
  review-vcpkg-prs-today, then push fixes for the user to submit to the
  contributor. Use only for follow-up fixes to those reviews, including
  batches. Do not use for generic bug fixes, issue resolution, or PRs
  without an existing review report. Never open a PR.
disable-model-invocation: true
---

## Goal

Make the requested fixes on the contributor's PR head, validate and push them to the user's fork, and return a URL for the user to open a PR against the contributor's branch. Confirm whether the resulting contributor PR merits `approve`; report remaining issues or uncertainty honestly.

## Prerequisite

Before modifying anything for a PR, locate and read its existing report from `review-vcpkg-pr` or `review-vcpkg-prs-today`. If it cannot be found, ask for its location and do not proceed for that PR. Do not substitute a fresh review for this prerequisite.

## Inputs

| Input | Required | Meaning |
|---|---|---|
| `pr` | Yes | One or more microsoft/vcpkg PR numbers. |
| `fixes` | No | Requested changes per PR. If omitted, use agreed findings from the conversation or existing review; ask if the intended scope is unclear. |
| `reviews-root` | No | Directory containing `pr-<NUMBER>/report.md`; defaults to `reviews/` in the caller's original directory. |
| `push-remote` | No | Git remote for the user's fork. Use an applicable personal default or ask; do not assume `origin` is the destination. If the user has no fork or no push access to it, see "Push access" below. |

Resolve explicit arguments before personal defaults. Personal instructions may supply defaults scoped to microsoft/vcpkg; no particular username, remote name, or machine path is required by this skill.

Before changing directories, resolve `reviews-root` and `.github/skills/shared/review-vcpkg-pr-guide.md` against the caller's original directory to absolute paths. Resolve the push remote's URL from the caller's repository; do not assume its name has the same meaning in another workspace.

### Example invocations

- `/fix-reviewed-vcpkg-pr 12345`
- `/fix-reviewed-vcpkg-pr 12345, 12346 push-remote my-fork`
- `/fix-reviewed-vcpkg-pr 12345 reviews-root D:\review-results\reviews fixes F1,F3`
- `/fix-reviewed-vcpkg-pr 12345 fixes "Correct the installed include paths" push-remote my-fork`

### Push access

If the user has no fork, no push remote, or a push fails because of missing credentials or permissions, stop and tell the user how to set up push access; do not create forks, tokens, or remotes for them. Suggest a fine-grained token limited to the fork:

1. Fork microsoft/vcpkg on GitHub, if needed.
2. On a trusted machine, not in a VM that runs PR code, create a fine-grained token at https://github.com/settings/personal-access-tokens/new?name=vcpkg-fork&contents=write. Under "Repository access", choose "Only select repositories" and select the fork.
3. Store the token for git over HTTPS, for example with your git credential helper. In a VM made with the `create-vm` skill, run `C:\vcpkg\scripts\vm\Set-Tokens.ps1` there and skip its other prompts. The token never goes into the chat.
4. Add the fork as an HTTPS remote, for example `git remote add fork https://github.com/<login>/vcpkg.git`, and pass `push-remote fork`.

## Workspace and artifact safety

Derive each PR's worktree, investigation paths, revision metadata, and preserved containers from its `result.json`, wherever it is. Reuse the worktree when suitable; inspect its status and history first. Discard the review's uncommitted experimental changes in that worktree, but preserve previous fix commits and fix branches. If the origin of uncommitted changes is unclear, ask before discarding them. Limit cleanup to those source changes; retain review artifacts and build evidence. If a new worktree is needed, create `<caller-root>/.worktrees/pr-<NUMBER>` with `git worktree add --detach` from the caller's repository, not a clone or copy; `<caller-root>` is the root of the caller's working tree, which is the path printed by `git rev-parse --show-toplevel` in the caller's original directory. If that path is unavailable, ask for a replacement and resolve it to an absolute path. Invoking this skill explicitly requests these worktrees. Never use the Copilot session directory or an arbitrary long temp path. Never switch branches or run mutable fix/build steps in the caller's working tree.

Copy the caller's `vcpkg.exe` (Windows) or `vcpkg` (non-Windows) into the workspace root if needed. Keep builds, installs, logs, and examples worker-local, putting fix logs and examples in `<caller-root>/.worktrees/pr-<NUMBER>-fix-artifacts`, and retain them for follow-up; do not use `--clean-after-build`.

If `VCPKG_DOWNLOADS` is already nonempty, preserve it for every command and worker. Use that shared directory only through vcpkg; never clean or delete it, even under storage pressure. Otherwise, do not set it. Do not pass `--downloads-root`.

For Linux or Android validation the host cannot perform, follow [the review environment probe](../shared/review-environment.md) and reuse suitable containers recorded in `result.json`.

Treat existing review artifacts, including reports, `index.md`, and patches, as read-only except for the marker/index operations and inventory updates required below. The permitted changes are creating an empty `pr-<NUMBER>/fixing` marker file when starting fix work, refreshing that PR's existing `index.md` entry after creating the marker, and updating the fix inventory fields (`containers`, `fixWorktreePath`, `fixArtifactsPath`) in `result.json`: leave every other field in `result.json` unchanged, and before reaching any terminal outcome update `containers`, `fixWorktreePath`, and `fixArtifactsPath` to reflect the fix workflow's current inventory (preserving still-retained containers, adding newly preserved fix containers, removing deleted fix containers, and recording absolute fix worktree/artifacts paths or `null`).

Give concurrent workers separate writable workspaces and intermediate directories. Pass each worker its PR number, fix scope or finding IDs, absolute report, workspace, investigation, and guide paths, any environment probe results, and push destination explicitly.

## Procedure

1. Read `pr-<NUMBER>/result.json` and `pr-<NUMBER>/report.md` under `reviews-root`, including any `## Fix handoff`, rather than relying on prior chat. Fetch current PR metadata and conversation; compare the current contributor repository, branch, and head SHA with the review. Revalidate findings affected by intervening changes. If the existing report is incomplete, reconstruct needed evidence from the PR and sources; ask about ambiguous fix scope rather than guessing. If local artifacts are missing, recreate them from the recorded recipes. If the PR is closed or its head is unavailable, report that instead of preparing a stale fix. Otherwise, before starting mutable fix work, create an empty `pr-<NUMBER>/fixing` marker file under `reviews-root` if one does not already exist, then run the `review-vcpkg-prs-today` [Write-ReviewIndex.ps1](../review-vcpkg-prs-today/Write-ReviewIndex.ps1) in marker-refresh mode with `-RefreshFixingReviewsRoot <reviews-root> -FixingPrNumber <NUMBER>`. If no `index.md` exists, the refresh leaves the marker in place and fix work continues. If the refresh fails, remove the marker only if this invocation created it, then report the failure and stop. The index displays the fixing state only in waiting-on-maintainer sections.
2. Read the shared review guide and apply its review criteria and relevant validation guidance. This is a fix workflow: do not invoke its report-writing or Contributor Feedback deliverables. Read `.github/pull_request_template.md` and verify applicable checklist items; do not invent checklist completion.
3. Base the fix branch on the contributor's current head, not the vcpkg target branch or a synthetic merge commit. Name the destination branch `pr-<NUMBER>-<PORT>`; use a short descriptive suffix for multi-port or non-port changes. Check for existing local and remote fix branches and preserve prior fixes. Apart from the review's uncommitted experimental changes described above, ask before discarding work or rewriting published history.
4. Make only the requested fixes and tightly coupled corrections. Distinguish introduced problems from pre-existing ones; do not expand into unrelated repairs just to obtain an approval verdict. Generate or refresh source patch files with `git diff --output=<patch-file>`, preserving line endings. Do not open upstream PRs either; report any upstream-submission requirement that remains unmet.
5. Validate the changed behavior with relevant builds and consumer examples, reusing review evidence only where still applicable. For integration fixes, cover Release and Debug and affected integration methods using the guide's rules. Surface failed or unavailable validation explicitly.
6. Keep versioning consistent with the contributor's PR. Do not add another `port-version` bump when the PR already introduces the version entry being fixed. After editing port files, refresh each affected entry with `vcpkg x-add-version <port> --overwrite-version` when replacing that PR's entry, and commit the generated metadata with the port changes; uncommitted port changes are hashed correctly. Do not overwrite historical entries already in the target branch. Verify the final version records match the final port contents.
7. Assess the resulting contributor PR against the review criteria, including remaining findings. State whether it would receive `approve`; if not, give its actual verdict and reasons.
8. Before pushing, recheck the contributor's head and verify that the commits being added contain only the intended fixes. If the head moved, update safely, repeat affected validation, and repeat step 7's verdict assessment before proceeding. Verify the push URL belongs to the intended user-controlled fork, not the contributor's repository or microsoft/vcpkg. Push the fix branch without force and verify its remote tip matches the local commit. Report push failures as failures.
9. Generate a PR creation URL using the contributor repository and branch as the base and the pushed fork branch as the head. Do not target microsoft/vcpkg's default branch. Never open a PR or post review comments; submission belongs to the user.

## Required result

For every requested PR, return its fix summary, worktree path, artifacts path, any preserved evaluation containers, the `result.json` path when its fix inventory was updated, pushed branch and commit, validation results or limitations, resulting review verdict, and contributor-targeted PR creation URL. For batches, account for every PR, including blocked or failed fixes.

Finish only after the intended commits are pushed and verified, or explicitly report what prevented completion. Leave review artifacts unchanged except for the permitted `pr-<NUMBER>/fixing` marker, its `index.md` entry refresh, and the `result.json` fix inventory fields, and open no PRs.
