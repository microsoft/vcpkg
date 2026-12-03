# Review environment probe

Use this probe only when a review needs Linux or Android validation the host cannot perform. On Windows, check whether `wslc` is available and already has the exact CI images, read from the caller's checkout (do not hard-code tags):

- `ANDROID_DOCKER_IMAGE` in `scripts/azure-pipelines/android/azure-pipelines.yml`
- `x64LinuxDockerImage` and `arm64LinuxDockerImage` in `scripts/azure-pipelines/azure-pipelines.yml`

Run `wslc image inspect <image>` for each. A present image matches the CI build lab. Do not pull images or change machine configuration for this probe. Missing `wslc` or images is an environment limitation, not a PR defect. Other available executors such as `docker`, `moby-*`, or `podman` may be used instead; `wslc` is highlighted because it is new and easily overlooked.

Do review work on the host, which is expected to be an isolated review VM. Use a container only for Linux or Android validation the host cannot perform, not as a substitute for host validation.

When any child may need such validation, orchestrating reviewers probe once and pass the results to every child; children reuse them instead of probing again.

Give each worker its own containers, and prefer copying sources into containers over slow Windows bind mounts. Preserve evaluation containers at your discretion, such as when they retain a reproduced failure worth inspecting. Every preserved container must be recorded with its name and image in `result.json` `containers`; record its in-container paths in `## Fix handoff` when available. Both review and fix workflows use this shared inventory so later refresh cleanup can find preserved containers. Workflows that preserve no containers and have no inventory entry remove their containers.
