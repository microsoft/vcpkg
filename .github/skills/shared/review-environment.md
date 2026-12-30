# Review environment

## Linux and Android probe

Use this probe only when a review needs Linux or Android validation the host cannot perform. On Windows, check whether `wslc` is available and already has the exact CI images, read from the caller's checkout (do not hard-code tags):

- `ANDROID_DOCKER_IMAGE` in `scripts/azure-pipelines/android/azure-pipelines.yml`
- `x64LinuxDockerImage` and `arm64LinuxDockerImage` in `scripts/azure-pipelines/azure-pipelines.yml`

First run `wslc container list` to check the runtime, then `wslc image inspect <image>` for each required image. If the review will reuse a recorded container, also run `wslc container inspect <name>` for that container. Bound each command to 15 seconds; on timeout, stop only the probe process you launched. An image inspection alone does not establish that the container runtime responds. Other available executors such as `docker`, `moby-*`, or `podman` may be used instead after passing the equivalent runtime and exact-image checks. Do not pull images, start containers, or change machine configuration for this probe.

### Required-container review gate

When a review needs container validation, proceed only if the [Linux and Android probe](#linux-and-android-probe) confirms a responsive, permitted executor with every required exact image. A timeout, failed runtime check, missing image, or inability to run the probe leaves the gate closed unless an available alternative passes. Immediately tell the user that the review did not start, which platform is blocked, and the failed command and error or missing prerequisite. Stop without falling back to a partial review or changing existing review artifacts or classifications. Report this as an environment blocker, not a PR defect. Host-only reviews do not need this gate.

Do review work on the host; use a container only for Linux or Android validation the host cannot perform, not as a substitute for host validation.

When any child may need such validation, orchestrating reviewers probe once and pass the results to every child; children reuse them instead of probing again.

Give each worker its own containers, and prefer copying sources into containers over slow Windows bind mounts. Preserve evaluation containers at your discretion, such as when they retain a reproduced failure worth inspecting. Every preserved container must be recorded with its name and image in `result.json` `containers`; record its in-container paths in `## Fix handoff` when available. Both review and fix workflows use this shared inventory so later refresh cleanup can find preserved containers. Workflows that preserve no containers and have no inventory entry remove their containers.
