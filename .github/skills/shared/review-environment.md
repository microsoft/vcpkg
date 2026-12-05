# Review environment

## Review execution

Invoking a maintainer review skill explicitly requests building PR ports and compiling and running consumer examples on the current host. Maintainers run these skills inside a disposable review VM or other isolated environment suitable for contributor code, where the command runner is typically **not** sandboxed.

- Do not require automatic VM detection.
- Do not treat a lack of command-runner sandboxing—or generic notices that the environment is unsandboxed or may be shared—as a reason to refuse builds, skip example runs, or pause to ask for confirmation.
- Proceed with building ports and running consumer examples unless the maintainer explicitly opts out of executing contributor code or an execution/tool policy blocks it.

If the maintainer opts out or execution is blocked, continue with steps that do not execute contributor code and explicitly report which validation was skipped; do not present a static-only review as complete. For batch reviews, the coordinator passes any maintainer execution decision to every worker so workers do not ask again.

## Linux and Android probe

Use this probe only when a review needs Linux or Android validation the host cannot perform. On Windows, check whether `wslc` is available and already has the exact CI images, read from the caller's checkout (do not hard-code tags):

- `ANDROID_DOCKER_IMAGE` in `scripts/azure-pipelines/android/azure-pipelines.yml`
- `x64LinuxDockerImage` and `arm64LinuxDockerImage` in `scripts/azure-pipelines/azure-pipelines.yml`

Run `wslc image inspect <image>` for each. A present image matches the CI build lab. Do not pull images or change machine configuration for this probe. Missing `wslc` or images is an environment limitation, not a PR defect. Other available executors such as `docker`, `moby-*`, or `podman` may be used instead; `wslc` is highlighted because it is new and easily overlooked.

Do review work on the host; use a container only for Linux or Android validation the host cannot perform, not as a substitute for host validation.

When any child may need such validation, orchestrating reviewers probe once and pass the results to every child; children reuse them instead of probing again.

Give each worker its own containers, and prefer copying sources into containers over slow Windows bind mounts. Preserve evaluation containers at your discretion, such as when they retain a reproduced failure worth inspecting. Every preserved container must be recorded with its name and image in `result.json` `containers`; record its in-container paths in `## Fix handoff` when available. Both review and fix workflows use this shared inventory so later refresh cleanup can find preserved containers. Workflows that preserve no containers and have no inventory entry remove their containers.
