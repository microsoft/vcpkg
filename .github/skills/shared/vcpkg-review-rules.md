# vcpkg PR review rules

A database of review rules for pull requests to [microsoft/vcpkg](https://github.com/microsoft/vcpkg). Each rule describes a violation and has an ID, a category, an impact severity, a scope, a concrete check, and its sources: vcpkg documentation and/or links to reviewer comments on microsoft/vcpkg pull requests where maintainers raised the problem.

The rules complement [review-vcpkg-pr-guide.md](review-vcpkg-pr-guide.md). This database is a superset of the review guide, and the review guide builds on the whole [maintainer guide](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide). Every maintainer-guide section that states a requirement on a change is covered by at least one rule; sections that only describe pull request process, such as draft PRs or closing inactive PRs, are covered by the review guide's instruction to read the whole maintainer guide. When the guide and a rule disagree, the guide wins.

## Applying the rules

1. Classify the change: new port, port update (new upstream version or packaging fix), version database, CI baseline, scripts/tooling, or helper port. Then select every rule whose **Scope** matches. Rules with scope `all` apply to every port change.
2. Evaluate each selected rule against the evidence the review can obtain. Evidence includes the diff, the complete port directory, upstream sources at the packaged revision, CI logs, and the installed package. Don't treat an unverified rule as passing.
3. Flag each violation with the rule ID, the affected file and line, the evidence, its impact, and whether the PR introduced the problem or it already existed. The review guide decides from impact and origin whether a violation blocks the PR.
4. Rule IDs belong in maintainer-facing findings. Contributor-facing feedback describes the problem and links the documentation instead of citing rule IDs.
5. Don't apply a rule to dead branches that are skipped by `if(FALSE)` or similar.

**Severity**

Severity describes the impact of a violation, using the review guide's classes. It doesn't say whether the violation blocks the PR.

- `security`: creates or hides a security risk, such as unverified or mutable downloads, build-time downloads, known vulnerabilities, programs that modify the user's system, or exposed credentials.
- `legal`: a licensing, copyright, or redistribution problem.
- `high`: breaks users or the registry, such as failed builds or installs, unusable or wrongly linked packages, file conflicts, or machine-dependent results.
- `medium`: degrades correctness, completeness, or maintainability without breaking typical use.
- `low`: a style, consistency, or convenience problem.

**Scope**

- `all`: Every change to a port.
- `new-port`: Ports that the PR adds.
- `port-update`: Changes to existing ports.
- `versions`: Changes under `versions/`.
- `ci-baseline`: Changes to `scripts/ci.baseline.txt` or `scripts/ci.feature.baseline.txt`.
- `scripts`: Changes under `scripts/` other than the two CI baseline files, under `triplets/`, or to tooling.
- `helper-port`: `vcpkg-*` helper (script) ports.

**Sources**

- Documentation links point to [learn.microsoft.com/vcpkg](https://learn.microsoft.com/vcpkg) or to files in this repository.
- `PRs:` links point to reviewer comments where maintainers raised the problem.
- Rules that list only PR links are established reviewer practice that isn't documented elsewhere.

## Maintaining this database

- IDs have the form `<CATEGORY>-<NAME>`, such as `DEP-NADD`: the category's 2-3 letter code and a 3-4 letter name for the rule, in uppercase letters and unique within the category. Give a new rule a name that no other rule in its category has had.
- IDs are permanent. Don't change a published ID, even when the rule's wording changes, and don't reuse the ID of a removed rule. To remove a rule, delete its entry and update every reference to it.
- Write each rule as a violation: the title names what is wrong, **Rule** says what constitutes the violation and why it matters, and **Check** says how a reviewer detects it.
- Don't add rules that only restate what GitHub checks, CI, or post-build validation already enforce, or that describe pull request process rather than a problem in the change. Don't state in a rule whether it blocks.
- Back each new rule with documentation or with at least one link to a reviewer comment on a microsoft/vcpkg pull request.

## Categories

| Prefix | Category | Rules |
|---|---|---|
| `PR` | [Pull request scope and process](#pr-pull-request-scope-and-process) | 9 |
| `NEW` | [New port acceptance](#new-new-port-acceptance) | 15 |
| `VER` | [Versioning and version database](#ver-versioning-and-version-database) | 16 |
| `MAN` | [Manifest (vcpkg.json)](#man-manifest-vcpkgjson) | 7 |
| `SRC` | [Source acquisition](#src-source-acquisition) | 11 |
| `PAT` | [Patches](#pat-patches) | 23 |
| `PF` | [Portfile authoring](#pf-portfile-authoring) | 22 |
| `DEP` | [Dependencies and features](#dep-dependencies-and-features) | 26 |
| `BLD` | [Build configuration and build systems](#bld-build-configuration-and-build-systems) | 27 |
| `LAY` | [Installed layout and post-build checks](#lay-installed-layout-and-post-build-checks) | 20 |
| `INT` | [Consumer integration (CMake and pkg-config)](#int-consumer-integration-cmake-and-pkg-config) | 30 |
| `USE` | [Usage text](#use-usage-text) | 6 |
| `LIC` | [License and copyright](#lic-license-and-copyright) | 7 |
| `PLT` | [Platform and triplet support](#plt-platform-and-triplet-support) | 7 |
| `CI` | [CI, baselines, and testing](#ci-ci-baselines-and-testing) | 12 |
| `SCR` | [Scripts, tooling, triplets, and helper ports](#scr-scripts-tooling-triplets-and-helper-ports) | 23 |

Total: 261 rules.

## PR: Pull request scope and process

### PR-CHKL: New-port checklist missing, substituted, or contradicted by the port

- **Rule:** The violation is a new-port PR without the completed new-port checklist from the PR template: the checklist is missing or left commented out, replaced by the update checklist or a self-made list, or has a tick the port contradicts, such as a naming tick without a working Repology link, a search-results screenshot, or a genuine Owner-Repo name. The checklist records the contributor's own verification of the new-port requirements; a missing or false one shifts that work to reviewers and undermines trust in the other claims.
- **Check:** Find the uncommented new-port checklist in the PR body and verify each tick through its covering rule instead of trusting it: maturity NEW-IMM; port name NEW-NAME; optional dependencies controlled DEP-PROB; versioning scheme VER-SCHM; license declaration LIC-SPDX; copyright file LIC-CPYR and LIC-EDIT; authoritative source SRC-UNOF; usage text accurate USE-VRBT, brief USE-SHRT, and no redundant usage file USE-DUPL; version database VER-XADD and VER-ENTR.
- **Severity:** low · **Scope:** new-port
- **Sources:** [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); PRs: [#51110](https://github.com/microsoft/vcpkg/pull/51110#pullrequestreview-4102793453), [#52310](https://github.com/microsoft/vcpkg/pull/52310#pullrequestreview-4472695426)

### PR-DEMO: Fix without a demonstrated problem or mechanism

- **Rule:** The violation is a fix or scripts PR that doesn't demonstrate the problem or how the change solves it: no concrete failure (triplet, commands, logs, or a reproducible example) on current master, no root cause, no explanation of why the change fixes it or why CI doesn't already fail, claims or new knobs without evidence or a concrete use case, or unexplained flags (e.g., `-fPIC`) or workarounds. An unverified fix can hide the real cause, and a workaround for unexplained behavior can't be maintained or safely removed; it can live in an overlay port until the cause is understood.
- **Check:** The description lacks error output, repro steps, or root-cause analysis; the failure doesn't reproduce on current master; the diff adds flags, options, or workarounds the description doesn't explain; or the change patches a consumer for a dependency's bug (PAT-WKRD).
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#52127](https://github.com/microsoft/vcpkg/pull/52127#issuecomment-4653580439), [#45763](https://github.com/microsoft/vcpkg/pull/45763#issuecomment-2923605696)

### PR-AIGC: Obviously AI-generated churn the author doesn't understand

- **Rule:** The violation is an obviously AI-generated PR with a lot of churn whose author shows no clear understanding of what the changes do: guessed portfile operations (deleted directories, toggled options) the author can't justify, reviewer feedback relayed to an LLM and its output pasted back, or reviewer questions the author can't answer. Maintainers inherit the code, and changes nobody can explain can't be verified or maintained.
- **Check:** Large diffs of unexplained or guessed portfile operations (deleted directories, toggled options); long generated descriptions without a concrete problem; review threads left unanswered or answered with generated text that doesn't address the question.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#52310](https://github.com/microsoft/vcpkg/pull/52310#discussion_r3400131572), [#55096](https://github.com/microsoft/vcpkg/pull/55096#issuecomment-6997392791)

### PR-UNRL: Changes unrelated to the titled change bundled into the PR

- **Rule:** The violation is a PR that bundles changes unrelated to its titled change, such as updates of ports the change doesn't require or new features bundled into a version update. A coherent PR may include dependency ports the change requires (unless another open PR already provides them; then it declares "Depends on #N" per PR-PREQ), fixes for dependents the change breaks, port families that must move atomically (`boost-*`, `qt*`, `kf*`), and tiny, tightly coupled additions whose coupling the PR explains. Smaller PRs review faster, get CI results sooner, and keep a contested part from delaying the rest.
- **Check:** List the `ports/<name>/` directories in the diff; for each beyond the titled port, check whether the titled change requires it (a dependency it needs, a dependent it breaks, a family member) and whether another open PR already provides it; flag new features bundled into a version update.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Make separate pull requests per port](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#make-separate-pull-requests-per-port); PRs: [#37727](https://github.com/microsoft/vcpkg/pull/37727#pullrequestreview-1992337351), [#54067](https://github.com/microsoft/vcpkg/pull/54067#pullrequestreview-5301503082)

### PR-CHRN: Whitespace, line-ending, or formatting churn in the diff

- **Rule:** The violation is churn in lines or files the PR doesn't functionally modify, including portfiles, CMake templates, and `versions/*.json`: whitespace, line-ending, indentation, or trailing-newline changes, gratuitous renames, or reformatting; files converted from LF to CRLF; `* text=auto` added to `.gitattributes` as a workaround; or added lines that leave a file without a final newline or with doubled blank lines. The CRLF and trailing-whitespace fixes the PR workflow requires in non-patch files of touched ports (it reports pre-existing problems too) and normalizing an edited usage file to the standard template (USE-TMPL) aren't churn. Churn hides the real change from reviewers.
- **Check:** A changed file whose `git diff -w` is empty; hunks that only reindent, rename, or rewrap unchanged code; whole-file LF-to-CRLF conversions; `* text=auto` in `.gitattributes`; `\ No newline at end of file` or consecutive blank lines in added text. Fixes for the workflow's "Incorrect whitespace" errors are required, not churn. Line endings inside patch files follow PAT-DIFF.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Avoid unrelated cosmetic changes](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#avoid-trivial-changes-in-untouched-files); [untrustedPR workflow](https://github.com/microsoft/vcpkg/blob/master/.github/workflows/untrustedPR.yml); PRs: [#53842](https://github.com/microsoft/vcpkg/pull/53842#pullrequestreview-5164063589), [#35047](https://github.com/microsoft/vcpkg/pull/35047#pullrequestreview-1726628679), [#50045](https://github.com/microsoft/vcpkg/pull/50045#discussion_r2818720299)

### PR-COSM: Cosmetic-only port edits or no-effect port-version bumps

- **Rule:** The violation is a cosmetic-only change to a port the PR has no functional reason to modify (reformatting, renamed variables, typo fixes, updated `$schema` URLs), or a `"port-version"` bump that changes nothing a user gets: no upstream change, no change to what the port produces, and no fix for a real correctness, compatibility, reliability, or reproducibility problem. Such fixes aren't cosmetic even if the installed files stay the same. Cosmetic changes rebuild the port and its dependents for no benefit.
- **Check:** Hunks in otherwise untouched ports that only change formatting, naming, comments, or `$schema`; PRs whose only change is comments, usage or description rewording, or formatting plus a port-version bump.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Avoid unrelated cosmetic changes](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#avoid-trivial-changes-in-untouched-files); PRs: [#51646](https://github.com/microsoft/vcpkg/pull/51646#pullrequestreview-4276961765), [#44449](https://github.com/microsoft/vcpkg/pull/44449#issuecomment-2732174606)

### PR-RVRT: Deliberate existing behavior reverted without addressing its rationale

- **Rule:** The violation is a PR that removes or reverts non-obvious existing behavior, such as an option like `-DBUILD_TOOLS=OFF`, a wrapper, naming, a disabled component, or an earlier bugfix, without finding the PR that introduced it (git blame) and addressing its rationale in the description, or that reverts it blindly instead of refining the logic so the original scenario keeps working. Blind reverts reintroduce the problem the earlier change fixed and cause bug ping-pong.
- **Check:** The diff deletes or inverts code that an earlier PR added on purpose without referencing that PR, or the description admits the original reason is unknown; `git blame` the removed lines and read the introducing PR.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#34466](https://github.com/microsoft/vcpkg/pull/34466#discussion_r1362648080), [#46709](https://github.com/microsoft/vcpkg/pull/46709#issuecomment-3152776112)

### PR-PREQ: Other PRs' changes copied in, or workarounds kept after a prerequisite merged

- **Rule:** The violation is a PR that copies commits or changes from another open PR instead of declaring "Depends on #N", a branch that carries commits from the contributor's other PR branches instead of starting from current master, or workarounds such as patches kept after the prerequisite merged. A required dependency update goes in the same PR (PR-UNRL, VER-DEPV) unless another open PR already provides it; then the PR declares the dependency. Copied changes drift from the version under review, and the dependent change can't merge before its prerequisite anyway; leftover workarounds duplicate what master now provides.
- **Check:** Commits or port changes matching another open PR's; branch history containing the contributor's other PR commits; for a PR whose prerequisite ("Depends on #N" or the `depends:different-pr` label) has merged, patches or workarounds duplicating the merged change.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#51358](https://github.com/microsoft/vcpkg/pull/51358#pullrequestreview-4173291038), [#37119](https://github.com/microsoft/vcpkg/pull/37119#issuecomment-2033008689)

### PR-MRG: Merge or rebase silently dropped, reverted, or corrupted the PR's changes

- **Rule:** The violation is a PR that, after a merge from master, a rebase, or a conflict resolution, no longer contains changes it previously had or carries corrupted ones: lost portfile lines, a patch listed in `PATCHES` that is missing or a patch file no longer listed, reverted fixes, or hunks mangled by conflict markers. The PR silently stops doing what its description and earlier review say.
- **Check:** Compare the net diff with the previously reviewed diff and the description; cross-check `PATCHES` entries with the patch files in the port directory; inspect "Merge branch 'master'" commits for reverted PR lines; search changed files for leftover `<<<<<<<` or `>>>>>>>` markers.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#5600](https://github.com/microsoft/vcpkg/pull/5600#discussion_r263984297), [#5698](https://github.com/microsoft/vcpkg/pull/5698#issuecomment-477777796), [#12229](https://github.com/microsoft/vcpkg/pull/12229#issuecomment-670393211), [#53326](https://github.com/microsoft/vcpkg/pull/53326#issuecomment-5252691507)

## NEW: New port acceptance

### NEW-IMM: Packaged project too immature for the curated registry

- **Rule:** The violation is a new port whose packaged project has no release at least six months old and no six months of active public development, isn't an official component of a project meeting that bar, and shows no equivalent maturity. Private development time, code quality, CI coverage, or filling a registry gap don't substitute. Every curated port carries ongoing maintenance cost; immature projects belong in overlay ports or a custom registry.
- **Check:** Compare upstream's repository creation, first public commit, and first release dates with the PR date; scrutinize "Some other reason" checklist claims, bursts of same-day releases, stub-heavy code, frequent renames, and absence from search results.
- **Severity:** medium · **Scope:** new-port
- **Sources:** [Maintainer guide: Packaged components should be mature](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#packaged-projects-should-be-mature); [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); PRs: [#55108](https://github.com/microsoft/vcpkg/pull/55108#issuecomment-6958420978), [#53328](https://github.com/microsoft/vcpkg/pull/53328#pullrequestreview-4901564826)

### NEW-NAME: Port name ambiguous or not strongly associated with the project

- **Rule:** The violation is a new port whose name doesn't lead to its project: not its Repology or distro package name, not strongly associated with it in web searches, and not `<github-owner>-<repo>`. Typical cases: short or common-word names, or names whose stem collides with other projects after stripping cpp, free, lib, open, and numerals (these affixes never disambiguate), without an owner prefix; suite or brand prefixes (boost-, bext-, google-) on projects that aren't official members; reinventions of upstream's own name (cpprealm for realm-cpp). The test is "strongly associated", not merely unused; unprefixed exceptions need evidence such as the same name in curated distros or a Repology collision only with a long-dead project. Only the port name is constrained, not library, header, or CMake names; a published name can never be reassigned.
- **Check:** Look up `repology.org/project/<name>/versions` and search the web for "<name>" and "<name> C++"; compare hits with the upstream owner/repository and existing ports. Reduce the name to its stem and repeat; reject `cpp-<stem>`, `lib<stem>`, or `<stem>6` as disambiguation, and for `<suite>-*` names confirm the repository belongs to the suite's official organization. Without a strong association, expect `<github-owner>-<repo>`. Verify the PR template's naming checkbox and search screenshot instead of trusting them.
- **Severity:** medium · **Scope:** new-port
- **Sources:** [Maintainer guide: Example: Ambiguous port name](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#example-ambiguous-port-name); [Maintainer guide: Use distinctive port names](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#check-names-against-other-repositories); [PR review checklist c000009](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000009); [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); PRs: [#51596](https://github.com/microsoft/vcpkg/pull/51596#discussion_r3210714772), [#45125](https://github.com/microsoft/vcpkg/pull/45125#pullrequestreview-2792638249), [#37471](https://github.com/microsoft/vcpkg/pull/37471#issuecomment-2016244451), [#50013](https://github.com/microsoft/vcpkg/pull/50013#issuecomment-3917022150)

### NEW-IDLE: New port for an inactive or unreachable upstream

- **Rule:** The violation is a new port for an inactive component: declared abandoned, an archived repository or one not accepting contributions, unresponsive or unreachable maintainers, long-unfixed CVEs, or no meaningful changes for a long time. Foundational, stable components such as zlib are exempt. vcpkg must be able to take problems and patches upstream; otherwise it becomes the component's de facto maintainer.
- **Check:** Inspect upstream for archived or abandoned notices, last meaningful commit and release dates, open CVEs, a working issue tracker or PR venue, and responses to the contributor's upstream reports.
- **Severity:** medium · **Scope:** new-port
- **Sources:** [Maintainer guide: Packaged components should be stable and actively maintained](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#packaged-projects-should-be-stable-and-actively-maintained); PRs: [#53208](https://github.com/microsoft/vcpkg/pull/53208#issuecomment-5199022877), [#52281](https://github.com/microsoft/vcpkg/pull/52281#discussion_r3400054989)

### NEW-NOCI: Port not built and tested in CI on any official triplet

- **Rule:** The violation is a port that CI doesn't build and test on at least one official triplet: `"supports"` or ci.baseline.txt entries exclude every official triplet, a helper or tool port has no smoke test, or the port needs SDKs, toolchains, or interactive installs that CI lacks. Adding such a requirement to an existing port, or putting needs like CUDA or proprietary compilers in the default build instead of behind optional features, is also a violation. An untested port breaks unnoticed, and a default build that needs special SDKs or compilers fails on a typical developer workstation.
- **Check:** Flag `"supports"` or ci.baseline.txt entries leaving no official triplet tested (for an existing port, a deindexing trigger under NEW-UNMT), all-skipped CI results, portfile errors demanding manually installed SDKs or compilers, default features that need CUDA or proprietary compilers, and new dependencies of existing ports that CI can't build.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Ports must be tested in at least one official triplet](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-be-tested-in-at-least-one-official-triplet); [PR review checklist c000006](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000006); PRs: [#54264](https://github.com/microsoft/vcpkg/pull/54264#issuecomment-6026412752), [#33304](https://github.com/microsoft/vcpkg/pull/33304#issuecomment-1709251141)

### NEW-FORK: Fork packaged instead of the original project

- **Rule:** The violation is a port that packages a fork instead of the original project, unless the fork is a recognized successor, the original is unavailable and the fork has substantial community interest, or, rarely, the fork demonstrably tracks a live upstream including its security fixes. A fork packaged for small changes that could be carried as patches on upstream sources, or an accepted fork, other than a complete successor, whose `"description"` doesn't say it's a fork, is also a violation; the fork's name follows NEW-SUCC. Forks can lag upstream fixes, including security fixes, and diverge in versioning from the project users know.
- **Check:** Determine whether the fetched repository is a fork (GitHub's "forked from" note, the homepage, Repology); check whether it is a recognized successor, how far it lags upstream (including security fixes), whether its versioning diverges, and how small its diff to upstream is.
- **Severity:** medium · **Scope:** all
- **Sources:** [PR review checklist c000008](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000008); PRs: [#33246](https://github.com/microsoft/vcpkg/pull/33246#issuecomment-1710785895), [#18029](https://github.com/microsoft/vcpkg/pull/18029#discussion_r822167313)

### NEW-BIN: Prebuilt binaries that expose curated dependencies or ignore the triplet

- **Rule:** The violation is a port installing prebuilt binaries instead of building from source when the binaries bundle or require dependencies that curated ports provide and expose them to consumers' link domain (libraries, headers, CMake or pkg-config files), or when they ignore the triplet's toolchain, linkage, or CRT. Such binaries lock the dependency graph to the versions upstream built with and risk ODR, ABI, and security problems. Isolated host-only tools, self-contained link domains, and data-only packages are tolerated, though building from source is strongly preferred.
- **Check:** Look for portfiles downloading zip/nupkg/tarballs of .dll/.lib/.so instead of sources; inspect `dumpbin /dependents` or `ldd`, installed headers, and config files for vcpkg-provided libraries, and compare the binaries' linkage and CRT with the triplet.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Installing prebuilt binaries](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#installing-prebuilt-binaries); PRs: [#54684](https://github.com/microsoft/vcpkg/pull/54684#pullrequestreview-5808765304), [#40587](https://github.com/microsoft/vcpkg/pull/40587#issuecomment-2305476038)

### NEW-COPY: Versioned or variant copy of an existing port

- **Rule:** The violation is a new major-version, legacy, backend, or build-variant copy of an existing port (e.g., `onnxruntime-cuda12`) instead of an update of the existing port, whose older versions stay reachable for users who need them (VER-SER). A version-suffixed port is acceptable only when upstream maintains both lines for side-by-side use with distinct library, header, and CMake names. Lockstep add-ons packaged as separate ports instead of main-port features, and backports of older release lines not submitted by the component's author, are also violations. Copies duplicate maintenance and usually collide with the original's names.
- **Check:** Flag new ports named like an existing port plus a version or backend suffix (`openssl-1`, `<name>2`, `onnxruntime-cuda12`) or fetching the same repository; check upstream's support policy for the old line and whether library, header, or CMake names would collide.
- **Severity:** medium · **Scope:** new-port
- **Sources:** [Maintainer guide: Ports must install simultaneously](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-install-simultaneously); PRs: [#50690](https://github.com/microsoft/vcpkg/pull/50690#issuecomment-4207977542), [#38275](https://github.com/microsoft/vcpkg/pull/38275#issuecomment-2097019324)

### NEW-SUCC: Conflicting successor added beside the original, or port name repointed to a fork

- **Rule:** The violation is a fork or successor that conflicts with an existing port and enters without officially replacing it: the same PR doesn't remove the old port, migrate its dependents, or leave an empty forwarding port that consumers need. Repointing an existing port name to a fork or new owner that hasn't clearly and completely superseded the original, instead of adding a separate `<owner>-<repo>` port, is also a violation. Conflicting ports can't be installed together, and a repointed name silently switches users to a different project.
- **Check:** For overlapping new ports, confirm the old upstream is abandoned or officially succeeded, the old port is deleted in the same PR, and its dependents are migrated; flag updates that switch REPO or homepage to another owner.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Ports must install simultaneously](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-install-simultaneously); PRs: [#46990](https://github.com/microsoft/vcpkg/pull/46990#issuecomment-3250656168), [#26301](https://github.com/microsoft/vcpkg/pull/26301#issuecomment-1397676179)

### NEW-APP: Application or standalone tool packaged as a port

- **Rule:** The violation is a new port for an application or server, a pip or npm wrapper, a custom-patched tool fork, a generic build tool (these come from `vcpkg_find_acquire_program` or the system), or a port that sidesteps compliance rules. Tool-only ports are acceptable when the tool must match a registry library (protoc with protobuf). The curated registry is for C/C++ libraries, not application or tool deployment, and doesn't compete with apt, pip, or npm; such ports add maintenance without serving C/C++ consumers.
- **Check:** Flag new ports that install only executables or Python packages, shell out to npm or pip, wrap general-purpose build tools, or are justified by build speed or avoiding compliance warnings; ask how C/C++ consumers would use them.
- **Severity:** medium · **Scope:** new-port
- **Sources:** [Installation layout: tools/<port>](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-tools); PRs: [#40880](https://github.com/microsoft/vcpkg/pull/40880#issuecomment-2339549175), [#42480](https://github.com/microsoft/vcpkg/pull/42480#issuecomment-2516174643)

### NEW-BUG: Unreported upstream bug found during a new port's review

- **Rule:** The violation is an upstream bug found during the review of a new port (e.g., by AI-assisted review) that isn't reported upstream, through the project's security process if it may be exploitable, even when the port doesn't patch that code. Upstream's "not a bug" verdict is final; a fixed release or an upstream-approved patch resolves the finding; without an upstream response within 30 days of the report, the submission is closed. Bugs in upstream code found while reviewing updates are not violations. The registry aims not to ship known exploitable code, and maintainers can't audit every component themselves.
- **Check:** Findings about upstream code in the PR's reviews, including AI-assisted ones, without a linked upstream issue, security report, or fix; compare the report date with the 30-day window and read upstream's response.
- **Severity:** security · **Scope:** new-port
- **Sources:** [Maintainer guide: AI-identified bugs in new ports](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ai-identified-bugs-in-new-ports); PRs: [#54545](https://github.com/microsoft/vcpkg/pull/54545#issuecomment-6330855274), [#53948](https://github.com/microsoft/vcpkg/pull/53948#issuecomment-5739593130)

### NEW-SYS: Port runs programs that modify the user's system

- **Rule:** The violation is a port, or a script its portfile runs, that invokes `sudo`, `apt`, `brew`, `npm install`, system-wide `pip install`, or similar programs that modify the user's machine, instead of using vcpkg ports or vcpkg-acquired tools or telling the user what to install. vcpkg's contract is to leave the user's system untouched, and CI machines can't be reset after a port installs something on them.
- **Check:** Grep portfile.cmake and the scripts it runs for `execute_process` or `vcpkg_execute_*` calls to `sudo`, `apt`, `brew`, `pip install`, `npm install`, or other package managers.
- **Severity:** security · **Scope:** all
- **Sources:** [PR review checklist c000011](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000011)

### NEW-RNAM: Established port renamed or its name repurposed

- **Rule:** The violation is a PR that renames an established port, even to free a name or make it more accurate, or repurposes an existing port name for another project. An unavoidable rename is also a violation when the port was already renamed within the last 12 months, or when the ports/ directory, the manifest "name", and the versions database entries don't move together. Renames break existing users, who depend on the old name.
- **Check:** Flag PRs that delete one port directory and add another for the same project or repurpose an existing name; check the port's rename history and that versions/ files exist for the new name.
- **Severity:** high · **Scope:** port-update
- **Sources:** [Maintainer guide: Limit port renames](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#limit-port-renames); PRs: [#35032](https://github.com/microsoft/vcpkg/pull/35032#issuecomment-1839816922), [#22442](https://github.com/microsoft/vcpkg/pull/22442#issuecomment-1008611412)

### NEW-CONS: Non-obvious new port without a demonstrated minimal consumer

- **Rule:** The violation is a new port whose consumption isn't obvious and whose contributor hasn't shown the shortest working consumer (a vcpkg.json, CMakeLists.txt, and source file) or an end-to-end deployment story. Examples are plugins, resource or source drops, SDKs bound to an external runtime, several related ports at once, and ports exporting C++20 modules that every consumer compiles (e.g., an `EXCLUDE_FROM_ALL` module library target), where the story explains how dependent ports and diamond dependencies consume them, whether each consumer builds its own copy, and how duplicates are resolved. Without it, the port's practical usability and its effect on registry integrity can't be verified; maintainers assess those, not the library's domain merits.
- **Check:** New ports whose installed files aren't an ordinary library or header set, or whose integration is undocumented; installed module interface units or module targets compiled inside consumers (ask what happens when two libraries in one dependency graph both import the module). Request a minimal consumer (for example, in a gist) and verify it builds against the installed port.
- **Severity:** medium · **Scope:** new-port
- **Sources:** PRs: [#26768](https://github.com/microsoft/vcpkg/pull/26768#issuecomment-1292584895), [#43566](https://github.com/microsoft/vcpkg/pull/43566#discussion_r1962266946), [#45995](https://github.com/microsoft/vcpkg/pull/45995#issuecomment-2989281064)

### NEW-META: Meta-port over independent libraries or repackaged vendor SDK component

- **Rule:** The violation is a new aggregate meta-port over independently released libraries (such as an x11 port for all `libx*`) unless upstream ships them as one hermetic release, as boost and Qt do, and a concrete need is shown; or a port that repackages a component a vendor ships inside its SDK installer (NVTX in the CUDA toolkit) instead of consuming it from that SDK. Meta-ports add maintenance without adding content, and repackaged SDK components duplicate what the SDK already provides.
- **Check:** New ports whose vcpkg.json only lists dependencies on independently released libraries, or whose headers and libraries ship in an SDK (CUDA, etc.) that related ports already require.
- **Severity:** medium · **Scope:** new-port
- **Sources:** PRs: [#22642](https://github.com/microsoft/vcpkg/pull/22642#issuecomment-1212357714), [#46800](https://github.com/microsoft/vcpkg/pull/46800#issuecomment-3169469749)

### NEW-UNMT: Unmaintained port kept alive with patches or CI skips instead of deindexed

- **Rule:** The violation is an unmaintained port kept alive with accumulating product-code patches (patch limits: PAT-ABND) or with CI skips hiding its failures, instead of being deindexed after its consumers are handled. Triggers include holding back dependency updates (effectively dead dependents holding back an important update), unfixed CVEs, and failing or being skipped on every official CI triplet. For broad upstream API removals, affected upstreams get notice and 30 days before consumers are patched or deindexed; porting many consumers to a new API via patches can amount to feature development, so waiting for upstream may be preferable. Small compatibility fixes may still be taken with a warning, and ports of discontinued projects stay while still usable. vcpkg isn't a maintainer of last resort.
- **Check:** Archived upstreams with high port-version counts; patches touching product code; ports holding back updates of dependencies such as ffmpeg or boost; ports failing or skipped on every official CI triplet, including ci.baseline or `"supports"` changes that leave a port untested everywhere; upstream activity or end-of-life status of failing dependents; PR descriptions listing failing dependents, and whether they plan a fix or deindexing.
- **Severity:** medium · **Scope:** port-update
- **Sources:** [Maintainer guide: Packaged components should be stable and actively maintained](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#packaged-projects-should-be-stable-and-actively-maintained); [Maintainer guide: Ports must be tested in at least one official triplet](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-be-tested-in-at-least-one-official-triplet); [Maintainer guide: Notify upstream owners for upstream-relevant patches](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#notify-upstream-owners-for-upstream-relevant-patches); PRs: [#51307](https://github.com/microsoft/vcpkg/pull/51307#pullrequestreview-4149833182), [#47117](https://github.com/microsoft/vcpkg/pull/47117#discussion_r2320122764), [#42678](https://github.com/microsoft/vcpkg/pull/42678#issuecomment-2596234463)

## VER: Versioning and version database

### VER-PVER: Incorrect "port-version" for the PR's change

- **Rule:** The violation is a `"port-version"` that doesn't match the PR's change: raised by more than one while the upstream version is unchanged (for example, once per commit, although PRs are squash-merged), kept non-zero after the version changed instead of being reset by removing it, present in a new port, or bumped for a change confined to `scripts/`, which needs none. Each version maps to one immutable git tree that users and binary caches rely on, so skipped, stale, or needless port-versions leave a misleading version history.
- **Check:** Compare each changed `vcpkg.json` with master: `"port-version"` more than one above master's for the same version; a changed version that keeps a non-zero `"port-version"`; any `"port-version"` in a new port; ports whose only change is a `"port-version"` bump while the PR's functional change is under `scripts/`.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Update the port-version field](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#update-the-port-version-field-in-the-manifest-file-of-any-modified-ports); [Versioning reference: port-version](https://learn.microsoft.com/vcpkg/users/versioning#port-version); [PR review checklist: c000002](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000002); PRs: [#44449](https://github.com/microsoft/vcpkg/pull/44449#issuecomment-2732174606), [#34909](https://github.com/microsoft/vcpkg/pull/34909#issuecomment-1899539314)

### VER-XADD: versions/ entries not generated by x-add-version for the final port

- **Rule:** The violation is a modified port whose `versions/baseline.json` or `versions/<x>-/<port>.json` entry is missing or wasn't produced by `vcpkg x-add-version <port>` (or `--all`) on the final, committed port directory without stray untracked files: hand-edited or hand-merged files, entries not refreshed with `--overwrite-version` after later review changes, or, after merge conflicts, entries not regenerated from master's `versions/` with a version above any version master published meanwhile. Such entries record git trees that don't match the port after the squash merge, so installs that resolve through the version database fail or get other contents.
- **Check:** Port changes without matching `versions/` updates; a new port missing either file; hand-edited git-trees or JSON; after conflict resolution, a `"port-version"` lower than master's or not bumped above a version master published meanwhile, or existing entries edited or overwritten. Compare git-trees with `git rev-parse HEAD:ports/<port>`. Evidence: the PR workflow's version database diff, CI "Validate version files" errors "git tree ... does not match the port directory", and x-add-version's "checked-in files for <port> have changed but the version was not updated".
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Update the version files](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#update-the-version-files-in-versions-of-any-modified-ports); [x-add-version: --overwrite-version](https://learn.microsoft.com/vcpkg/commands/add-version#--overwrite-version); [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); PRs: [#51237](https://github.com/microsoft/vcpkg/pull/51237#pullrequestreview-4367532908), [#37157](https://github.com/microsoft/vcpkg/pull/37157#pullrequestreview-1926177645), [#24563](https://github.com/microsoft/vcpkg/pull/24563#discussion_r866228503), [#33124](https://github.com/microsoft/vcpkg/pull/33124#issuecomment-1693791760)

### VER-ENTR: Wrong number of new version entries, or published entries altered

- **Rule:** The violation is a modified `versions/<x>-/<port>.json` that doesn't gain exactly one new entry describing the PR's final state (PRs are squash-merged, so intermediate versions would never exist), a change to entries already on master (a changed version or git-tree, deleted entries, or inserted versions vcpkg never published), or `baseline.json` or `versions/` changes for ports the PR doesn't modify. Published entries are immutable; a published mistake is corrected with a new `"port-version"`. Extra entries reference git trees that aren't on master after the squash merge, and altered or deleted entries change or break what users' baselines and overrides install.
- **Check:** A versions-file diff that adds more than one object or edits or removes existing ones; `baseline.json` or `versions/` hunks for ports unchanged under `ports/`. Evidence: the PR workflow's "PRs must add only one version, and must not modify any published versions." or its version database diff dropping extra entries and restoring published ones.
- **Severity:** high · **Scope:** versions
- **Sources:** [Maintainer guide: Update the version files](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#update-the-version-files-in-versions-of-any-modified-ports); [Registries: Adding a new version](https://learn.microsoft.com/vcpkg/concepts/registries#git-add-version); [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); PRs: [#48922](https://github.com/microsoft/vcpkg/pull/48922#discussion_r2628616654), [#49397](https://github.com/microsoft/vcpkg/pull/49397#pullrequestreview-3748120825)

### VER-MTCH: Declared version that doesn't match the upstream content built

- **Rule:** The violation is a declared version that isn't exactly the upstream release the port builds on every triplet: REF or URL not at that release's tag, the release's changed components not built, a number upstream never published (0.0.1 for release 0.06), or changed content under an unchanged version, such as REF or SHA512 moved with only a `"port-version"` bump, a host or archive-type switch with differing content, or a new SHA512 accepted without diffing old and new sources. For a re-tagged release, or a tag sharing a branch's name, REF is pinned to the release's full commit with the comment SRC-HCV requires, and upstream is asked to publish new tags. Users and constraints rely on version X meaning upstream's X; an uninvestigated hash change can hide tampered sources.
- **Check:** Compare the version with REF, tags, release URLs, and any per-platform REF/URL/SHA512 branches. Flag REF moved past the tag with only `"port-version"` bumped, versions absent upstream, diffs that change only SHA512 or URLS/REPO, CI "unexpected hash" errors for tag archives, branches named like release tags, and installed ConfigVersion or `.pc` versions that reveal a different release; diff the extracted old and new archives. When sources changed, install from source with binary caching disabled (`--binarysource=clear`) on representative triplets so a cache hit can't hide the changed download.
- **Severity:** security · **Scope:** all
- **Sources:** [Maintainer guide: Follow common conventions for the version field](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#follow-common-conventions-for-the-version-field); [Versioning reference: port-version](https://learn.microsoft.com/vcpkg/users/versioning#port-version); [vcpkg_from_github: REF](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_from_github#ref); [PR review checklist c000005](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000005); PRs: [#53209](https://github.com/microsoft/vcpkg/pull/53209#pullrequestreview-4858429395), [#41420](https://github.com/microsoft/vcpkg/pull/41420#issuecomment-2400694824), [#54674](https://github.com/microsoft/vcpkg/pull/54674#discussion_r4385732898), [#35898](https://github.com/microsoft/vcpkg/pull/35898#issuecomment-1911529113)

### VER-SCHM: Version numbered other than the component's releases, or its scheme switched

- **Rule:** The violation is a port numbered other than the way the packaged component itself releases, for example by a specification it implements, an SDK that bundles it, or a separate build repository, or an update that changes the version scheme or numbering basis although upstream's convention didn't change. vcpkg never compares versions across schemes, so a switch breaks users' `version>=` constraints and baselines. Moving off `"version-string"` to an orderable scheme is welcome, not a violation.
- **Check:** `vcpkg.json` diffs that rename the version key (e.g., `"version"` to `"version-date"` or `"version-string"`) or change the numbering basis; compare with upstream tags and `https://repology.org/project/<name>/versions`, which shows how other distributions number the component.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Follow common conventions for the version field](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#follow-common-conventions-for-the-version-field); [Versioning troubleshooting: Version scheme conflict](https://learn.microsoft.com/vcpkg/users/versioning-troubleshooting#version-scheme-conflict); [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); PRs: [#49228](https://github.com/microsoft/vcpkg/pull/49228#discussion_r2670086426), [#36111](https://github.com/microsoft/vcpkg/pull/36111#issuecomment-1888495007)

### VER-VSTR: Numeric release declared with "version-string"

- **Rule:** The violation is a dot-separated numeric release (2.14, 0.168.7, or zero-padded 25.05.01) declared with `"version-string"` instead of `"version"` with leading zeros dropped (25.05.01 becomes 25.5.1) and the padded form rebuilt from `${VERSION}` where tags or URLs need it. `"version-string"` can't be ordered, so `version>=` degrades to an exact match and forces users into overrides; it is reserved for versions no orderable scheme can express (e.g., 0.1.2c).
- **Check:** `"version-string"` values matching `^\d+(\.\d+)*$` or with zero-padded numeric parts; the x-add-version message `Use the version scheme "version" instead of "version-string"`, which the PR workflow reports only as a warning.
- **Severity:** medium · **Scope:** all
- **Sources:** [Versioning reference: Version schemes](https://learn.microsoft.com/vcpkg/users/versioning#version-schemes); [Versioning reference: version](https://learn.microsoft.com/vcpkg/users/versioning#version); PRs: [#37563](https://github.com/microsoft/vcpkg/pull/37563#issuecomment-2026170317), [#49228](https://github.com/microsoft/vcpkg/pull/49228#discussion_r2659519635)

### VER-INVT: Invented numbers or date strings for a project without releases

- **Rule:** The violation is a live-at-HEAD project without versioned releases declared with anything but `"version-date"` holding the YYYY-MM-DD date of the packaged commit, such as invented numbers like 0.0.0 or a date in `"version-string"`. `"version-date"` is the scheme meant for unreleased projects, and invented numbers mislead users.
- **Check:** `"version": "0.0.0"` or numbers absent from upstream tags combined with a commit-hash REF; `"version-string"` holding a date; a `"version-date"` that differs from the packaged commit's date.
- **Severity:** medium · **Scope:** all
- **Sources:** [Versioning reference: version-date](https://learn.microsoft.com/vcpkg/users/versioning#version-date); [vcpkg.json: version](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#version); PRs: [#29714](https://github.com/microsoft/vcpkg/pull/29714#discussion_r1111538627), [#43036](https://github.com/microsoft/vcpkg/pull/43036#issuecomment-2628812626)

### VER-SNAP: Unreleased upstream commits packaged instead of a release

- **Rule:** The violation is a port that packages unreleased changes while upstream publishes tagged releases: REF moved to newer commits, or a switch to `"version-date"` (or `vcpkg_from_git`), to pick up unreleased changes, which may not be production ready and have broken users. Required fixes, including the contributor's own merged upstream fixes, belong in backported patches (preferably downloaded from the upstream commit), not in imported unreleased interface changes such as new CMake namespaces, together with a request that upstream tag a release. Exceptions need fixes every user needs and, ideally, upstream agreement.
- **Check:** REF set to a commit SHA that no release tag points to, or `"version"` switched to `"version-date"`, while upstream publishes tags; justifications like "need latest master"; repology showing other distributions on the last release. A REF pinned to a release's own commit with the comment SRC-HCV requires is not a violation.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Follow common conventions for the version field](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#follow-common-conventions-for-the-version-field); PRs: [#38161](https://github.com/microsoft/vcpkg/pull/38161#issuecomment-2166826988), [#34523](https://github.com/microsoft/vcpkg/pull/34523#issuecomment-1767241153)

### VER-SORT: New version that doesn't sort above published ones

- **Rule:** The violation is a new version that doesn't sort above every published version of the port under its scheme's ordering, for example after upstream renumbering (2017-9 to 2.2.0) or because of suffixes: "-" marks a pre-release, so 3.2-6e300997 sorts before 3.2 and semver ranks 2.0.0-rc9 above 2.0.0-rc13, while "+build" metadata and commit hashes give no ordering. Maintainer-approved snapshots use a pre-release of the next version (e.g., 3.4.1-0.20250425). Baselines and `version>=` assume monotonic order, so a lower-sorting version makes resolution select the wrong release.
- **Check:** Compare old and new strings with the scheme's ordering rules; flag decreases, a "-" suffix on an already-published base version, "+" metadata, and hex commit IDs in version strings.
- **Severity:** high · **Scope:** port-update
- **Sources:** [Versioning reference: Version schemes](https://learn.microsoft.com/vcpkg/users/versioning#version-schemes); PRs: [#37563](https://github.com/microsoft/vcpkg/pull/37563#discussion_r1536452701), [#30196](https://github.com/microsoft/vcpkg/pull/30196#discussion_r1187983895)

### VER-DEPV: Dependency versions the change needs pinned, vendored, or left un-updated

- **Rule:** The violation is a change that needs dependency versions the current baseline doesn't provide, such as new APIs or companion ports that must match (volk and vulkan-headers, protobuf and grpc, spirv-headers and spirv-tools, Qt or Boost module sets), while the PR pins them (`"overrides"`, baselines, or `vcpkg-configuration.json`, which work only in top-level projects, or upper bounds, which don't exist), vendors or falls back to a bundled newer copy, or leaves them un-updated. Required updates, moving coupled families together to upstream-compatible versions, go in the same PR unless another open PR already provides them ("Depends on #N", PR-PREQ). Claims that a bundled newer version is required need concrete evidence. vcpkg builds one baseline graph, so incompatible pairs fail everywhere. Broken dependents are CI-DEPS's.
- **Check:** Compare upstream minimum dependency versions with `versions/baseline.json`; look for configure logs rejecting the vcpkg package or using a bundled copy, CI compile errors on all triplets about missing dependency functions or types, `"overrides"` or pinning proposals in port manifests or PR text, patches forcing mismatched family versions, and SDK components updated while paired headers or core ports stay older.
- **Severity:** high · **Scope:** port-update
- **Sources:** [Maintainer guide: Version constraints in ports](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#version-constraints-in-ports); [Maintainer guide: Make separate pull requests per port](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#make-separate-pull-requests-per-port); [vcpkg.json: overrides](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#overrides); PRs: [#46176](https://github.com/microsoft/vcpkg/pull/46176#issuecomment-3009769625), [#54052](https://github.com/microsoft/vcpkg/pull/54052#pullrequestreview-5297935553), [#54708](https://github.com/microsoft/vcpkg/pull/54708#pullrequestreview-5705597191)

### VER-MINV: "version>=" value other than the first suitable published version

- **Rule:** The violation is a `version>=` value that doesn't exactly match the first entry in the dependency's `versions/<x>-/<dep>.json` that satisfies the requirement, for example a later version than upstream needs or an earlier one that doesn't satisfy it. The exact match determines the scheme and the scheme determines what `>=` means; vcpkg interprets only versions recorded in the database. A required dependency update goes in the same PR unless another open PR already provides it ("Depends on #N", PR-PREQ), and the constraint then names the version that update records.
- **Check:** Compare each constraint with the dependency's versions file and with the version a same-PR or prerequisite-PR update records. `vcpkg x-ci-verify-versions` (CI's "Validate version files" step) reports values missing from the database: "All versions must exist in the version database to be interpreted by vcpkg."
- **Severity:** medium · **Scope:** all
- **Sources:** [Versioning troubleshooting: Non-existent version](https://learn.microsoft.com/vcpkg/users/versioning-troubleshooting#non-existent-version); PRs: [#54492](https://github.com/microsoft/vcpkg/pull/54492#issuecomment-6321513903), [#54534](https://github.com/microsoft/vcpkg/pull/54534#issuecomment-6330883539)

### VER-RMVD: Removed or renamed port with stale CI entries, a needless stub, or no old-name pointer

- **Rule:** The violation is a deindexed or renamed port whose `scripts/ci.baseline.txt` or `scripts/ci.feature.baseline.txt` entries remain, a rename whose new port's description doesn't mention the old name, or a stub depending on the new port that no dependents or transition period need. Without the old name in the description, `vcpkg search <old-name>` doesn't find the replacement, and leftover entries and stubs mislead maintainers. Dependents still naming the old port are CI-DEPS's.
- **Check:** For each deleted `ports/<name>`, grep both CI baseline files for `<name>`; check that a renamed port's `"description"` mentions the old name; flag stub ports that only depend on the new port without dependents or a stated transition need.
- **Severity:** low · **Scope:** versions
- **Sources:** [Registries concepts](https://learn.microsoft.com/vcpkg/concepts/registries); PRs: [#38346](https://github.com/microsoft/vcpkg/pull/38346#issuecomment-2078276157), [#22012](https://github.com/microsoft/vcpkg/pull/22012#issuecomment-1317377730)

### VER-SER: Port moved off upstream's current release series or held back for dropped platforms

- **Rule:** The violation is a port update that moves to a preview or development series instead of the release series upstream designates as current, or a PR that refuses the current major, or keeps an older line alive with backports, only to preserve platforms upstream dropped or APIs it broke, instead of updating and adjusting `"supports"` and dependents. vcpkg promises no source compatibility across updates: users who need an older version pin it with overrides or overlay ports, and legacy or versioned copies of the port are NEW-COPY's. A newer upstream release existing is not by itself a violation.
- **Check:** Updates moving a port to a preview or development series; PRs refusing an upstream major, or keeping old versions alive, only to preserve platforms upstream dropped or APIs it broke.
- **Severity:** medium · **Scope:** port-update
- **Sources:** PRs: [#34316](https://github.com/microsoft/vcpkg/pull/34316#issuecomment-1756531786), [#32432](https://github.com/microsoft/vcpkg/pull/32432#issuecomment-1636472330)

### VER-CNST: "version>=" without a hard upstream requirement

- **Rule:** The violation is a `version>=` in a port's dependencies that neither upstream's build hard-requires (e.g., `find_package(xchange 1.3 REQUIRED)`) nor a suite whose versions must match (Boost, Qt) needs, such as one added for parity. Constraints are minimums only, CI tests only the latest versions, and unneeded constraints hinder the ports' independent evolution.
- **Check:** New `version>=` entries in `ports/*/vcpkg.json`; ask for the upstream requirement that justifies each one.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Version constraints in ports](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#version-constraints-in-ports); PRs: [#49463](https://github.com/microsoft/vcpkg/pull/49463#discussion_r2700026667), [#39886](https://github.com/microsoft/vcpkg/pull/39886#discussion_r1694225128)

### VER-SEMV: "version-semver" without an upstream SemVer commitment

- **Rule:** The violation is a `"version-semver"` declaration for a project whose upstream doesn't document that it follows Semantic Versioning; `"version"` also accepts semver-like strings. The semver scheme asserts strict SemVer precedence and compatibility that the project may not honor.
- **Check:** New or changed `"version-semver"` in `vcpkg.json`; look for an explicit SemVer statement in upstream's README or documentation.
- **Severity:** medium · **Scope:** all
- **Sources:** [Versioning reference: version-semver](https://learn.microsoft.com/vcpkg/users/versioning#version-semver); PRs: [#28668](https://github.com/microsoft/vcpkg/pull/28668#pullrequestreview-1278364505), [#29027](https://github.com/microsoft/vcpkg/pull/29027#discussion_r1073188502)

### VER-TEST: Version database entries for test ports

- **Rule:** The violation is a `versions/<x>-/<port>.json` file or `versions/baseline.json` key for a port that lives under `scripts/test_ports` (for example `vcpkg-ci-*` ports). Test ports are overlay ports outside the registry and need no `x-add-version` run; entries for them put CI-only ports into the version database that users' baselines resolve through.
- **Check:** New `versions/` files or `baseline.json` keys for ports under `scripts/test_ports`. Evidence: the PR workflow's version database diff removing them, because it regenerates `versions/` only for ports under `ports/`.
- **Severity:** medium · **Scope:** versions
- **Sources:** PRs: [#39285](https://github.com/microsoft/vcpkg/pull/39285#issuecomment-2167708488)

## MAN: Manifest (vcpkg.json)

### MAN-JSON: Missing, misnamed, or malformed vcpkg.json, or an added CONTROL file

- **Rule:** The violation is a port directory `ports/<name>/` without a valid JSON manifest named exactly `vcpkg.json` beside its `portfile.cmake` (missing, misnamed, malformed, or placed in a nested or wrong folder), or a CONTROL file added to a port. vcpkg can't load a port whose manifest is missing, misplaced, or malformed, or that has both `vcpkg.json` and CONTROL, so the port is unusable and CI may never build or validate it. CONTROL is the legacy format that new ports must not use.
- **Check:** Confirm `ports/<name>/vcpkg.json` exists and parses, no CONTROL file is added, and no port files sit in nested or wrong folders (e.g., `ports/vcpkg.json`); check that CI logs show the port was actually built. Evidence: "<port> port manifest missing (no vcpkg.json or CONTROL file)", "Found both a manifest and CONTROL files; please rename one or the other", and the PR workflow's manifest formatting diff, whose `format-manifest --convert-control` converts CONTROL files.
- **Severity:** high · **Scope:** all
- **Sources:** [PR review checklist c000013](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000013); [Maintainer guide: Manifests](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#manifests); PRs: [#30742](https://github.com/microsoft/vcpkg/pull/30742#issuecomment-1509593715), [#51232](https://github.com/microsoft/vcpkg/pull/51232#issuecomment-4286416066)

### MAN-PEXP: Platform expression with unknown terms or listing every platform

- **Rule:** The violation is a `"supports"` or `"platform"` expression that uses terms other than vcpkg's platform identifiers (windows, linux, osx, uwp, mingw, android, static, staticcrt, x64, arm, native, ...) combined with `!`, `&`, `|`, and parentheses, such as an invented term like spirv, or that enumerates every platform instead of omitting the field for a port or dependency that applies everywhere. vcpkg evaluates an unknown term as false with only a warning, so the expression silently means something else.
- **Check:** Terms in `"supports"` or `"platform"` that aren't vcpkg identifiers, and the warning `Unrecognized identifer name <term>. Add to override list in triplet file.` in install or CI logs; expressions that list every platform instead of omitting the field.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg.json reference: Platform expression](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#platform-expression); PRs: [#25142](https://github.com/microsoft/vcpkg/pull/25142#issuecomment-1151674990), [#28828](https://github.com/microsoft/vcpkg/pull/28828#discussion_r1065431469)

### MAN-DFPL: Default feature not platform-qualified where it doesn't build

- **Rule:** The violation is a default feature that can't build on every platform the port supports but appears in `"default-features"` without a `"platform"` qualifier (e.g., `{"name": "pe", "platform": "windows"}`), a default feature that doesn't work wherever it is enabled by default, or the obsolete "platform-default-features" pseudo-feature workaround. Unqualified defaults make the port uninstallable and untestable on those platforms.
- **Check:** Plain-string `"default-features"` entries naming features that have their own `"supports"` or platform-limited dependencies, features named platform-default-features, and ci.feature.baseline.txt entries marking a default feature as failing.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg.json reference: default-features](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#default-features); PRs: [#53727](https://github.com/microsoft/vcpkg/pull/53727#issuecomment-5607882912), [#28862](https://github.com/microsoft/vcpkg/pull/28862#discussion_r1069059126)

### MAN-NODF: Dependency on a port with default features without "default-features": false

- **Rule:** The violation is a dependency, on a port that defines default features, written without `"default-features": false` and a list of every feature actually needed, or one that omits a needed feature and so builds only while the dependency's defaults are enabled. A plain dependency means dep[default] and forces those defaults on all consumers.
- **Check:** Dependencies written as plain strings, or objects with `"features"` but no `"default-features": false`, on ports that declare default features (gtk3, libjpeg-turbo, qtbase); compare required components (`find_package` COMPONENTS, Qt modules) with the declared features and build with those dependencies at [core] plus the listed features.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg.json reference: dependency default-features](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#dependency-default-features); [vcpkg.json reference: default-features](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#default-features); PRs: [#49620](https://github.com/microsoft/vcpkg/pull/49620#issuecomment-3801337103), [#52561](https://github.com/microsoft/vcpkg/pull/52561#pullrequestreview-5594506771)

### MAN-HOME: Missing, non-https, stale, or unrelated homepage

- **Rule:** The violation is a port without a `"homepage"` URI (at least the source repository), including a deleted existing one, or a homepage that doesn't point over https to the project's current official location consistent with where the portfile downloads sources: one copied from another port, an http:// link, or a page not updated after upstream moved (for example, to Codeberg). The homepage is how users find the upstream project behind the port.
- **Check:** Missing `"homepage"`; http:// links or archived or moved pages; a homepage unrelated to the `vcpkg_from_*` REPO/URL; homepage or description identical to a sibling port's; hunks removing `"homepage"`.
- **Severity:** low · **Scope:** all
- **Sources:** [vcpkg.json reference: homepage](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#homepage); PRs: [#55151](https://github.com/microsoft/vcpkg/pull/55151#issuecomment-6996586642), [#51956](https://github.com/microsoft/vcpkg/pull/51956#discussion_r3307443713)

### MAN-DESC: Missing, non-English, verbose, or imprecise port or feature description

- **Rule:** The violation is a port without a non-empty English `"description"` of one or a few sentences, a feature whose description is empty or a placeholder, a deleted existing description, marketing text or detail that belongs in `"homepage"` or `"documentation"`, or a feature description that doesn't state exactly what the feature does ("Use SDL3 backend.") or understates API-changing effects. Upstream's own summary is preferred, and automatic translations are fine. Descriptions drive `vcpkg search` and listings, which show them in a terminal.
- **Check:** New ports or features with a missing, empty, placeholder, or non-English `"description"`; hunks that delete one; multi-paragraph or promotional descriptions; vague or misleading feature descriptions such as "Enable wide character support" for a switch that replaces the char API.
- **Severity:** medium · **Scope:** all
- **Sources:** [PR review checklist c000003](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000003); [vcpkg.json reference: feature description](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#feature-description); PRs: [#36909](https://github.com/microsoft/vcpkg/pull/36909#discussion_r1503832474), [#22975](https://github.com/microsoft/vcpkg/pull/22975#discussion_r800497404), [#42480](https://github.com/microsoft/vcpkg/pull/42480#discussion_r1870923797)

### MAN-SUPP: Redundant or non-minimal supports expression

- **Rule:** The violation is a feature-level `"supports"` that repeats port-level exclusions, or an expression that spells out subsets: windows already covers uwp, xbox, and mingw, so "!windows & !uwp & !xbox" is written "!windows", or "!windows | mingw" when only MSVC-style Windows is unsupported. Redundant terms make expressions harder to review and maintain.
- **Check:** Feature `"supports"` terms duplicating top-level exclusions, and !uwp or !xbox next to !windows.
- **Severity:** low · **Scope:** all
- **Sources:** [vcpkg.json reference: Platform expression](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#platform-expression); PRs: [#51301](https://github.com/microsoft/vcpkg/pull/51301#discussion_r3171518947), [#33246](https://github.com/microsoft/vcpkg/pull/33246#issuecomment-1706367521)

## SRC: Source acquisition

### SRC-BTDL: Build-time download left enabled in upstream's build

- **Rule:** The violation is an upstream configure or build step that fetches content and isn't disabled or patched out: FetchContent, CPM, ExternalProject, git clone, `file(DOWNLOAD)`, NuGet restore, npm, cargo, or "latest release" queries. Dropping an existing patch that suppresses such a fetch is also a violation. Build-time downloads bypass vcpkg's hash verification and asset caching, fail offline, and make results irreproducible.
- **Check:** Grep upstream build files and patches for `FetchContent_Declare`, `CPMAddPackage`, `ExternalProject_Add`, `file(DOWNLOAD`, `git clone` or `git submodule update`, and `nuget restore`; look for downloads or "could not find git for clone" in configure and build logs, and for deleted download-suppressing patches.
- **Severity:** security · **Scope:** all
- **Sources:** [Troubleshoot: FetchContent dependency is not found](https://learn.microsoft.com/vcpkg/troubleshoot/build-failures#fetchcontent-dependency-is-not-found-during-build-process); [vcpkg_download_distfile](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_download_distfile); PRs: [#51368](https://github.com/microsoft/vcpkg/pull/51368#pullrequestreview-4194939426), [#38368](https://github.com/microsoft/vcpkg/pull/38368#discussion_r1764370390)

### SRC-UNOF: Sources downloaded from an unofficial location

- **Rule:** The violation is a source download from anywhere other than the project's authoritative location (its official repository, release site, or an upstream-designated mirror), including a location upstream has moved away from: unofficial mirrors (github.com/mirror), third-party rehosts, servers not meant for mass automated downloads (snapshot.debian.org), and login- or registration-walled downloads. vcpkg doesn't rehost content, and a SHA512 prevents later tampering but neither establishes provenance nor grants redistribution rights.
- **Check:** Compare REPO and URLS hosts with the homepage's official download links and the project's Repology entry; flag personal `*-Mirror` repositories, "thirdparty" path segments, organizations upstream doesn't own, distro snapshot hosts, archived repositories that point to a new home, and URLs that require login or EULA acceptance.
- **Severity:** security · **Scope:** all
- **Sources:** [PR review checklist c000008](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000008); PRs: [#25953](https://github.com/microsoft/vcpkg/pull/25953#issuecomment-1195753982), [#38161](https://github.com/microsoft/vcpkg/pull/38161#issuecomment-2073137818)

### SRC-PIN: REF or download URL not pinned to immutable content

- **Rule:** The violation is a REF that isn't one of upstream's tags or a full commit in REPO, such as a branch, or another download (patches, data) whose URL isn't pinned to a tag, commit, or release with unchanging bytes: "latest" links, on-the-fly archives or diffs, FTP where HTTPS exists, package-manager self-updates, or `VCPKG_USE_HEAD_VERSION` in a portfile. An unedited port must rebuild identically; mutable content later fails the SHA512 check or, where no hash applies, changes what users build.
- **Check:** Flag REF `master`, `main`, or `develop`; URLS containing `/refs/heads/`, `/master/`, `/main/`, `/HEAD/`, `latest`, or `ftp://`; `VCPKG_USE_HEAD_VERSION` in portfiles. Open `https://github.com/<REPO>/tree/<REF>` to confirm REF exists in REPO; a 404 download error, or a banner saying the commit may belong to a fork outside of the repository, means it doesn't.
- **Severity:** security · **Scope:** all
- **Sources:** [vcpkg_from_github: REF](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_from_github#ref); [PR review checklist c000005](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000005); PRs: [#47310](https://github.com/microsoft/vcpkg/pull/47310#discussion_r2345900441), [#52994](https://github.com/microsoft/vcpkg/pull/52994#pullrequestreview-4748204379)

### SRC-SHA: Download changed without updating its SHA512

- **Rule:** The violation is a version, REF, or URL change that alters downloaded content without updating the matching SHA512 in the same change. Asset caches are keyed on SHA512, so a stale hash fails fresh builds or makes CI quietly build and test the old source.
- **Check:** Diffs that change `"version"`, REF, or URLS but leave SHA512 untouched; "Expected hash ... Actual hash" or all-zero SHA512 failures; CI logs that still build the old source tree. The correct hash comes from setting SHA512 to 0 and copying the actual hash from the error.
- **Severity:** high · **Scope:** port-update
- **Sources:** [vcpkg_from_github: SHA512](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_from_github#sha512); [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); PRs: [#53603](https://github.com/microsoft/vcpkg/pull/53603#issuecomment-5456453004), [#42983](https://github.com/microsoft/vcpkg/pull/42983#issuecomment-3423324672)

### SRC-RAW: Download outside vcpkg's hash-checked helpers

- **Rule:** The violation is a download in a portfile or helper script that doesn't use `vcpkg_from_*` or `vcpkg_download_distfile` with a SHA512: CMake's `file(DOWNLOAD)`, sources taken from environment variables or local paths, or hand-written download steps. Only these helpers provide asset caching and hash verification, so other downloads are unverified and can't be served from an asset cache. Extracting additional archives is PF-DEPR's.
- **Check:** Grep `portfile.cmake` and helper scripts such as `vcpkg-port-config.cmake` for `file(DOWNLOAD`, `SKIP_SHA512`, `$ENV{...}` or local source paths, and download commands run through `execute_process`.
- **Severity:** security · **Scope:** all
- **Sources:** [vcpkg_download_distfile](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_download_distfile); PRs: [#47310](https://github.com/microsoft/vcpkg/pull/47310#pullrequestreview-3214704030), [#40587](https://github.com/microsoft/vcpkg/pull/40587#discussion_r1732436883)

### SRC-HEX: Abbreviated commit REF or uppercase hexadecimal digits

- **Rule:** The violation is a commit REF that isn't the full 40-character commit ID (an abbreviated hash), or a SHA512 value or hexadecimal REF containing uppercase digits. An abbreviated hash may stop identifying one stable commit unambiguously, and tooling built on vcpkg may compare hex strings case-sensitively.
- **Check:** REF values of 7–39 hex characters, and uppercase hex digits in SHA512 or REF arguments of `vcpkg_from_*` and `vcpkg_download_distfile` calls.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Use lowercase for hexadecimal digits strings](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#use-lowercase-for-hexadecimal-digits-strings); [vcpkg_from_github: REF](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_from_github#ref); PRs: [#38535](https://github.com/microsoft/vcpkg/pull/38535#discussion_r1598744620)

### SRC-FROM: Forge source fetched without its vcpkg_from_* helper or HEAD_REF

- **Rule:** The violation is a source on GitHub, GitLab, or Bitbucket fetched with `vcpkg_from_git` or with `vcpkg_download_distfile` of the forge archive instead of the matching `vcpkg_from_*` helper with REF, SHA512, and HEAD_REF, or a `vcpkg_from_github`, `vcpkg_from_gitlab`, or `vcpkg_from_bitbucket` call without HEAD_REF. Archive downloads are SHA512-verified and asset-cacheable while `vcpkg_from_git` output can't be asset cached, and HEAD_REF keeps `--head` builds working.
- **Check:** `vcpkg_from_git` with github.com or GitLab URLs; `vcpkg_download_distfile` of `github.com/<owner>/<repo>/archive/...` plus manual extraction; `vcpkg_from_github`, `vcpkg_from_gitlab`, or `vcpkg_from_bitbucket` calls without HEAD_REF.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg_from_git](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_from_git); [vcpkg_from_github: HEAD_REF](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_from_github#head_ref); PRs: [#53603](https://github.com/microsoft/vcpkg/pull/53603#issuecomment-5456453004), [#38161](https://github.com/microsoft/vcpkg/pull/38161#issuecomment-2073137818)

### SRC-FNAM: Downloaded file with a generic FILENAME

- **Rule:** The violation is a `vcpkg_download_distfile` FILENAME that isn't attributable to the port and ideally its version, such as `LICENSE` or `v1.0.tar.gz` instead of `<port>-LICENSE`. All ports share one downloads directory, so generic names collide.
- **Check:** FILENAME values such as `LICENSE`, `COPYING`, generic patch names, or bare version archives that lack the port name.
- **Severity:** low · **Scope:** all
- **Sources:** [vcpkg_download_distfile: FILENAME](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_download_distfile#filename); PRs: [#47310](https://github.com/microsoft/vcpkg/pull/47310#discussion_r2361529179)

### SRC-TAR: Forge tag archive used although upstream's release tarball ships the generated files

- **Rule:** The violation is a port that downloads a forge tag archive and regenerates files at build time (autoreconf or other generators, plus the tool dependencies they need) although upstream publishes official release tarballs containing those generated files, such as configure scripts or generated sources. Tarballs and tag archives can differ in content, so the port may not build what upstream released. Projects that publish no tarballs are not affected.
- **Check:** Portfiles that run autoreconf or code generators, or add tool dependencies, only because the GitHub snapshot lacks files that upstream's dist tarball includes.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#45785](https://github.com/microsoft/vcpkg/pull/45785#issuecomment-2968342906), [#22201](https://github.com/microsoft/vcpkg/pull/22201#discussion_r869908992)

### SRC-HCV: Version hard-coded instead of derived from ${VERSION}, or REF deviating without a comment

- **Rule:** The violation is version data not derived from the manifest's `${VERSION}`: literal versions or duplicate version variables in REF, URLs, FILENAME, or embedded version strings, or per-update tables and hand-edited files repeating them, instead of `REF "v${VERSION}"` and other formats derived from it. Each copy is one more place an update must touch besides the version and SHA512. A REF that deviates from the version without a comment saying why and when to restore it is also a violation, for example a prerelease with needed fixes or the commit of a re-tagged release (VER-MTCH). Upstream-generated Azure SDK ports are an accepted exception.
- **Check:** Literal version numbers in REF, URLS, or FILENAME, and port files containing the literal current version; `set(<NAME>_VERSION ...)` duplicating `vcpkg.json`; REF literals that don't match the manifest version and lack an explaining comment.
- **Severity:** low · **Scope:** all
- **Sources:** [Update an existing port: Update the source reference](https://learn.microsoft.com/vcpkg/produce/update-package-version#update-the-source-reference); [Get started with packaging](https://learn.microsoft.com/vcpkg/get_started/get-started-packaging); [PR review checklist c000005](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000005); PRs: [#41150](https://github.com/microsoft/vcpkg/pull/41150#issuecomment-2384697944), [#27593](https://github.com/microsoft/vcpkg/pull/27593#discussion_r1012555130)

### SRC-FSRC: Feature built from sources other than the port's pinned revision

- **Rule:** The violation is a feature that doesn't build from the port's pinned REF and SHA512: it fetches sources without a REF, which forces `--head`, or pins a different, older revision. Selecting the feature then fails without `--head` or moves users to other code.
- **Check:** Feature-conditional `vcpkg_from_*` calls with their own REF or no REF; the error "Package does not specify REF. It must be built using --head."; feature sources older than the port's version.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#27731](https://github.com/microsoft/vcpkg/pull/27731#issuecomment-1311165494), [#29046](https://github.com/microsoft/vcpkg/pull/29046#issuecomment-1406931721)

## PAT: Patches

### PAT-UPST: Upstream-relevant patch not submitted upstream or not linked

- **Rule:** The violation is a patch that could be useful upstream (bug, compiler, platform, build-system, or export fixes) but wasn't reported upstream as a PR, issue, or mailing-list post, or a patch whose upstream submission or origin (PR, issue, or commit) isn't linked both in the PR and in a comment beside its PATCHES entry. Purely vcpkg-specific changes such as devendoring, install layout, or dependency wiring need no notification. Upstream owners are the final arbiters of their code: an unreported fix never gets their review, and without the link nobody can tell when an upstream release contains the fix and the patch can be dropped.
- **Check:** For each added or changed patch, classify hunks as generally useful or vcpkg-only, and look for an upstream PR, issue, or commit link in the PR description and next to the PATCHES entry in portfile.cmake. If it is missing, ask "Has this been submitted upstream?".
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Upstream notification and waiting periods](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#notify-upstream-owners-for-upstream-relevant-patches); [PR review checklist: c000007](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000007); PRs: [#47117](https://github.com/microsoft/vcpkg/pull/47117#discussion_r2309530245), [#54610](https://github.com/microsoft/vcpkg/pull/54610#issuecomment-6373693245)

### PAT-ACPT: Product-code fix patched in without upstream acceptance or the 30-day wait

- **Rule:** The violation is a product-code bug fix that upstream hasn't merged, shipped as a patch before upstream was notified and either accepted it or let about 30 days pass without objection (in new ports too), or shipped after upstream explicitly rejected it; users can carry a rejected change in an overlay port. High-confidence changes don't need the wait: backports of merged upstream commits, missing `#include`s, small obvious fixes such as initializing an uninitialized variable, build-system-only packaging fixes, and disabling tests or examples. Behavior changes follow PAT-FEAT. Upstream owners are the final arbiters; a fix they haven't reviewed may be wrong or diverge from their own fix.
- **Check:** Classify hunks as build-system or product logic (.c/.cpp/.h); product-logic hunks need an upstream merge or a submission at least 30 days old without objection. Read linked upstream threads for explicit rejections; a bug-tracker acknowledgement isn't acceptance of the patch.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Upstream notification and waiting periods](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#notify-upstream-owners-for-upstream-relevant-patches); [Maintainer guide: Patching](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#patching); PRs: [#52281](https://github.com/microsoft/vcpkg/pull/52281#discussion_r3400054989), [#49167](https://github.com/microsoft/vcpkg/pull/49167#issuecomment-3702866530)

### PAT-FEAT: Patch adds features or changes upstream behavior without upstream endorsement

- **Rule:** The violation is a patch or port-supplied build script that adds functionality, APIs, options, bindings, or claimed language-standard support, or changes upstream defaults, public APIs, or dependency structure (including removing a major dependency upstream doesn't make optional), without upstream endorsement. Silence, such as an unanswered upstream PR or 30 days without objection, isn't endorsement. Wiring an option that already exists in product code into the build isn't a violation. Patches exist for compatibility with compilers, platforms, libraries, and vcpkg's layout; vcpkg is a packager, not the owner, and such changes make its package behave differently from upstream's.
- **Check:** Patches adding source files, functions, options, or APIs without an upstream counterpart; hunks altering public headers, defaults, or dependency requirements; linked upstream threads that show no endorsement. Be wary of patches presented as improvements or justified by "upstream won't take it".
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Do not implement features in patches](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-implement-features-in-patches); [PR review checklist: c000007](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000007); [CONTRIBUTING: New package guidelines](https://github.com/microsoft/vcpkg/blob/master/CONTRIBUTING.md); PRs: [#27317](https://github.com/microsoft/vcpkg/pull/27317#discussion_r1002353357), [#44939](https://github.com/microsoft/vcpkg/pull/44939#pullrequestreview-2777054148)

### PAT-UPDT: Large patch for a problem a newer upstream release already fixes

- **Rule:** The violation is a large or growing patch set for a problem that a newer upstream release already fixes, carried instead of updating the port to that release. Size is judged in total; splitting a patch into more files doesn't make it smaller. The mere existence of a newer release isn't a violation. vcpkg prefers updating ports over patching outdated versions, because large patch sets must be maintained across updates and risk license entanglement with the vcpkg repository.
- **Check:** Diffstat of `ports/<port>/*.patch` and its growth per update; patches rewriting whole files or find modules; newer upstream releases or changelogs that already contain the patched fix.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Minimize patches](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#minimize-patches); [Maintainer guide: Patching](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#patching); PRs: [#42475](https://github.com/microsoft/vcpkg/pull/42475#issuecomment-2532852299), [#49864](https://github.com/microsoft/vcpkg/pull/49864#issuecomment-3874987421)

### PAT-PURP: Patch without a demonstrated need or stated purpose

- **Rule:** The violation is a patch that isn't needed to build or package the port, including "nice to have" hunks, or a patch without a stated purpose: no explanation in the PR or portfile, hunks whose non-obvious context is left unexplained, or a patch silencing individual warnings that doesn't name the warnings or errors it addresses. Disabling warnings-as-errors is a sufficient purpose by itself (BLD-WERR). Updaters must know what each patch fixes and when it can go, so patches whose need can't be demonstrated are dropped.
- **Check:** New PATCHES entries without a rationale in the PR or portfile; hunks with non-obvious context and no explanation; patches silencing warnings without naming them. When the need is unclear, rebuild without the patch or ask what fails without it.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Minimize patches](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#minimize-patches); PRs: [#35781](https://github.com/microsoft/vcpkg/pull/35781#pullrequestreview-2020143755), [#43496](https://github.com/microsoft/vcpkg/pull/43496#discussion_r1931671335)

### PAT-EXPL: Patch hunks maintainers can't explain or vouch for

- **Rule:** The violation is a patch hunk whose content maintainers can't vouch for: nobody can explain why it is the correct fix rather than just making the build pass, it doesn't work on every supported compiler without new warnings, or it is an AI-generated or copied change, an ABI or assembly edit, or a no-op that nobody can justify. Patching product code where a build-system workaround would do is also a violation; when no verifiable fix exists for a target, the port marks that target unsupported instead. vcpkg owns its patches' consequences, and an unverified fix can ship wrong behavior to every user.
- **Check:** ABI or assembly edits and AI-generated or copied hunks nobody can justify; no-op or never-compiled hunks; product-code edits where an option or build-file change would do. Look for new warnings or logic errors in patched code in MSVC, GCC, and Clang build logs.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Patching](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#patching); PRs: [#51439](https://github.com/microsoft/vcpkg/pull/51439#pullrequestreview-4201335281), [#27307](https://github.com/microsoft/vcpkg/pull/27307#discussion_r999945581)

### PAT-RFSH: Patch refresh that rewrites still-applying patches or loses hunks

- **Rule:** The violation is a port update that rewrites patches that still apply (offset-only refreshes, hunks moved between files), hand-edits the hunks of a failing patch instead of regenerating it with `git diff` in a git-initialized source tree, one patch at a time, or loses a needed hunk while refreshing, renaming, or merging patches. Unneeded refreshes bury the real changes in the diff, and lost hunks silently drop fixes users depend on.
- **Check:** Changed patches whose old version still applies to the new source (only patches failing with "Applying patch failed" need a refresh); diffs with only hunk-header changes; "corrupt patch at line N", a sign of hand-edited hunks; hunks moved between, or missing from, renamed or merged patches (compare old and new patches hunk by hunk).
- **Severity:** medium · **Scope:** port-update
- **Sources:** [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); [vcpkg_extract_source_archive](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_extract_source_archive); PRs: [#48161](https://github.com/microsoft/vcpkg/pull/48161#issuecomment-3498869044), [#31281](https://github.com/microsoft/vcpkg/pull/31281#issuecomment-1537010202)

### PAT-DROP: Patch dropped without verifying upstream's fix, or obsolete patch kept

- **Rule:** The violation is a port update that removes a patch without confirming that the new upstream version fixes the problem on every triplet and code path the patch covered (green CI isn't proof when CI doesn't exercise that path), removes a patch without explaining why in the PR (e.g., a link to the upstream fix), leaves a removed patch's file in the port, or keeps a patch whose change the new version already contains. Patches disabling warnings-as-errors stay even when the build passes without them (BLD-WERR). Dropping a still-needed patch breaks users and dependents; obsolete patches add maintenance.
- **Check:** PATCHES entries whose change is already in the new sources; patch files the portfile no longer references; removals without explanation; new dllexport, macro, or dependency-discovery failures after a removal, which call for restoring the patch.
- **Severity:** high · **Scope:** port-update
- **Sources:** PRs: [#53272](https://github.com/microsoft/vcpkg/pull/53272#discussion_r3732704650), [#50387](https://github.com/microsoft/vcpkg/pull/50387#discussion_r2913394555)

### PAT-UNSF: Patch adds unsafe code or hazardous search paths

- **Rule:** The violation is a patch that adds hazards such as calling-convention-changing casts, shared hard-coded temp paths, buffer sizes that no longer match, lookups relative to the current directory, PATH or `os.add_dll_directory` changes, or redirection of system-wide configuration (e.g., `OPENSSLDIR`) into the install tree instead of keeping a deterministic upstream or system default. Lookups of the package's own installed files relative to the installed file are required (LAY-RELO) and aren't violations. Such patches create vulnerabilities, break relocation, or load incompatible binaries.
- **Check:** Function-pointer casts (e.g., to `LPTHREAD_START_ROUTINE`), fixed paths such as `C:\Temp`, `OPENSSLDIR` or module directories set to ".", system-wide configuration redirected into the install tree, `os.add_dll_directory` or PATH changes, and stale `strcpy_s` sizes. Open the upstream file around each hunk; buffer calculations are often outside the diff.
- **Severity:** security · **Scope:** all
- **Sources:** [Maintainer guide: Patching](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#patching); PRs: [#53323](https://github.com/microsoft/vcpkg/pull/53323#pullrequestreview-4901272780), [#34009](https://github.com/microsoft/vcpkg/pull/34009#issuecomment-1760315969)

### PAT-CVE: Incomplete security backport

- **Rule:** The violation is a security backport that omits later upstream commits correcting or completing the fix, or leaves related unsafe code paths unfixed, so the port ships broken or still-vulnerable code. Updating to an upstream release that contains all fixes is preferred, and when unsure, compare with what distributions such as Debian ship. Merged fixes are fetched per PAT-UFIX; a fix that exists only in an open upstream PR may be carried as a checked-in patch with extra scrutiny, never fetched from the PR's diff URL.
- **Check:** CVE patches lacking upstream commit IDs or taken from open upstream PRs; upstream history after the fixing commit for later commits touching the same code; other security fixes published since the packaged release; what Debian or other distributions ship for the same CVE.
- **Severity:** security · **Scope:** port-update
- **Sources:** [Maintainer guide: Prefer downloading approved patches](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#prefer-download-patches); PRs: [#52978](https://github.com/microsoft/vcpkg/pull/52978#issuecomment-5224497595), [#53208](https://github.com/microsoft/vcpkg/pull/53208#issuecomment-5209268465)

### PAT-ABND: Patch keeps abandoned code alive or restores what upstream removed

- **Rule:** The violation is a large product-code patch that keeps an archived or unresponsive upstream (or its unmaintained dependents) building, a patch that restores platforms or functionality upstream removed (e.g., Windows 7), a patch that reverts an upstream security fix, or a tolerated back-compat patch without a committed owner and a portfile comment saying it will be removed. vcpkg won't become a component's new maintainer; such patches grow with every update, and reverted security fixes reintroduce vulnerabilities.
- **Check:** Hundreds of product-code lines against archived upstreams; patches reverting upstream platform drops or security changes; back-compat patches growing across updates without an owner or removal note.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Packaged components should be stable and actively maintained](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#packaged-projects-should-be-stable-and-actively-maintained); [Maintainer guide: Patching](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#patching); PRs: [#46758](https://github.com/microsoft/vcpkg/pull/46758#issuecomment-3161769640), [#42475](https://github.com/microsoft/vcpkg/pull/42475#issuecomment-2533370017)

### PAT-CHRN: Patch with unneeded churn, or code deleted instead of disabled

- **Rule:** The violation is a patch that changes more than needed (whitespace, blank-line, formatting, or renaming churn, commented-out code, added comments, or unused definitions) or that deletes lines to disable code instead of making conditions constant (`AND FALSE`, `&& 0`) or wrapping regions in `if(0)`/`#if 0`. Verbatim upstream backports may keep upstream's own changes. Larger patches are harder to review and more likely to stop applying to new versions.
- **Check:** Hunks that vanish under `git diff -w`, reformatted or renamed code, upstream lines prefixed with `//` or `#`, and vcpkg commentary in patched sources; long runs of deleted lines where a two-line guard would do.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Minimize patches](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#minimize-patches); PRs: [#46042](https://github.com/microsoft/vcpkg/pull/46042#discussion_r2153037552), [#36837](https://github.com/microsoft/vcpkg/pull/36837#discussion_r1503839424)

### PAT-OPT: Patch where an option or a simple portfile step would do

- **Rule:** The violation is a patch that does what an option, cache variable, `CMAKE_DISABLE_FIND_PACKAGE_<Pkg>`, MSBuild `/p:` property, environment variable, or simple portfile step (e.g., `file(REMOVE)` of a vendored header) could do; every patch must be refreshed on updates. A one-line patch that replaces dozens of option lines isn't a violation. Overriding non-interface variables (e.g., `CMAKE_PROJECT_NAME`) just to avoid a clear patch is also a violation.
- **Check:** Patches that only flip defaults, delete `find_package` calls, embed version numbers, or hard-code values that are `option()`s or cache variables not set with `FORCE`; `-D` overrides of project-identity variables.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Prefer options over patching](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#prefer-options-over-patching); PRs: [#44280](https://github.com/microsoft/vcpkg/pull/44280#discussion_r1986668977), [#31937](https://github.com/microsoft/vcpkg/pull/31937#issuecomment-1586221687)

### PAT-LKUP: Dependency-lookup patch that edits every use instead of the lookup

- **Rule:** The violation is a dependency-lookup patch that does more than needed: it patches a lookup that would work if the portfile passed options or vcpkg provided what it expects (e.g., pkg-config files), or it rewrites every use of the result (`${FOO_LIBRARIES}`, target names) instead of patching only the lookup site and providing the aliases or variables the build expects, including `<Pkg>_FOUND`. How the lookup is written is BLD-FIND's concern, and link interfaces are INT-RAW's. Small lookup patches keep applying across updates and stay reviewable.
- **Check:** Patches rewriting many `${FOO_LIBRARIES}` or target uses, gutting Find modules, or swapping package names without setting `<Pkg>_FOUND`. An `add_library(<old-name> ALIAS <Pkg>::<target>)` next to the patched lookup often suffices.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Minimize patches](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#minimize-patches); PRs: [#51551](https://github.com/microsoft/vcpkg/pull/51551#discussion_r3190215818), [#41074](https://github.com/microsoft/vcpkg/pull/41074#discussion_r1767989552)

### PAT-UFIX: Upstream fix checked in, or downloaded from a mutable or unofficial URL

- **Rule:** The violation is a fix that upstream merged or approved, checked into the port instead of downloaded with `vcpkg_download_distfile` from a URL pinned to a full commit ID, with SHA512 and a descriptive FILENAME; a patch downloaded from a URL whose content can change, such as a pull- or merge-request diff URL or a GitHub or GitLab commit URL without `?full_index=1` (mutable downloads, SRC-PIN); or another distribution's patch (e.g., Debian's) not taken from its official pinned source. Downloading confirms upstream acceptance and keeps the repository small.
- **Check:** Checked-in patches identical to upstream commits or based on an unmerged variant of the fix; URLs containing `/pull/`, `/merge_requests/`, or patch-diff.githubusercontent.com, or lacking `?full_index=1`; distro patches copied into the port.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Prefer downloading approved patches](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#prefer-download-patches); PRs: [#24615](https://github.com/microsoft/vcpkg/pull/24615#issuecomment-1261494397), [#30123](https://github.com/microsoft/vcpkg/pull/30123#issuecomment-1464355473)

### PAT-DIFF: Patch file not plain git diff output, or named generically

- **Rule:** The violation is a patch file that isn't plain `git diff --output=<file>` output, such as one produced by shell redirection (which re-encodes in PowerShell) or containing prose, `From:`/`Subject:` headers, or a diffstat; hunks whose line endings differ from the target file's (LF unless the file is CRLF), including line-ending churn across a refreshed patch; or a patch named generically (`25.patch`, `patches.patch`) instead of after what it fixes (`fix-cmake-install.patch`). `.patch` and `.diff` are both fine. Such patches are harder to review, regenerate, and edit in later updates.
- **Check:** Patch files with leading prose, commit headers, or "1 file changed" blocks; a BOM or UTF-16 encoding; numeric or generic names; CRLF hunks against LF sources; refreshed patches whose diff is mostly line-ending churn.
- **Severity:** low · **Scope:** all
- **Sources:** [Patching example](https://learn.microsoft.com/vcpkg/examples/patching); [AGENTS.md](https://github.com/microsoft/vcpkg/blob/master/AGENTS.md); PRs: [#52423](https://github.com/microsoft/vcpkg/pull/52423#issuecomment-4748402988), [#41536](https://github.com/microsoft/vcpkg/pull/41536#discussion_r1800612960)

### PAT-MIX: Overlapping or topic-mixed patches

- **Rule:** The violation is a new patch stacked on an existing patch for the same concern (dependency lookup, static linkage, an export matching an import fix) instead of extending that patch, a patch that rewrites lines another patch introduced, or one large patch mixing unrelated topics. Overlapping or topic-mixed patches are hard to review and to refresh on updates.
- **Check:** New patch files touching the same `find_package` or export logic as an existing patch; later patches modifying earlier patches' results; single patches spanning unrelated subsystems.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Minimize patches](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#minimize-patches); PRs: [#23624](https://github.com/microsoft/vcpkg/pull/23624#issuecomment-1072111157), [#33348](https://github.com/microsoft/vcpkg/pull/33348#pullrequestreview-1592744211)

### PAT-UNUS: Patch hunks for build parts vcpkg doesn't use

- **Rule:** The violation is a patch hunk for code vcpkg disables or never runs: tests, examples, CPack or `make package`, an alternate build system such as Meson in a CMake-built port, or code behind options the portfile turns off. Such parts are disabled with options, and an unavoidable patch removes only the minimal trigger (e.g., the `include(CPack)` line). These hunks add maintenance without changing what vcpkg installs.
- **Check:** Hunks touching test/ or examples/, CPack configuration, `meson.build` in a CMake-built port, or code behind options the portfile sets OFF; patches fixing test-only code instead of disabling the tests (BLD-TEST).
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Minimize patches](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#minimize-patches); [Maintainer guide: Do not build tests/docs/examples by default](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-build-testsdocsexamples-by-default); PRs: [#42695](https://github.com/microsoft/vcpkg/pull/42695#issuecomment-2543077391), [#51945](https://github.com/microsoft/vcpkg/pull/51945#discussion_r3335780034)

### PAT-EDIT: Upstream sources edited by script instead of with patch files

- **Rule:** The violation is a change to upstream build scripts or sources made by scripted edits of `${SOURCE_PATH}`, such as multi-line or repeated `vcpkg_replace_string` calls or `file(WRITE)`, instead of patch files (scripted edits suit small vcpkg-specific fixups of installed files), or a vcpkg-authored build file (e.g., a port-supplied CMakeLists.txt) added as a new-file hunk instead of kept as a standalone file. Patch files fail loudly when they stop applying and can be submitted upstream.
- **Check:** Multi-line `vcpkg_replace_string` on `${SOURCE_PATH}/CMakeLists.txt` or sources; several scripted edits of upstream files; `file(WRITE)` into `${SOURCE_PATH}`; patches creating a CMakeLists.txt from `/dev/null`.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Prefer patching over overriding VCPKG_<VARIABLE> values](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#prefer-patching-over-overriding-vcpkg_variable-values); PRs: [#28615](https://github.com/microsoft/vcpkg/pull/28615#discussion_r1058873514), [#47427](https://github.com/microsoft/vcpkg/pull/47427#pullrequestreview-3249412949)

### PAT-COND: Patches or source edits applied conditionally

- **Rule:** The violation is a patch applied only for some triplets, hosts, or features instead of applying everywhere and selecting behavior inside the patch with preprocessor or build-system conditions; patches passed through variables instead of listed literally under PATCHES; or an edit of `${SOURCE_PATH}` after extraction (e.g., `vcpkg_replace_string`) that depends on the triplet or features. Conditional patches, though supported, escape CI, break unnoticed on updates, and often mean the wrong file or source root is patched; conditional source edits cause surprises in editable mode.
- **Check:** `list(APPEND patches ...)` under `VCPKG_TARGET_IS_*`, `CMAKE_HOST_*`, or OS-release conditions; `PATCHES ${extra_patches}`; triplet- or feature-conditional edits under `${SOURCE_PATH}`.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg_extract_source_archive](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_extract_source_archive); PRs: [#24913](https://github.com/microsoft/vcpkg/pull/24913#issuecomment-1138158490), [#26122](https://github.com/microsoft/vcpkg/pull/26122#discussion_r936437989)

### PAT-WKRD: Dependency defect worked around in consumers instead of fixed in its port

- **Rule:** The violation is a workaround in a consuming port (a patch, a spurious dependency, or a feature split) for a defect in another port, such as wrong or missing exported flags, definitions, link libraries, targets, `.pc` or CMake config content, unexpected library names, or host failures, instead of a fix in that port, a fix in vcpkg's shared scripts for generic problems, or a report to the owner. A fix in the providing port that hides information dependents need (`PRIVATE` or `BUILD_INTERFACE` tricks) is also a violation. Consumer-side workarounds multiply, hide the real bug, and leave other consumers broken.
- **Check:** Consumer patches or dependencies adding link libraries, definitions, or flags that belong to a dependency's interface; `PRIVATE` or `BUILD_INTERFACE` changes hiding information dependents need; workarounds validated by one downstream without checking for a general upstream problem. The owning port gets the fix, with (unofficial) CMake integration added there if needed.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#32744](https://github.com/microsoft/vcpkg/pull/32744#issuecomment-1655318838), [#29257](https://github.com/microsoft/vcpkg/pull/29257#discussion_r1093973721)

### PAT-VCHK: Patch bumps an upstream version check instead of removing it

- **Rule:** The violation is a patch that replaces a hard-coded version in an upstream dependency or tool check, such as `find_package(<dep> <major> REQUIRED)`, a `pkg_check_modules` version, or a version comparison, with another hard-coded version instead of removing the check or leaving it as upstream wants. This includes dependents' version requests raised after a dependency update (INT-VMET). In vcpkg, `vcpkg.json` and the baseline govern versions, and a new hard-coded minimum breaks users who select other versions.
- **Check:** Patches changing version numbers in `find_package`, `pkg_check_modules`, or comparison checks instead of removing them, such as a bump from `find_package(<dep> 13)` to 14.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Version constraints in ports](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#version-constraints-in-ports); PRs: [#42294](https://github.com/microsoft/vcpkg/pull/42294#issuecomment-2499022844), [#51932](https://github.com/microsoft/vcpkg/pull/51932#issuecomment-4532216886)

### PAT-DETV: Patch detects vcpkg instead of using real build inputs

- **Rule:** The violation is a patch or port-supplied CMake file that switches behavior by detecting vcpkg (`CMAKE_TOOLCHAIN_FILE MATCHES "vcpkg"`, `VCPKG_TOOLCHAIN`, `VCPKG_TARGET_TRIPLET`) instead of conditioning on the real build inputs (`BUILD_SHARED_LIBS`, `USE_INCLUDED_*` options, static linkage) or on a proper option the portfile sets. vcpkg detection can't be submitted upstream and ignores the conditions that actually matter.
- **Check:** Grep patches and port-supplied CMake files for `CMAKE_TOOLCHAIN_FILE MATCHES`, `if(VCPKG_TOOLCHAIN)`, `DEFINED VCPKG_`, or "vcpkg" string comparisons.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#45419](https://github.com/microsoft/vcpkg/pull/45419#discussion_r2079032544), [#39886](https://github.com/microsoft/vcpkg/pull/39886#discussion_r1694207587)

## PF: Portfile authoring

### PF-CMAK: Deprecated built-in CMake helpers used instead of vcpkg-cmake

- **Rule:** The violation is a portfile that calls `vcpkg_configure_cmake`, `vcpkg_build_cmake`, `vcpkg_install_cmake`, or `vcpkg_fixup_cmake_targets` instead of `vcpkg_cmake_configure`, `vcpkg_cmake_build`, `vcpkg_cmake_install`, and `vcpkg_cmake_config_fixup` from the `vcpkg-cmake` and `vcpkg-cmake-config` ports (declared as `"host": true` dependencies, BLD-HOST), or a migrated `vcpkg_cmake_configure` call that still passes `PREFER_NINJA`. The legacy functions are unversioned scripts whose behavior users can't pin; the replacements live in versioned helper ports.
- **Check:** Grep changed portfiles for the four legacy names and `PREFER_NINJA`, and vcpkg.json for the `vcpkg-cmake`/`vcpkg-cmake-config` host dependencies. Detection evidence: the PR workflow's deprecated-function annotations and the warning "PREFER_NINJA has been deprecated in vcpkg_cmake_configure".
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Avoid deprecated helper functions](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#avoid-deprecated-helper-functions); [PR review checklist: c000001](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000001); [untrustedPR workflow](https://github.com/microsoft/vcpkg/blob/master/.github/workflows/untrustedPR.yml); PRs: [#31080](https://github.com/microsoft/vcpkg/pull/31080#issuecomment-1521038998), [#38712](https://github.com/microsoft/vcpkg/pull/38712#issuecomment-2112180645)

### PF-PLAT: Platform logic keyed on project-mode variables or triplet names

- **Rule:** The violation is a portfile decision based on project-mode variables (`WIN32`, `MSVC`, `MINGW`, `APPLE`, `CMAKE_SYSTEM_NAME`, `CMAKE_CROSSCOMPILING`), which aren't correct in CMake script mode, or on the triplet name, which users choose freely, instead of `VCPKG_TARGET_IS_<OS>`, `VCPKG_TARGET_ARCHITECTURE`, `VCPKG_LIBRARY_LINKAGE`, and `VCPKG_CROSSCOMPILING` for the target and `CMAKE_HOST_*` or `VCPKG_HOST_IS_*` for the host (e.g., which tool binary to download). Target variables choosing host tools and misspelled `VCPKG_*` names that silently disable a block are also violations. Such branches go wrong on cross-compiling and custom triplets. `VCPKG_TARGET_IS_WINDOWS` also covers UWP and MinGW.
- **Check:** Grep portfile.cmake for `if(WIN32`, `MSVC`, `MINGW`, `APPLE`, `CMAKE_SYSTEM_NAME`, `CMAKE_CROSSCOMPILING`, and `TARGET_TRIPLET MATCHES`/`STREQUAL`; host-tool downloads selected with `VCPKG_TARGET_*`; `VCPKG_*` names that vcpkg doesn't define.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Portfiles are run in Script Mode](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#portfiles-are-run-in-script-mode); [Portfile variables: VCPKG_TARGET_IS_<system>](https://learn.microsoft.com/vcpkg/maintainers/variables#vcpkg_target_is_system); PRs: [#46136](https://github.com/microsoft/vcpkg/pull/46136#discussion_r2161971075), [#34546](https://github.com/microsoft/vcpkg/pull/34546#issuecomment-2045645999)

### PF-REPL: String replacement that can silently change nothing

- **Rule:** The violation is a replacement whose no-change check is silenced or bypassed: `IGNORE_UNCHANGED` added to `vcpkg_replace_string` where guarding the call with the real condition (configuration, linkage, feature, platform) or narrowing the file selection would work, or a manual `file(READ)`/`string(REGEX REPLACE)`/`file(WRITE)` sequence instead of `vcpkg_replace_string(... REGEX)`. `IGNORE_UNCHANGED` is reserved for cases where all inputs are known but expressing the condition is impractical. Silent non-matches hide breakage, such as a fix that stops applying after an update.
- **Check:** `IGNORE_UNCHANGED` in the diff and whether a condition or a narrower file list would do; replacements looping over broad globs; manual read/replace/write sequences; "vcpkg_replace_string made no changes" in logs (a warning locally, fatal in CI). On updates, confirm that each pattern still matches its intended text.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg_replace_string: IGNORE_UNCHANGED](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_replace_string#ignore_unchanged); [vcpkg_replace_string: REGEX](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_replace_string#regex); PRs: [#45187](https://github.com/microsoft/vcpkg/pull/45187#discussion_r2055460604), [#34719](https://github.com/microsoft/vcpkg/pull/34719#issuecomment-1779895689)

### PF-POST: Post-install steps that assume files only some triplets or build types produce

- **Rule:** The violation is a post-install edit (`vcpkg_replace_string`, `file(READ/WRITE/REMOVE)`, `vcpkg_copy_tools`) that targets a file not produced for every triplet, linkage, and build type the port supports, or a test of `VCPKG_BUILD_TYPE` against `debug`. `VCPKG_BUILD_TYPE` is either empty (debug and release) or `release`, so debug-tree steps are guarded with `if(NOT VCPKG_BUILD_TYPE)`. Unguarded steps make release-only, static, or non-Windows builds fail.
- **Check:** Unconditional access to `${CURRENT_PACKAGES_DIR}/debug/...`, `bin/*-config`, or linkage-specific headers and .pc files; `VCPKG_BUILD_TYPE STREQUAL "debug"`; logs with "file failed to open for reading" or "Couldn't find tool".
- **Severity:** high · **Scope:** all
- **Sources:** [Triplet variables: VCPKG_BUILD_TYPE](https://learn.microsoft.com/vcpkg/users/triplets#vcpkg_build_type); PRs: [#39561](https://github.com/microsoft/vcpkg/pull/39561#discussion_r1660552957), [#28181](https://github.com/microsoft/vcpkg/pull/28181#discussion_r1058283490)

### PF-NOOP: Configure options upstream doesn't read or that have no effect

- **Rule:** The violation is a `-D` option that upstream doesn't read or that has no effect: an option upstream dropped or overwrites (or features and dependencies kept only for it), a duplicate of an upstream default, a name upstream doesn't read (e.g., `PERL` where it reads `PERL_EXECUTABLE`), or a value overriding `FEATURE_OPTIONS` (PF-FOPT); or a `MAYBE_UNUSED_VARIABLES` entry that applies to no configuration or lacks a comment saying when it applies. If the effect is still needed, the build is patched. Dead options hide misspellings and bugs.
- **Check:** The warning "The following variables are not used in CMakeLists.txt" in the build output; uncommented or never-applicable `MAYBE_UNUSED_VARIABLES` entries; each option checked against the packaged upstream sources, including the exact name upstream reads.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: MAYBE_UNUSED_VARIABLES must apply](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#variables-in-maybe_unused_variables-must-apply-to-at-least-one-configuration); [vcpkg_cmake_configure: MAYBE_UNUSED_VARIABLES](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_cmake_configure#maybe_unused_variables); PRs: [#53115](https://github.com/microsoft/vcpkg/pull/53115#discussion_r3687067647), [#52834](https://github.com/microsoft/vcpkg/pull/52834#discussion_r3762347688)

### PF-VCF: Undeclared feature names or non-boolean use of vcpkg_check_features

- **Rule:** The violation is a feature name tested in portfile.cmake (`FEATURES`/`INVERTED_FEATURES` entries, `"<f>" IN_LIST FEATURES`) that vcpkg.json doesn't declare, or `vcpkg_check_features` used for anything but boolean `-D<VAR>=ON/OFF` switches: entries that inject flags or values, or logic that parses `FEATURE_OPTIONS`. Non-boolean values are set under `if("<f>" IN_LIST FEATURES)` and passed as options or added as definitions through `CMAKE_PROJECT_INCLUDE`. Misnamed or misused checks silently disable advertised features.
- **Check:** Compare feature names in portfile.cmake with vcpkg.json; `vcpkg_check_features` entries containing `=`; `if(FEATURE_OPTIONS MATCHES ...)`. Build `port[feature]` and confirm that the mapped option is ON in the configure log.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg_check_features: Usage](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_check_features#usage); PRs: [#53687](https://github.com/microsoft/vcpkg/pull/53687#pullrequestreview-5067000069), [#35157](https://github.com/microsoft/vcpkg/pull/35157#discussion_r1397908149)

### PF-QUOT: Unquoted variable expansions in portfile arguments

- **Rule:** The violation is an argument containing `${...}` that isn't double-quoted, especially a path (`"${SOURCE_PATH}"`, `"${CURRENT_PACKAGES_DIR}/share/${PORT}"`) or a whole option (`"-DFOO=${BAR}"`); quotes inside an option (`-DFOO="${BAR}"`), which become part of the value; or an `if()` comparison with an unquoted variable or literal instead of `if("${x}" STREQUAL "y")`. List splats such as `${FEATURE_OPTIONS}` stay unquoted. Unquoted expansions split on semicolons and vanish when empty, and `if()` dereferences bare names.
- **Check:** Unquoted `${SOURCE_PATH}`, `${CURRENT_PACKAGES_DIR}`, or `${CMAKE_CURRENT_LIST_DIR}` arguments in `file()`, `configure_file()`, and `vcpkg_*` calls; `-DVAR="..."` options; `if(${var} STREQUAL ...)`.
- **Severity:** low · **Scope:** all
- **Sources:** [CMake guidelines](https://learn.microsoft.com/vcpkg/contributing/cmake-guidelines#the-guidelines); PRs: [#31037](https://github.com/microsoft/vcpkg/pull/31037#discussion_r1177371032), [#40327](https://github.com/microsoft/vcpkg/pull/40327#discussion_r1708785735)

### PF-DEPR: Deprecated or removed portfile helpers or options

- **Rule:** The violation is a portfile that uses a deprecated or removed helper or option, or extracts an additional archive without `vcpkg_extract_source_archive(<out-var> ARCHIVE ... PATCHES ...)`: `vcpkg_extract_source_archive_ex`, the non-ARCHIVE overload, or custom `tar`/`unzip`/`file(ARCHIVE_EXTRACT)` steps; `vcpkg_apply_patches` instead of `PATCHES`; `vcpkg_build_msbuild` or `vcpkg_install_msbuild` instead of `vcpkg_msbuild_install` (vcpkg-msbuild); `vcpkg_configure_gn`/`vcpkg_install_gn` instead of vcpkg-gn; `vcpkg_fail_port_install` instead of `"supports"` (PLT-FAIL); `include(vcpkg_common_functions)`; `vcpkg_test_cmake()`; or options reported as deprecated (e.g., `ADDITIONAL_NATIVE_BINARIES`). Deprecated helpers remain only for compatibility and miss the fixes and behavior of their replacements.
- **Check:** Grep portfiles for these names, `vcpkg_extract_source_archive` calls without `ARCHIVE`, `tar`/`unzip`/`file(ARCHIVE_EXTRACT` steps, and deprecated options. Detection evidence: the PR workflow's deprecated-function warnings; "Deprecated form of vcpkg_extract_source_archive used" and other deprecation warnings in logs; removed functions' back-compat messages, which are warnings locally and fatal in CI.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Avoid deprecated helper functions](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#avoid-deprecated-helper-functions); [PR review checklist: c000001](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000001); [vcpkg_install_msbuild](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_install_msbuild); [vcpkg_extract_source_archive](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_extract_source_archive); PRs: [#39886](https://github.com/microsoft/vcpkg/pull/39886#discussion_r1690724492), [#54258](https://github.com/microsoft/vcpkg/pull/54258#pullrequestreview-5399555366)

### PF-FOPT: Feature options mapped outside vcpkg_check_features or also hard-coded

- **Rule:** The violation is a CMake port whose ON/OFF feature switches aren't mapped with `vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS FEATURES <feature> <OPTION> ... INVERTED_FEATURES ...)` (one pair per line, one feature mapped to several options when needed) and passed as `${FEATURE_OPTIONS}`, but built from `if(... IN_LIST FEATURES) set(...)` chains, loops over `ALL_FEATURES`, or intermediate variables; or an option a feature controls that is also hard-coded or forced, contradicting the feature. `IN_LIST FEATURES` is only for non-boolean values (PF-VCF). Ad hoc mappings hide which feature drives which option, and forced options silently override the feature.
- **Check:** `if("<f>" IN_LIST FEATURES)` chains feeding `-D<X>=${<X>}`; `foreach(... ALL_FEATURES)` synthesizing `-DWITH_*`; options present both in the feature mapping and hard-coded in `OPTIONS`.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg_check_features](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_check_features); PRs: [#38674](https://github.com/microsoft/vcpkg/pull/38674#discussion_r1602239327), [#27608](https://github.com/microsoft/vcpkg/pull/27608#pullrequestreview-1167735930)

### PF-BOIL: Boilerplate comments, debug output, or dead code left in the portfile

- **Rule:** The violation is leftover noise in a portfile: `vcpkg create` template comments (e.g., `# <--- The tag/commit...`), comments that restate the code, diagnostic `message()` prints, commented-out code, or redundant statements; unneeded code is deleted, not commented out. Portfiles should be short and declarative, and noise obscures what the port does.
- **Check:** Template comment blocks or `# <---` scaffold remarks; debug `message(STATUS ...)` prints; commented-out `vcpkg_replace_string` or `file()` blocks; duplicated cleanup lines.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Avoid excessive comments in portfiles](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#avoid-excessive-comments-in-portfiles); [PR review checklist: c000004](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000004); PRs: [#45146](https://github.com/microsoft/vcpkg/pull/45146#discussion_r2052051753), [#48738](https://github.com/microsoft/vcpkg/pull/48738#discussion_r2613324039)

### PF-IFEX: Installed content decided by if(EXISTS) probes of build output

- **Rule:** The violation is a portfile that decides what to copy, move, or delete with `if(EXISTS ...)` probes of what the build happened to produce, in `${CURRENT_PACKAGES_DIR}` or the buildtree, instead of FEATURES, triplet variables, or explicit build options that control the build. Existence checks hide missing control and let results differ between machines or binary-cache reuse; genuinely optional outputs that justify a probe are rare. Probes of the installed tree are DEP-TREE's.
- **Check:** `if(EXISTS "${CURRENT_PACKAGES_DIR}/...")` or buildtree existence checks guarding `file(COPY/RENAME/REMOVE)` or `vcpkg_copy_tools`. Ask which feature or option determines the file.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#24758](https://github.com/microsoft/vcpkg/pull/24758#discussion_r882648328), [#22775](https://github.com/microsoft/vcpkg/pull/22775#discussion_r791356215)

### PF-EXEC: Builds run outside vcpkg's helpers or commands run without error checks

- **Rule:** The violation is a build not driven through vcpkg's helper for its build system (`vcpkg_cmake_*`, `vcpkg_make_*` from vcpkg-make, the meson and MSBuild helpers), so the triplet's toolchain and flags don't apply (configure, make, and nmake specifics are BLD-HAND's); an autotools port fixed with workarounds atop the frozen `vcpkg_configure_make` instead of moving to vcpkg-make; or another command run with raw `execute_process` without `COMMAND_ERROR_IS_FATAL ANY` or a checked `RESULT_VARIABLE` instead of `vcpkg_execute_required_process`, or capturing a value without `OUTPUT_STRIP_TRAILING_WHITESPACE`. Unchecked commands let failures pass silently into the package.
- **Check:** Bare `execute_process(` or `vcpkg_execute_in_download_mode(` without error handling in portfiles, helper ports, `scripts/cmake`, or installed config files; captured values used without stripping; CMake, Meson, or MSBuild projects built through `vcpkg_execute_*` or `execute_process` instead of their helpers; new workarounds around `vcpkg_configure_make` in autotools ports.
- **Severity:** medium · **Scope:** all
- **Sources:** [CONTRIBUTING: New package guidelines](https://github.com/microsoft/vcpkg/blob/master/CONTRIBUTING.md); [vcpkg_make_configure](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_make_configure); PRs: [#28773](https://github.com/microsoft/vcpkg/pull/28773#discussion_r1103292223), [#49703](https://github.com/microsoft/vcpkg/pull/49703#issuecomment-3823648877)

### PF-BSL: BUILD_SHARED_LIBS set in the portfile or linkage switches derived incorrectly

- **Rule:** The violation is a portfile that passes or sets `BUILD_SHARED_LIBS`, which `vcpkg_cmake_configure` already passes to match the triplet, or that derives a project-specific shared/static switch from `VCPKG_CRT_LINKAGE` instead of `VCPKG_LIBRARY_LINKAGE`, or through set/if blocks or ON/OFF comparisons instead of `string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "static" <var>)`. Redundant or wrong mappings make the build ignore or contradict the triplet.
- **Check:** `-DBUILD_SHARED_LIBS=` or `set(BUILD_SHARED_LIBS ...)` in portfile.cmake; linkage options tied to `VCPKG_CRT_LINKAGE` or compared with ON/OFF; multi-line set/if blocks computing linkage flags.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Choose either static or shared binaries](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#only-static-or-shared); PRs: [#27233](https://github.com/microsoft/vcpkg/pull/27233#discussion_r996986234), [#38874](https://github.com/microsoft/vcpkg/pull/38874#discussion_r1610473205)

### PF-DUPL: Helper calls duplicated per platform or options concatenated into strings

- **Rule:** The violation is a portfile that repeats `vcpkg_cmake_configure`, `vcpkg_from_*`, or extract calls in platform branches instead of making one call with an option list built by `vcpkg_list(SET options)` and conditional `list(APPEND options ...)`; that concatenates several options into one string (`"-DA=1 -DB=2"` becomes a single malformed argument) instead of making each `-D` option a separate list element; or that creates a variable per option. Duplicated calls duplicate every option to maintain, and concatenated options reach the build malformed.
- **Check:** Configure or extract calls repeated in if/else branches; `set(x "-DA=ON -DB=OFF")` followed by `OPTIONS ${x}`; `string(APPEND opts ...)`; per-option `set(with-x ...)` variables.
- **Severity:** medium · **Scope:** all
- **Sources:** [CMake guidelines](https://learn.microsoft.com/vcpkg/contributing/cmake-guidelines#the-guidelines); PRs: [#37157](https://github.com/microsoft/vcpkg/pull/37157#discussion_r1517128020), [#31739](https://github.com/microsoft/vcpkg/pull/31739#discussion_r1212174451)

### PF-ORDR: Install and fixup steps out of order, repeated, or missing vcpkg_copy_pdbs

- **Rule:** The violation is install and fixup steps that don't run once in the conventional order: install (e.g., `vcpkg_cmake_install`), `vcpkg_copy_pdbs` after any rearranging of binaries, `vcpkg_cmake_config_fixup`, `vcpkg_fixup_pkgconfig`, cleanup such as removing debug/include, usage, then `vcpkg_install_copyright`. Repeated or scattered cleanup steps, and a DLL-capable port without `vcpkg_copy_pdbs`, which `vcpkg_cmake_install` doesn't call, are also violations. PDBs can only be matched to installed binaries, so a misplaced or missing call ships DLLs without their PDBs; a predictable order keeps portfiles reviewable.
- **Check:** `vcpkg_copy_pdbs` before the install step or missing in DLL-capable ports; repeated or scattered `file(REMOVE_RECURSE ...)` lines; fixups out of order.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg_copy_pdbs: Notes](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_copy_pdbs#notes); PRs: [#46951](https://github.com/microsoft/vcpkg/pull/46951#discussion_r2296075639), [#39886](https://github.com/microsoft/vcpkg/pull/39886#discussion_r1690730913)

### PF-FRMW: Portfile written as a framework or with needless steps

- **Rule:** The violation is a portfile that isn't a short sequence of linear steps using standard helpers: helper-function frameworks, immediately invoked functions, custom parsers of upstream option files, or deeply nested branching; copy-then-delete sequences instead of `file(RENAME)`; or compiler builds when the port only runs a generator or copies files. Simple ports are easier to review and maintain. Deriving URLs, file names, and version strings from `${VERSION}` follows SRC-HCV.
- **Check:** Portfiles defining many functions or macros or port-local .cmake libraries; copy-then-remove sequences; configure/build steps that only wrap generation or copying.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Avoid excessive comments in portfiles](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#avoid-excessive-comments-in-portfiles); PRs: [#47427](https://github.com/microsoft/vcpkg/pull/47427#issuecomment-3329859654), [#50188](https://github.com/microsoft/vcpkg/pull/50188#issuecomment-4565633599)

### PF-CMNT: Non-obvious workaround without an explaining portfile comment

- **Rule:** The violation is an option, patch, or code that exists for a non-obvious reason without a short portfile comment saying what breaks without it, such as empty install directories that disable components, an option that looks optional but is required, or a temporary exception slated for removal; or a comment that misdescribes such a load-bearing setting. An explanation only in the PR description or the usage text doesn't count. Otherwise the next maintainer may remove something load-bearing. Patch purposes follow PAT-PURP.
- **Check:** Unexplained odd options (e.g., `-DEXAMPLEDIR=`), special cases, or temporary exceptions without a comment; comments that misdescribe load-bearing settings; port-specific intricacies explained only in usage text.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#47347](https://github.com/microsoft/vcpkg/pull/47347#discussion_r2350467662), [#24587](https://github.com/microsoft/vcpkg/pull/24587#discussion_r869904438)

### PF-RSLV: Dependency libraries or toolchain details resolved in the portfile

- **Rule:** The violation is a portfile that locates dependency libraries with `find_library`/`find_path`, or hard-codes other ports' library names, and passes the results into the build instead of letting the dependencies' exported CMake configs or pkg-config files carry usage requirements; or a regular port that calls `vcpkg_cmake_get_vars` when avoidable, or uses raw `VCPKG_DETECTED_*` values instead of `VCPKG_COMBINED_*` flags when the call is unavoidable. Portfiles have no toolchain or target context, so such results break across triplets and lose transitive requirements.
- **Check:** `find_library`/`find_path` against `CURRENT_INSTALLED_DIR` in portfile.cmake; hard-coded library-name lists for other ports; `vcpkg_cmake_get_vars` in non-helper ports; raw `VCPKG_DETECTED_*` flags passed to the build.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Portfiles are run in Script Mode](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#portfiles-are-run-in-script-mode); [vcpkg_cmake_get_vars](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_cmake_get_vars); PRs: [#25652](https://github.com/microsoft/vcpkg/pull/25652#discussion_r921820405)

### PF-MSG: Unexpected setups failing obscurely or surprising choices left unexplained

- **Rule:** The violation is architecture or version dispatch that doesn't end in one if/elseif chain whose `else()` raises `message(FATAL_ERROR ...)` (the supported set itself belongs in `"supports"`, PLT-FAIL); a surprising choice (forced backend, DLL needed under a static triplet, no windowing support) without a concise `message(STATUS|WARNING)` on how to change it, e.g., via an overlay port; or a hard path-length error instead of `vcpkg_buildpath_length_warning(<N>)`. Without these, users get obscure failures instead of actionable feedback. Announcing missing system prerequisites follows DEP-SYS.
- **Check:** Dispatch chains without an else branch or repeated independent ifs on one variable; forced options without any message; path-length FATAL_ERRORs or ci.baseline.txt entries for path-length failures.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Recommended solutions](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#recommended-solutions); [vcpkg_buildpath_length_warning](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_buildpath_length_warning); PRs: [#21281](https://github.com/microsoft/vcpkg/pull/21281#discussion_r831420140), [#45873](https://github.com/microsoft/vcpkg/pull/45873#discussion_r2136650422)

### PF-STYL: Portfile lines that break the formatting and naming conventions

- **Rule:** The violation is a portfile line the PR writes that breaks the layout conventions: several keywords or values on one line instead of each helper keyword on its own line with values indented beneath (`PATCHES` alone, then one patch per line), tabs instead of four-space indentation, a `vcpkg_from_*` block that deviates from the standard layout, a literal port name instead of `${PORT}` in a path that vcpkg names after the port (`share/${PORT}`, `tools/${PORT}`), `${PORT}` instead of the literal name in a path that upstream chooses (source-tree paths, `CONFIG_PATH`), which doesn't change when the port is renamed, or a new local variable not named in lowercase. Consistent layout keeps ports readable and diffs small. Churn in lines the PR doesn't otherwise change is PR-CHRN's, and a `CONFIG_PATH` that doesn't match upstream's install location is INT-CFIX's.
- **Check:** Several patches or options on one line; tabs or misaligned argument blocks; `share/<port>` or `tools/<port>` paths that spell out the port name; `${PORT}` in `${SOURCE_PATH}` paths or `CONFIG_PATH` values; new UPPERCASE local variables.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Install copyright file](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#install-copyright-file); [CMake guidelines: Naming variables](https://learn.microsoft.com/vcpkg/contributing/cmake-guidelines#naming-variables); PRs: [#29236](https://github.com/microsoft/vcpkg/pull/29236#discussion_r1089851473), [#24998](https://github.com/microsoft/vcpkg/pull/24998#discussion_r886187698)

### PF-BIN: Binary files committed to the repository

- **Rule:** The violation is a binary blob, such as an archive, executable, library, or crafted test input, added to `ports/`, `scripts/`, or `triplets/`. Binary content can't be reviewed and can hide malicious payloads, as the xz backdoor's test files did. Test inputs are built from sources or downloaded with a verified hash, even if the port becomes more complex.
- **Check:** Diffs adding `.zip`, `.tar.*`, `.exe`, `.dll`, `.lib`, `.a`, `.bin`, or other non-text files; `git diff --numstat` shows `-` counts for binary files.
- **Severity:** security · **Scope:** all
- **Sources:** PRs: [#45524](https://github.com/microsoft/vcpkg/pull/45524#issuecomment-2968356891)

### PF-COPY: Copied upstream code or maintainer notes in a port directory

- **Rule:** The violation is a port directory holding large amounts of upstream-derived code (copied sources or converted build files) instead of generating them at build time or using a small patch, or maintainer-only notes and status files (for example `vulnerabilities.md`) that the port doesn't use. Copied code risks license entanglement with the vcpkg repository, and notes add content to maintain without affecting the build.
- **Check:** Port directories gaining large copied source or build files, conversion scripts, or Markdown notes that the portfile doesn't use.
- **Severity:** legal · **Scope:** all
- **Sources:** [Maintainer guide: Patching](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#patching); PRs: [#27444](https://github.com/microsoft/vcpkg/pull/27444#issuecomment-1302642445), [#34235](https://github.com/microsoft/vcpkg/pull/34235#issuecomment-1745276116)

## DEP: Dependencies and features

### DEP-PROB: Upstream-probed dependency neither declared and required nor disabled

- **Rule:** The violation is a dependency the upstream build can discover that is neither declared in vcpkg.json (core, or a feature wired per DEP-SWCH) and required, nor explicitly disabled. Probes include non-REQUIRED `find_package`, pkg-config, header or library checks, `find_program` tools, Threads/OpenMP, test-only probes, Meson `auto` features and `dependency(..., required: false)`, and autotools checks; Meson projects lacking an option need a patch. Dependencies without a port are disabled, and opportunistically found host tools are forced off or declared as host dependencies. Choices upstream already fixes, including defaults that don't probe, need no repetition, and ports need not expose every knob. Display-server and desktop-integration libraries on non-Windows desktops follow DEP-SYS. Otherwise the binaries depend on what happens to be installed (building before or after installing zstd differs), which breaks binary caching.
- **Check:** Grep upstream build files for non-REQUIRED probes and `if(<X>_FOUND)` branches and compare them with vcpkg.json and portfile options (`CMAKE_DISABLE_FIND_PACKAGE_<Pkg>`, `CMAKE_REQUIRE_FIND_PACKAGE_<Pkg>`, `VCPKG_LOCK_FIND_PACKAGE_<Pkg>`, `-DWITH_X=OFF`). Compare meson_options.txt/meson.options and configure.ac defaults (`auto`, `check`) with the pins passed to `vcpkg_configure_meson`/`vcpkg_make_configure` (`-D<opt>=enabled|disabled`, `--with/--without-<x>`, `--enable/--disable-<x>`). Flag `=auto` in the portfile, `file(REMOVE)` of optional components instead of disabling them, and log lines for undeclared packages: "Found X", "Run-time dependency X found: YES", "Program X found", "checking for X... yes".
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Explicitly control dependencies](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#when-defining-features-explicitly-control-dependencies); [Maintainer guide: Ports must not be path dependent](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-not-be-path-dependent); PRs: [#46711](https://github.com/microsoft/vcpkg/pull/46711#pullrequestreview-3367951368), [#50282](https://github.com/microsoft/vcpkg/pull/50282#pullrequestreview-3891241310), [#54238](https://github.com/microsoft/vcpkg/pull/54238#pullrequestreview-5399448023)

### DEP-VEND: Vendored copy of a project vcpkg packages or could package

- **Rule:** The violation is vendoring: the build compiles or installs a copy of an independently maintained project from a different upstream that vcpkg packages or could reasonably package (third_party trees, submodules, single-file copies, forks) instead of using the port via upstream's system-library option or a patch, adding missing ports first. Not vendoring: components the same upstream develops and ships with the project (e.g. timertt in SObjectizer), port-specific generated code (glad loaders, protoc output), and copies present but not built. A remaining copy (e.g. upstream-modified) without a portfile comment and declared license, or one reaching consumers' link domain (ODR violations) or include tree, is a violation, as is incomplete devendoring: the bundled copy still compiled, a non-REQUIRED lookup that lets the build fall back, or a new port not wired into its consumer in the same PR. Vendored copies clash with the port's symbols and headers and miss its fixes.
- **Check:** Look in build logs and CMakeCache for compiled `third_party/`, `external/`, or submodule sources and `third_party` include paths; for `*_USE_SYSTEM_*`/`*_BUNDLED_*` options left bundled and non-REQUIRED lookups of the replacement; and in the installed tree for headers or exported symbols (nm/dumpbin) of other projects. Confirm the dependency appears on the link line or in exported configs. Hard-coded `${CURRENT_INSTALLED_DIR}` include paths in devendoring patches are BLD-FIND's.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Do not use vendored dependencies](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-use-vendored-dependencies); [Maintainer guide: Ports must install simultaneously](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-install-simultaneously); PRs: [#52782](https://github.com/microsoft/vcpkg/pull/52782#pullrequestreview-4658434354), [#54516](https://github.com/microsoft/vcpkg/pull/54516#issuecomment-6323056900), [#54052](https://github.com/microsoft/vcpkg/pull/54052#pullrequestreview-5297935553)

### DEP-NADD: Non-additive feature: a choice among alternatives or an off-switch

- **Rule:** The violation is a non-additive feature: `port[a]` and `port[b]` install but `port[a,b]` doesn't install or doesn't serve consumers of both, or the port breaks when its dependencies have extra features enabled. This includes features choosing among mutually exclusive backends, providers, or implementations (TLS, mysql vs mariadb), off-switch features (`disable-<x>`, `no-<x>`, `<x>-only`, debug-level-0, or similar), and features whose enabling removes a dependency or existing API. vcpkg unions requested features and no dependent can require a feature to be off, so such features break other consumers. Define the positive feature, mapped with `INVERTED_FEATURES` (default only per DEP-DFLT), or hardcode one canonical choice. Existing alternative features are grandfathered.
- **Check:** Look for if/elseif backend selection over `FEATURES`, `FATAL_ERROR` on feature combinations, "instead of"/"mutually exclusive" descriptions, feature names or descriptions containing disable, no-, only, or restrict, mappings where enabling a feature turns an upstream capability OFF or drops a dependency, features taking over another port's `find_package` (libressl for OpenSSL), new `options` entries in ci.feature.baseline.txt, and upstream aborting on dependency variants (`hdf5[parallel]`). Verify that code written against `port[core]` still compiles with the feature on. Coexisting runtime-selectable backends are additive.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Do not use features to implement alternatives](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-use-features-to-implement-alternatives); [Features concept](https://learn.microsoft.com/vcpkg/concepts/features#features); PRs: [#47600](https://github.com/microsoft/vcpkg/pull/47600#issuecomment-3417107418), [#37233](https://github.com/microsoft/vcpkg/pull/37233#discussion_r1517210946), [#28730](https://github.com/microsoft/vcpkg/pull/28730#discussion_r1080600927)

### DEP-DFLT: Default feature that adds an API or isn't needed for basic functionality

- **Rule:** The violation is a default feature that fails the maintainer guide's test: the library is reasonably functional without it, or it adds an API instead of only adding behavior behind existing APIs (extra codecs or compressors, or a backend such as TLS). Features adding headers, libraries, targets, tools, codegen, tests, or optional integrations, or that users may need off, are never defaults, and upstream's defaults are no justification. Default features are effectively mandatory, because every dependent and the top-level project must opt out to disable them.
- **Check:** For each `default-features` entry, check what it installs (headers, libraries, targets, and executables count as API), whether it flips public macros or pulls heavy dependencies, and whether the port is reasonably functional without it. Components without which the core can't build, link, or perform its basic task are built unconditionally (DEP-FUNC); platform limits of defaults are MAN-DFPL's.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Default features enable behaviors, not APIs](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#default-features-should-enable-behaviors-not-apis); [Default features: role](https://learn.microsoft.com/vcpkg/concepts/default-features#role-of-default-features); PRs: [#43108](https://github.com/microsoft/vcpkg/pull/43108#discussion_r1940541039), [#51919](https://github.com/microsoft/vcpkg/pull/51919#discussion_r3306554333)

### DEP-SWCH: Feature not wired to explicit ON/OFF build switches

- **Rule:** The violation is a vcpkg.json feature that the portfile doesn't map to build switches forced ON, with the dependency looked up REQUIRED, when the feature is selected and explicitly OFF otherwise: a dependency added to a feature without portfile logic, `if(TARGET ...)` guards deciding instead of options, or an empty selection that builds everything detectable. A requested feature can then silently vanish, or its functionality can appear unrequested, depending on what is installed.
- **Check:** For each feature, find its portfile mapping and the upstream option it drives, and build `port[core]` with the feature's dependency preinstalled; options needing several features must check all of them. Where `CMAKE_DISABLE_FIND_PACKAGE_<Pkg>` would also block transitive lookups (e.g. WrapOpenSSL for Qt6Network), the upstream option is the correct switch.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Explicitly control dependencies](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#when-defining-features-explicitly-control-dependencies); PRs: [#47547](https://github.com/microsoft/vcpkg/pull/47547#discussion_r2388573979), [#46253](https://github.com/microsoft/vcpkg/pull/46253#discussion_r2181038311)

### DEP-MISS: Dependency of the build or installed files missing from vcpkg.json

- **Rule:** The violation is a dependency missing from vcpkg.json: a port the build uses directly (library or tool, even if currently satisfied transitively or newly required by an update), or one that installed headers, CMake configs, or pkg-config files need; or a dependency of unconditional public includes declared only in a feature (optional APIs may use an opt-in feature). Undeclared dependencies only work when something else installed them, so clean builds and consumers fail.
- **Check:** Compare REQUIRED `find_package`, pkg-config, and `#include` usage in sources, installed headers, and configs (`find_dependency`) with vcpkg.json. Install into a clean tree and look for "Could not find a package configuration file provided by X", also in clean CI logs, and for patches that force lookups of unlisted packages.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg.json reference: dependencies](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#dependencies); PRs: [#54209](https://github.com/microsoft/vcpkg/pull/54209#pullrequestreview-5387554687), [#52971](https://github.com/microsoft/vcpkg/pull/52971#pullrequestreview-4767248862)

### DEP-ABI: Feature that changes the API or ABI core-only consumers see

- **Rule:** The violation is a feature that changes the API or ABI that core-only consumers see: char/wchar_t switches, namespaces, type redefinitions, or compile definitions that alter public types or macros. The only exception is a feature that turns polyfills into aliases with the choice baked into the installed headers (INT-HCFG). Consumers written against the core break as soon as any dependent enables the feature. Additivity in general is DEP-NADD's; features selecting a C++ standard mode are BLD-STD's.
- **Check:** Look for features named `wchar` or adding compile definitions that alter public types, namespaces, or macros. For polyfill-to-alias features, verify that the installed headers record the choice so consumers need no defines.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Alternatives in published interfaces](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-use-features-to-control-alternatives-in-published-interfaces); PRs: [#44236](https://github.com/microsoft/vcpkg/pull/44236#discussion_r1996016270), [#24355](https://github.com/microsoft/vcpkg/pull/24355#issuecomment-1107683517)

### DEP-TREE: Port behavior decided by probing the installed tree

- **Rule:** The violation is port behavior that depends on what is already installed: choices made by probing the installed tree (`__has_include`, `check_include_file`, `if(EXISTS "${CURRENT_INSTALLED_DIR}/...")`, presence checks on other ports to enforce mutual exclusion) or by runtime plugin/dlopen fallbacks, instead of being resolved as DEP-PROB requires; or a new port that existing ports start detecting through uncontrolled probes. Installing a then b must give the same files as installing b then a; otherwise results are machine-dependent. Display-server and desktop-integration libraries on non-Windows desktops follow DEP-SYS.
- **Check:** Grep portfiles, patches, and upstream code for `__has_include`, `check_include_file`, `if(EXISTS` on `CURRENT_INSTALLED_DIR`, and hard-coded DLL names for plugin loading. For new ports, grep likely consumers for optional lookups of the library and compare their builds with it preinstalled.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Ports must not be path dependent](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-not-be-path-dependent); PRs: [#53259](https://github.com/microsoft/vcpkg/pull/53259#discussion_r3731915033), [#23725](https://github.com/microsoft/vcpkg/pull/23725#issuecomment-1079296155)

### DEP-DRFT: Version update that leaves upstream dependency changes uncontrolled

- **Rule:** The violation is a version update that doesn't handle, in the same PR, the dependency changes between the old and new upstream release: new auto-detected or default-ON dependencies and changed option defaults left uncontrolled (DEP-PROB), newly vendored libraries not devendored (DEP-VEND), patches or options that controlled dependencies or devendored code dropped, or a declared dependency kept although its option is now off. Such an update makes a deterministic package environment-dependent.
- **Check:** Run `git diff <old-tag> <new-tag> -- CMakeLists.txt cmake/ meson* configure.ac third_party/`; look for new `find_package` calls, `AUTO` options, renamed or removed options still mapped by features, new bundled copies, and dependency-control patches deleted in the PR diff.
- **Severity:** high · **Scope:** port-update
- **Sources:** [Maintainer guide: Explicitly control dependencies](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#when-defining-features-explicitly-control-dependencies); PRs: [#52762](https://github.com/microsoft/vcpkg/pull/52762#issuecomment-4900061907), [#52491](https://github.com/microsoft/vcpkg/pull/52491#pullrequestreview-4535447370)

### DEP-SDK: System or SDK copy used instead of a vcpkg port

- **Rule:** The violation is a build that consumes a system or SDK copy of something vcpkg provides or can reasonably add instead of declaring and using the port; a port turned into an empty stub deferring to the system; or dependencies dropped or functionality disabled just to pass CI instead of adding the missing ports first. Users who want system libraries use empty overlay ports, and build time is no excuse because binary caching mitigates it. System copies make results machine-dependent. Display-server and desktop-integration libraries on non-Windows desktops follow DEP-SYS.
- **Check:** Look for configure logs resolving packages from /usr, system lib dirs, or the macOS SDK for things vcpkg ships, wrappers pointing at `CMAKE_OSX_SYSROOT`, `VCPKG_POLICY_EMPTY_PACKAGE` or early `return()` under platform conditions, and PRs removing dependencies or adding `-DWITH_X=OFF` only to fix builds.
- **Severity:** high · **Scope:** all
- **Sources:** [CMake integration: VCPKG_PREFER_SYSTEM_LIBS](https://learn.microsoft.com/vcpkg/users/buildsystems/cmake-integration#vcpkg_prefer_system_libs); PRs: [#51896](https://github.com/microsoft/vcpkg/pull/51896#pullrequestreview-4339559202), [#36585](https://github.com/microsoft/vcpkg/pull/36585#issuecomment-2022665474)

### DEP-NICH: Niche configuration added as a feature, port, option, or triplet

- **Rule:** The violation is a feature, port, option, or triplet added for a niche request: one user's or project's configuration, or experimental functionality that may disrupt non-preview functionality (preview features without API removals are allowed). The registry picks one configuration and may document overlay instructions, since every variant costs CI and maintenance. Port-local knobs consumers may need to change, such as OpenMP use or optional SIMD paths, aren't features: they get a portfile default overridable through a documented `<PORT>_*` triplet variable guarded by `if(NOT DEFINED ...)`. Graph-wide settings (target OS version, fast-math) are BLD-TRIP's, alternative backends DEP-NADD's, and variant ports such as CUDA-version builds NEW-COPY's.
- **Check:** Flag PRs adding features, ports, options, or triplets for one user's configuration, features that only change codegen or performance, and `experimental-*` or preview features that remove or change existing APIs. Overridable knobs use `if(NOT DEFINED <VAR>)` with an explanatory comment.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Recommended solutions](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#recommended-solutions); [Maintainer guide: Preview or beta features](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#a-feature-may-engage-preview-or-beta-functionality); PRs: [#38275](https://github.com/microsoft/vcpkg/pull/38275#issuecomment-2159396710), [#54379](https://github.com/microsoft/vcpkg/pull/54379#issuecomment-6087236244)

### DEP-DLVR: Feature that doesn't deliver what it advertises

- **Rule:** The violation is a feature that doesn't build and install what its description claims: it only adds a dependency, its option affects nothing built, or it lacks a dependency it needs (including features of dependencies or of the same port) or a runtime prerequisite; or a `port[core]` or `port[core,<feature>]` install whose configs reference targets of disabled features. Users and dependents requesting the feature then get missing functionality or packages they can't consume.
- **Check:** Install `port[core]` and `port[core,<feature>]`, diff the installed files, and consume each config. Read configure output for "disabled because X not found", built-but-uninstalled executables, and features overridden by hard-coded options (e.g. a tests feature passing `BUILD_TESTS=OFF`).
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#54225](https://github.com/microsoft/vcpkg/pull/54225#pullrequestreview-5397363147), [#25578](https://github.com/microsoft/vcpkg/pull/25578#issuecomment-1222091998)

### DEP-FUNC: Default install that isn't functional out of the box

- **Rule:** The violation is a port whose plain `vcpkg install <port>` doesn't give typical users a working library: a dummy or empty configuration instead of the platform's de facto backend (Schannel on Windows, Secure Transport on macOS, OpenSSL elsewhere), or a component without which the core can't build, link, or perform its basic task placed behind a feature instead of being enabled unconditionally. Backends such as TLS may be default features per DEP-DFLT, and users with other needs use overlay ports. Typical users otherwise get a library that can't do its basic job.
- **Check:** Inspect core and per-platform backend selection (`VCPKG_TARGET_IS_*`), confirm that the default install performs its basic task (e.g. TLS using system root certificates), and check that essential link libraries aren't feature-gated.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#46459](https://github.com/microsoft/vcpkg/pull/46459#discussion_r2258499975), [#52862](https://github.com/microsoft/vcpkg/pull/52862#discussion_r3625773224)

### DEP-BLAS: BLAS, LAPACK, or MPI implementation hard-coded instead of the meta-port's selection

- **Rule:** The violation is a port needing BLAS, LAPACK, or MPI that doesn't depend on the `blas`, `lapack`, or `mpi` meta-port and use its selection (`find_package(BLAS)`) but hard-codes a vendor such as OpenBLAS, Accelerate, or reference LAPACK; an implementation port installing into a meta-port's share directory; or a change to a meta-port's per-triplet selection made for one port, although that selection is a registry-wide decision. Mixed implementations cause ODR conflicts. Failing with a clear error on an unusable selection is not a violation.
- **Check:** Flag vcpkg.json dependencies on openblas or lapack-reference, options like `--with-blas=openblas` or `-DBLAS=<vendor>`, implementation ports writing `share/<meta-port>/` files, and PRs changing the per-triplet backend in ports/blas or ports/lapack.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Unique port attribution](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#unique-port-attribution-rule); PRs: [#46696](https://github.com/microsoft/vcpkg/pull/46696#discussion_r2248705220), [#50520](https://github.com/microsoft/vcpkg/pull/50520#issuecomment-4079893744)

### DEP-SYS: System dependency that is implicit or doesn't fail loudly when missing

- **Rule:** The violation is a system dependency that neither fails the build when missing nor is an opt-in feature, off and not auto-detected by default; or libraries or tools vcpkg can't provide, including host prerequisites such as autoconf, automake, and libtool (SCR-HOST), not announced by a `message()` near the top of portfile.cmake, before heavy work, that names only those and how to obtain them, without distribution detection or apt-only instructions for macOS-capable ports. Only polyfills and system-matched components (X11 via the x-port pattern) are empty packages deferring to the system. On Linux and other non-Windows desktops, display-server and desktop-integration libraries (X11 where the x-ports are not used, Wayland, xkbcommon, libdecor, GL/EGL/Vulkan drivers) may come from the system; probing for them is not a violation as long as the dependency is explicit (a feature or a documented requirement) and a missing library fails the build. Implicit system dependencies make results machine-dependent.
- **Check:** Look for portfile notes like "must be installed on the host system" while the build still succeeds without it; system-library auto-detection (speech-dispatcher, acl, ibus) left enabled; ports failing on clean hosts for missing autoconf-archive, xcb, or similar with no early message; messages listing vcpkg-provided ports, only apt commands for macOS-capable ports, or reads of /etc/os-release; new X11 ports restricted to `"supports": "windows"` instead of following the x-port pattern (system X11 unless the triplet sets `X_VCPKG_FORCE_VCPKG_X_LIBRARIES`).
- **Severity:** high · **Scope:** all
- **Sources:** [PR review checklist: c000012](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000012); [Maintainer guide: Explicitly control dependencies](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#when-defining-features-explicitly-control-dependencies); PRs: [#49486](https://github.com/microsoft/vcpkg/pull/49486#discussion_r2709766981), [#22642](https://github.com/microsoft/vcpkg/pull/22642#discussion_r788258433), [#26336](https://github.com/microsoft/vcpkg/pull/26336#issuecomment-1221014229)

### DEP-PYTH: Python dependency that doesn't match how the build uses Python

- **Rule:** The violation is a port that builds Python extension modules or bindings, links or embeds libpython, or loads vcpkg-built binaries into Python without depending on the `python3` port (e.g. using only `vcpkg_find_acquire_program(PYTHON3)` or a system interpreter), or a port that depends on `python3` only to run build scripts. The acquired or system interpreter is for scripts that need no extra modules and whose results don't depend on the target. Binaries loaded into Python only work reliably with vcpkg's python, while building Python just to run a script wastes build time.
- **Check:** Flag ports building bindings or linking libpython while only calling `vcpkg_find_acquire_program(PYTHON3)`, and vcpkg.json depending on python3 solely to run .py generators; ask why Python is needed.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#37931](https://github.com/microsoft/vcpkg/pull/37931#discussion_r1579627776), [#36585](https://github.com/microsoft/vcpkg/pull/36585#issuecomment-2010321478)

### DEP-PLAT: Platform-specific dependency without a platform qualifier

- **Rule:** The violation is a dependency that a port or feature needs only on some platforms, declared without a `"platform"` qualifier although the port or feature otherwise works everywhere; the port then pulls the dependency where it is unused and can't install where the dependency isn't supported. A dependency with a narrower `"supports"` than the port and its dependents is qualified only when needed just on those platforms; otherwise its port is fixed, or PLT-FEAT applies to a feature useless without it. Also violations: a feature mandatory on some platforms enforced with `message(FATAL_ERROR)` or duplicate per-platform features instead of a platform-qualified self-dependency (`"default-features": false`) the resolver selects, and platform- or linkage-limited functionality silently patched out instead of offered as a feature with its own `"supports"`.
- **Check:** Run `vcpkg install --dry-run` of the port and its dependents (including scripts/test_ports CI ports) per triplet, compare each dependency's `"supports"` with the port's, and flag portfile `FATAL_ERROR`s demanding a feature on some platform.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg.json reference: dependency platform](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#dependency-platform); [vcpkg.json reference: dependency features](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#dependency-features); PRs: [#54636](https://github.com/microsoft/vcpkg/pull/54636#discussion_r4370177413), [#46863](https://github.com/microsoft/vcpkg/pull/46863#discussion_r2266228011)

### DEP-FCHG: Feature removal, rename, or split that breaks dependents

- **Rule:** The violation is a removed, renamed, or split feature that breaks its users: `<port>[<feature>]` dependencies in ports/ not updated in the same PR; no empty no-op or alias feature ("kept for compatibility") although users may still request it; or existing functionality moved into a new feature while dependents that use it don't depend on that feature. Features that never worked can simply be removed. Otherwise manifests and upgrades break.
- **Check:** For vcpkg.json diffs deleting or renaming features, grep `ports/*/vcpkg.json` for dependencies on that feature. For new features carving out existing APIs (turbojpeg, `gtk3[wayland]`), check reverse dependencies' use of the moved API, e.g. with a CI run that keeps the new feature non-default.
- **Severity:** high · **Scope:** port-update
- **Sources:** PRs: [#28492](https://github.com/microsoft/vcpkg/pull/28492#issuecomment-1367266199), [#54986](https://github.com/microsoft/vcpkg/pull/54986#discussion_r4540857608)

### DEP-OBSL: Obsolete, upstream-unsupported, or broken-everywhere feature

- **Rule:** The violation is an added or kept feature that is obsolete, unsupported by upstream, or broken everywhere: it maps to an option upstream dropped or deems unsupported ("not recommended"), its dependencies have no vcpkg ports, it fails to build on every triplet, or its off state is broken. Such a feature is removed and the working setting hardcoded, preserving compatibility per DEP-FCHG; before dropping one as upstream "builtin", verify it isn't still optional. Broken features mislead users and become back-compat obligations.
- **Check:** Look for features that fail on every triplet (feature tests, ci.feature.baseline.txt entries covering all triplets), features mapped to options absent from or deprecated upstream, core builds failing because public headers need a feature, and feature sources pinned to stale branches.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#53590](https://github.com/microsoft/vcpkg/pull/53590#pullrequestreview-5061808363), [#45011](https://github.com/microsoft/vcpkg/pull/45011#issuecomment-2807316535)

### DEP-WHY: Feature without a compelling reason for users to choose it

- **Rule:** The violation is a feature users have no compelling reason to choose; features are justified by a heavy optional dependency, a platform limit, or real demand. This includes features mirroring every upstream option, re-exposing dependencies' features (except durable capabilities such as ssl), split-off dependency-free components that should be built unconditionally, and separate features per platform implementation instead of one feature with platform-qualified dependencies. Every feature multiplies untested configurations. An optional, non-default `test` feature is allowed (BLD-TEST); feature names are DEP-FNAM's and descriptions MAN-DESC's.
- **Check:** Compare features with upstream options; flag features for docs, coverage, ccache, or install toggles, features mass-generated from option lists, per-platform implementation features, and passthrough features that only forward a dependency's features.
- **Severity:** medium · **Scope:** all
- **Sources:** [PR review checklist: c000009](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000009); PRs: [#47321](https://github.com/microsoft/vcpkg/pull/47321#discussion_r2350968602), [#43540](https://github.com/microsoft/vcpkg/pull/43540#issuecomment-2624829657)

### DEP-UNUS: Unused declared dependency, or circular or upstream-unsupported coupling between ports

- **Rule:** The violation is a vcpkg.json dependency the build never consumes, or a feature or patch that creates circular or upstream-unsupported coupling between ports, such as a feature graph where `A[x]` depends on B, which depends on A. Unused dependencies cost every user build time and extra rebuilds; circular coupling can make feature combinations uninstallable. Dependencies or patches that work around another port's defects are PAT-WKRD's.
- **Check:** Flag new vcpkg.json dependencies never referenced by upstream sources or configure output (e.g. lz4 for dbus) and feature graphs where `A[x]` depends on B, which depends on A.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#35129](https://github.com/microsoft/vcpkg/pull/35129#issuecomment-1812932785), [#38712](https://github.com/microsoft/vcpkg/pull/38712#issuecomment-2112180645)

### DEP-TOOL: Unneeded executables built or installed outside a non-default tools feature

- **Rule:** The violation is a port that builds or installs executables the library doesn't need instead of putting useful ones behind a non-default `tools` feature and disabling the rest, especially tool targets probing undeclared dependencies; a `tools` feature listed in `default-features`; or a `port[tools]` feature for tools not produced by the same build as the library (separately built or prebuilt tools belong in their own port). Tools add build time, dependencies, and executable interfaces to every install.
- **Check:** Look for many executables in `bin/` or `tools/<port>/` without a tools feature, `BUILD_TOOLS`/`BUILD_UTILS`-style options left ON, tools features listed in `default-features`, and tool features that trigger a separate build or binary download.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Default features enable behaviors, not APIs](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#default-features-should-enable-behaviors-not-apis); PRs: [#49474](https://github.com/microsoft/vcpkg/pull/49474#pullrequestreview-3676768126), [#44761](https://github.com/microsoft/vcpkg/pull/44761#issuecomment-2779438350)

### DEP-HCV: Other packages' or tools' versions hard-coded by the port

- **Rule:** The violation is a value that the port sets in portfile options or its own patches and that must track another port's or tool's version, such as `-D<dep>_VERSION_*` definitions or toolchain or assembler versions, hard-coded instead of derived at build time and without a portfile comment explaining why the fixed value is safe so the next updater can re-check it. Overrides let users combine different port versions and registry updates move dependencies, so the value silently goes stale. Upstream version checks in build files are PAT-VCHK's.
- **Check:** Flag portfile options and port-added patch lines that contain literal versions of other packages, toolchains, or assemblers, and check for a portfile comment justifying each.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#25591](https://github.com/microsoft/vcpkg/pull/25591#discussion_r936125702), [#42437](https://github.com/microsoft/vcpkg/pull/42437#discussion_r1866779532)

### DEP-OLD: Dependency on an outdated variant of a multi-version library

- **Rule:** The violation is a port that depends on and tests with an older major variant of a library with co-existing variants (qt5 vs Qt 6, opencv3 vs opencv4) although upstream supports the current canonical one (Qt 6, opencv4), or that keeps patches existing only for the older variant. vcpkg tests one canonical configuration, so the old variant gets less testing and pulls a second variant into users' graphs.
- **Check:** Flag new or updated ports depending on `qt5-*` or opencv3 when upstream supports the current variant, and patches or `#if` blocks that exist only for an older variant.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Do not use features to implement alternatives](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-use-features-to-implement-alternatives); PRs: [#46422](https://github.com/microsoft/vcpkg/pull/46422#discussion_r2505938183), [#46399](https://github.com/microsoft/vcpkg/pull/46399#discussion_r2229558228)

### DEP-CDFP: CMAKE_DISABLE_FIND_PACKAGE for a widely used package that blocks nested lookups

- **Rule:** The violation is an optional CMake `find_package` controlled with `CMAKE_DISABLE_FIND_PACKAGE_<Pkg>` for a widely used package such as ZLIB, which also blocks `find_dependency` calls inside other dependencies' configs and can break the build, instead of `VCPKG_LOCK_FIND_PACKAGE_<Pkg>` mapped through `vcpkg_check_features`, which affects only the port's own non-nested lookups; or an enabled feature that neither requires nor locks the package, so a missing package doesn't fail loudly.
- **Check:** Look for `INVERTED_FEATURES` entries or options setting `CMAKE_DISABLE_FIND_PACKAGE_<Pkg>` for common packages in ports with many dependencies, and for enabled features that neither require nor lock the package.
- **Severity:** high · **Scope:** all
- **Sources:** [CMake integration: VCPKG_LOCK_FIND_PACKAGE_<Pkg>](https://learn.microsoft.com/vcpkg/users/buildsystems/cmake-integration#vcpkg_lock_find_package_pkg); PRs: [#49252](https://github.com/microsoft/vcpkg/pull/49252#discussion_r2674174771), [#27728](https://github.com/microsoft/vcpkg/pull/27728#discussion_r1019916515)

### DEP-FNAM: Feature not named after its capability in upstream's terms

- **Rule:** The violation is a new feature not named after the capability users get, in the terms upstream's options and documentation use (e.g. `dbpage-vtab` for `SQLITE_ENABLE_DBPAGE_VTAB`, `mp3`, `gui`, `ssl` rather than `openssl`, `ldap` rather than `winldap` or `openldap`): a name that only repeats a dependency's port name, names one library or platform variant, or invents unrelated terms. Users then can't find the feature. Established features named after dependencies aren't violations and aren't renamed just for this.
- **Check:** Compare each new feature name with the upstream option and documentation wording it toggles; flag names that only repeat a dependency's port name, name one library or platform variant (winldap vs openldap), or invent unrelated terms.
- **Severity:** low · **Scope:** all
- **Sources:** [PR review checklist: c000009](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000009); PRs: [#39424](https://github.com/microsoft/vcpkg/pull/39424#discussion_r1659607819), [#50136](https://github.com/microsoft/vcpkg/pull/50136#issuecomment-3949573174)

## BLD: Build configuration and build systems

### BLD-TEST: Tests, examples, benchmarks, or docs built by default

- **Rule:** The violation is a default build that compiles or runs upstream tests, examples, samples, benchmarks, demos, docs, or developer-only checks, including targets built but not installed, instead of turning them off through options (`BUILD_TESTING=OFF`, `*_BUILD_TESTS`/`*_EXAMPLES=OFF`, meson `-Dtests=disabled`) or, when no switch exists, a build patch. A failure that occurs only in test or example code is fixed by disabling that code, not by patching it (PAT-UNUS). An optional `test` feature is allowed when it isn't a default feature. These parts cost every user build time and dependencies.
- **Check:** OPTIONS lacking test/example/doc switches or relying on `PROJECT_IS_TOP_LEVEL` defaults; logs compiling tests or examples, running doxygen or `gtest_discover_tests`; installed `*_test` executables; `file(REMOVE)` of built binaries instead of not building them; a `test` feature in `"default-features"`.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Do not build tests/docs/examples by default](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-build-testsdocsexamples-by-default); PRs: [#52723](https://github.com/microsoft/vcpkg/pull/52723#pullrequestreview-4642006552), [#54581](https://github.com/microsoft/vcpkg/pull/54581#pullrequestreview-5620277460)

### BLD-LINK: Linkage not controlled by the triplet, or both linkages installed

- **Rule:** The violation is a port that doesn't build and install exactly one variant selected by `VCPKG_LIBRARY_LINKAGE` (through `BUILD_SHARED_LIBS` or options computed from it): both static and shared libraries installed, names that differ only by variant left un-unified, DLLs in static triplets deleted or permitted with `VCPKG_POLICY_DLLS_IN_STATIC_LIBRARY` instead of not being built, or a dependency made to install both kinds for another port. When upstream builds both, the fix is a minimal patch (`EXCLUDE_FROM_ALL` plus a conditional install). The policy is acceptable, with an explaining comment, only for components that can only be DLLs (plugins) on dynamic-CRT static triplets (BLD-SCRT). vcpkg makes one linkage available at a time; a second variant lets consumers link a kind the triplet didn't request.
- **Check:** Both static and shared artifacts of one library (`foo.lib` plus `foo_static.lib`, `.a` plus `.so`); hard-coded `*_BUILD_SHARED`/`*_BUILD_STATIC` options; post-build "DLLs should not be present in a static build"; portfiles deleting `*.dll` or a non-empty `bin/` only for static linkage (removing a `bin/` that is empty or holds nothing users need is fine, LAY-DEL); the policy without a plugin-only reason.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Choose either static or shared binaries](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#only-static-or-shared); [Policies: VCPKG_POLICY_DLLS_IN_STATIC_LIBRARY](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_dlls_in_static_library); PRs: [#48327](https://github.com/microsoft/vcpkg/pull/48327#pullrequestreview-3879541572), [#36836](https://github.com/microsoft/vcpkg/pull/36836#issuecomment-1987686208)

### BLD-WEAS: `WINDOWS_EXPORT_ALL_SYMBOLS` added, or export-less library built as a Windows DLL

- **Rule:** The violation is `CMAKE_WINDOWS_EXPORT_ALL_SYMBOLS` or `WINDOWS_EXPORT_ALL_SYMBOLS` added through options, patches, or port CMakeLists when upstream doesn't already use it; a library without `__declspec` or `.def` exports built as a Windows DLL, including DLLs accepted with `VCPKG_POLICY_DLLS_WITHOUT_LIBS`/`VCPKG_POLICY_DLLS_WITHOUT_EXPORTS`; huge export-annotation patches carried instead of reporting the missing exports upstream; or linkage restricted on every platform for this Windows-only problem. Such libraries don't support Windows DLLs and use `if(VCPKG_TARGET_IS_WINDOWS) vcpkg_check_linkage(ONLY_STATIC_LIBRARY) endif()`, so other platforms keep shared builds. Export-all interacts poorly with C++ templates and breaks certain compiler features, and DLLs without exports can't be linked.
- **Check:** grep portfile, patches, and port CMakeLists for `WINDOWS_EXPORT_ALL_SYMBOLS`; post-build "DLLs were built without any exports" or missing import libraries; new `VCPKG_POLICY_DLLS_WITHOUT_*` lines; unconditional `ONLY_STATIC_LIBRARY` or an extra `-DBUILD_SHARED_LIBS=OFF` justified by dllexport problems.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Do not add CMAKE_WINDOWS_EXPORT_ALL_SYMBOLS](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-add-cmake_windows_export_all_symbols); [Policies: VCPKG_POLICY_DLLS_WITHOUT_EXPORTS](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_dlls_without_exports); PRs: [#50047](https://github.com/microsoft/vcpkg/pull/50047#discussion_r2819236483), [#43073](https://github.com/microsoft/vcpkg/pull/43073#issuecomment-2569566042)

### BLD-HOST: Build-time tools or helpers not taken from the host

- **Rule:** The violation is a build-time tool or script not provided for the host: a tool or helper dependency (vcpkg-cmake, vcpkg-cmake-config, vcpkg-tool-* ports, generators such as gperf or ragel) without `"host": true`, even when platform-qualified; a called vcpkg helper whose providing port isn't declared; in cross builds (`VCPKG_CROSSCOMPILING`), code generators or protoc-like compilers not taken from a `"host": true` dependency (often the port itself) under `${CURRENT_HOST_INSTALLED_DIR}/tools` and passed explicitly (`-D<TOOL>_EXECUTABLE`, meson `ADDITIONAL_BINARIES`); target binaries run during cross builds; or host tools built via ExternalProject, an assumed `CC=gcc`, or `uname` detection. Helper ports depend on other helper ports without host, and native builds may build and run tools in-tree. Otherwise cross builds fail: arm64-android binaries can't run on the build machine.
- **Check:** Cross-build (arm64-android, arm64-windows, x86-windows on x64) and look for missing `VCPKG_CROSSCOMPILING` branches or self host dependency, `add_custom_command` running build-tree tools, and `CURRENT_HOST_INSTALLED_DIR` paths without a matching host dependency; tool or helper ports in `"dependencies"` without `"host": true`; helper calls such as `vcpkg_cmake_configure` without the matching helper dependency; "Exec format error" or unsupported-triplet failures in cross-compiling CI jobs. In native builds, DLL load failures (0xc0000135) of in-tree tools need dependency `bin` dirs on PATH.
- **Severity:** high · **Scope:** all
- **Sources:** [Host dependencies: Producing](https://learn.microsoft.com/vcpkg/users/host-dependencies#producing); [vcpkg.json: dependency host](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#dependency-host); [Variables: VCPKG_CROSSCOMPILING](https://learn.microsoft.com/vcpkg/maintainers/variables#vcpkg_crosscompiling); [Authoring script ports](https://learn.microsoft.com/vcpkg/maintainers/authoring-script-ports#how-do-they-work); [Maintainer guide: Avoid deprecated helper functions](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#avoid-deprecated-helper-functions); PRs: [#37950](https://github.com/microsoft/vcpkg/pull/37950#discussion_r1553783094), [#29003](https://github.com/microsoft/vcpkg/pull/29003#discussion_r1081764643), [#55005](https://github.com/microsoft/vcpkg/pull/55005#pullrequestreview-5867883796)

### BLD-CMPL: Compiler or toolchain chosen by the port instead of the triplet

- **Rule:** The violation is a port that doesn't compile with the C/C++ compilers and toolchain vcpkg derives from the triplet or chainloaded toolchain: it sets `CC`/`CXX` or `CMAKE_<LANG>_COMPILER`, includes toolchain files, sets `VCPKG_CHAINLOAD_TOOLCHAIN_FILE` or `CMAKE_CROSSCOMPILING`, or forces clang, clang-cl, or MinGW. A downloaded compiler is acceptable only as an assembler or when it produces no installed binaries. A library that builds only with clang fails with a clear configure-time diagnostic plus a commented CI baseline entry (CI-SUPP) instead of switching compilers. The compiler is the user's choice; binaries from another compiler can be ABI-incompatible with the user's toolchain.
- **Check:** Portfiles, patches, or upstream CMake setting compilers (`CC=gcc`, clang paths), downloading LLVM/GCC, `include()`-ing toolchain files, passing `-DCMAKE_CROSSCOMPILING`, or using `vcpkg_find_acquire_program(CLANG)` beyond ASM; `vcpkg_find_fortran` silently switching a Windows build's C/C++ to MinGW; clang-only ports without the configure-time error or the baseline comment.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg_find_fortran](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_find_fortran); PRs: [#29032](https://github.com/microsoft/vcpkg/pull/29032#discussion_r1081872010), [#43858](https://github.com/microsoft/vcpkg/pull/43858#issuecomment-2670740031)

### BLD-CRT: Binaries not using the triplet's C runtime, or mismatched debug and release binaries

- **Rule:** The violation is a binary that doesn't use the CRT the triplet requests (`/MD` vs `/MT`, the debug CRT for debug builds) or its architecture: upstream code that hard-codes `/MT` or `/MD`, forces `CMAKE_MSVC_RUNTIME_LIBRARY`, or overwrites `CMAKE_<LANG>_FLAGS` left unpatched; `VCPKG_CRT_LINKAGE` values passed as `CMAKE_MSVC_RUNTIME_LIBRARY`; a static standard library (`-static-libstdc++`) chosen per port; or CRT and architecture post-build checks silenced with policies. A mismatch between the numbers of debug and release binaries (unless the triplet builds release only) hidden by copying release binaries into `debug/` (wrong CRT) or by `VCPKG_POLICY_MISMATCHED_NUMBER_OF_BINARIES` without a real reason is also a violation. Runtime linkage is a triplet setting; mixed runtimes cause link errors and runtime failures in consumers.
- **Check:** Post-build errors about inconsistent or invalid CRT linkage, outdated dynamic CRT, incorrect architecture, or "Mismatching number of debug and release binaries"; `dumpbin /directives`; upstream `string(REPLACE "/MD" "/MT" ...)`; portfiles copying `lib/` into `debug/lib`; new `VCPKG_POLICY_ALLOW_OBSOLETE_MSVCRT`, `VCPKG_POLICY_SKIP_ARCHITECTURE_CHECK`, or `VCPKG_POLICY_MISMATCHED_NUMBER_OF_BINARIES`; exported `-static-libgcc`/`-static-libstdc++`.
- **Severity:** high · **Scope:** all
- **Sources:** [Triplets: VCPKG_CRT_LINKAGE](https://learn.microsoft.com/vcpkg/users/triplets#vcpkg_crt_linkage); [Policies: VCPKG_POLICY_ALLOW_OBSOLETE_MSVCRT](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_allow_obsolete_msvcrt); [Policies: VCPKG_POLICY_SKIP_ARCHITECTURE_CHECK](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_skip_architecture_check); [Policies: VCPKG_POLICY_MISMATCHED_NUMBER_OF_BINARIES](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_mismatched_number_of_binaries); PRs: [#34123](https://github.com/microsoft/vcpkg/pull/34123#issuecomment-1760348845), [#50058](https://github.com/microsoft/vcpkg/pull/50058#discussion_r2830735078), [#24804](https://github.com/microsoft/vcpkg/pull/24804#issuecomment-1178632049)

### BLD-SCRT: DLLs built against a static CRT, or `ONLY_DYNAMIC_LIBRARY` without `!(static & staticcrt)`

- **Rule:** The violation is a port that produces DLLs against a static CRT, e.g. by switching `VCPKG_LIBRARY_LINKAGE` to dynamic itself (BLD-VCL); only a user's custom triplet may request that combination. For a port calling `vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)`, the violation is a missing `!(static & staticcrt)` in `"supports"`, a ci.baseline entry instead, or the term widened to `!static` (vcpkg_check_linkage safely switches static-library, dynamic-CRT triplets to dynamic) or `!staticcrt` (excludes explicit dynamic-library, static-CRT triplets); `!staticcrt` fits only ports that truly force the dynamic CRT (`ONLY_DYNAMIC_CRT`, prebuilt /MD binaries). A component that can only be a DLL (e.g. a plugin) is acceptable in static triplets with a dynamic CRT. Each DLL against a static CRT carries its own CRT state, and without the `supports` term users fail late instead of early.
- **Check:** CI error "Refusing to build unexpected dynamic library against the static CRT"; `ONLY_DYNAMIC_LIBRARY` or DLL-only prebuilt binaries vs `"supports"`; `<port>:x64-windows-static=fail` baseline entries; portfiles or triplets combining dynamic `VCPKG_LIBRARY_LINKAGE` with static `VCPKG_CRT_LINKAGE`; plugin DLLs in x64-windows-static; the identifier is `staticcrt`, not `static-crt`.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg_check_linkage: Notes](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_check_linkage#notes); [vcpkg_check_linkage: ONLY_DYNAMIC_LIBRARY](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_check_linkage#only_dynamic_library); PRs: [#52127](https://github.com/microsoft/vcpkg/pull/52127#pullrequestreview-4432054160), [#32603](https://github.com/microsoft/vcpkg/pull/32603#issuecomment-1646223076), [#42456](https://github.com/microsoft/vcpkg/pull/42456#discussion_r1868515585)

### BLD-VCL: Linkage restricted other than by a justified `vcpkg_check_linkage` call

- **Rule:** The violation is a port that sets `VCPKG_LIBRARY_LINKAGE` itself; restricts linkage through `"supports"` terms such as `static` or allowlists of static configurations (the only linkage term that belongs there is `!(static & staticcrt)` for `ONLY_DYNAMIC_LIBRARY`, BLD-SCRT); calls `vcpkg_check_linkage(ONLY_STATIC_LIBRARY|ONLY_DYNAMIC_LIBRARY)` without a concrete technical reason such as upstream always building one kind or a DLL-only redistributable (ABI or SDK preferences, CRT-based heuristics, and speculative licensing don't qualify); or silently delivers the other kind when upstream forces one instead of calling `vcpkg_check_linkage` near the top. The triplet chooses linkage, and users needing other combinations use per-port triplet customization. `vcpkg_check_linkage` builds the supported kind with a note; a `static` term changes nothing in the build and, for ports used as host dependencies, excludes Windows, whose host triplets are dynamic.
- **Check:** `set(VCPKG_LIBRARY_LINKAGE ...)` in portfiles; `"supports"` containing `static` or allowlists of static configurations for ports whose only limitation is linkage; `vcpkg_check_linkage` without a stated reason or although upstream has shared-library rules; upstream hard-coding `add_library(... STATIC|SHARED)` with no matching `vcpkg_check_linkage`; dynamic-triplet packages containing only static libraries.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg_check_linkage](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_check_linkage); [PR review guide: criterion 17](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); [Triplets: Per-port customization](https://learn.microsoft.com/vcpkg/users/triplets#per-port-customization); [vcpkg_check_linkage: ONLY_STATIC_LIBRARY](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_check_linkage#only_static_library); PRs: [#53275](https://github.com/microsoft/vcpkg/pull/53275#pullrequestreview-4887492417), [#47673](https://github.com/microsoft/vcpkg/pull/47673#issuecomment-3373411074), [#23827](https://github.com/microsoft/vcpkg/pull/23827#discussion_r930409972)

### BLD-TRIP: Triplet-owned or graph-wide setting hard-coded, re-derived, or exposed as a feature by the port

- **Rule:** The violation is a port that hard-codes, re-derives (vswhere, `VCPKG_PLATFORM_TOOLSET`), or exposes as features settings that the triplet or toolchain owns or that must match across the dependency graph: target OS version, CPU ISA, optimization and fast-math, CUDA architectures, emscripten threading, `/clr`, ABI-wide switches such as a Qt namespace, `MACOSX_DEPLOYMENT_TARGET`, `CMAKE_SYSTEM_PROCESSOR`, the Visual Studio instance. The triplet decides these; users customize them through custom triplets, `VCPKG_CMAKE_CONFIGURE_OPTIONS`, or per-port triplet logic. Documented `<PORT>_<CPUTHING>` triplet variables are tolerated. Values that differ across the graph break ABI compatibility, and ISA choices the user didn't make fail on other CPUs. Build-machine autodetection is BLD-MACH's.
- **Check:** Features or options mapping to compiler flags (avx2, fast-math, CUDA architectures; fftw3-style CPU features are tolerated precedent); CPU extensions on by default rather than via documented `<PORT>_<CPUTHING>` triplet variables; `-DCMAKE_SYSTEM_PROCESSOR`, `MACOSX_DEPLOYMENT_TARGET`, other target-OS-version settings, or vswhere logic in portfiles or patches.
- **Severity:** high · **Scope:** all
- **Sources:** [Triplets: Per-port customization](https://learn.microsoft.com/vcpkg/users/triplets#per-port-customization); [Triplets: VCPKG_CMAKE_CONFIGURE_OPTIONS](https://learn.microsoft.com/vcpkg/users/triplets#vcpkg_cmake_configure_options); [Maintainer guide: Portfiles are run in Script Mode](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#portfiles-are-run-in-script-mode); PRs: [#46540](https://github.com/microsoft/vcpkg/pull/46540#issuecomment-3225621271), [#48132](https://github.com/microsoft/vcpkg/pull/48132#discussion_r2492263405)

### BLD-SYST: Build tool taken from the build machine instead of from vcpkg

- **Rule:** The violation is a build tool or interpreter that vcpkg can provide (pkg-config, SWIG, python3, perl, bison) taken from PATH, a CI image, or a helper port's side effects instead of from vcpkg (`vcpkg_find_acquire_program`, a host tool port, or a hash-pinned per-host download) with its path passed explicitly (e.g. `-DPKG_CONFIG_EXECUTABLE`) and vcpkg's copy prepended to PATH so system copies can't win; or `PKG_CONFIG_PATH` or `--prefix` set by hand, although the make and meson helpers manage them per configuration. Default builds must work with what vcpkg provides; otherwise they fail or differ on clean machines. Host prerequisites vcpkg doesn't provide, such as autoconf, automake, and libtool, follow DEP-SYS.
- **Check:** `find_program` for tools without acquisition; "Could NOT find PkgConfig/SWIG" on clean machines; `set(ENV{PKG_CONFIG_PATH} ...)` in portfiles; logs using `/usr/bin` tools; ports expecting a specific Python from `vcpkg_find_acquire_program(PYTHON3)` instead of the python3 port.
- **Severity:** high · **Scope:** all
- **Sources:** [PR review checklist: c000012](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000012); [Host dependencies: Consuming](https://learn.microsoft.com/vcpkg/users/host-dependencies#consuming); PRs: [#28693](https://github.com/microsoft/vcpkg/pull/28693#issuecomment-1377998275), [#41871](https://github.com/microsoft/vcpkg/pull/41871#discussion_r1824298851)

### BLD-MACH: Build result that depends on the build machine

- **Rule:** The violation is package content that depends on more than the triplet and declared inputs: `-march=native` or build-machine CPU autodetection not pinned to a deterministic setting, environment variables selecting options, or probing the machine for optional SDKs; or a build that doesn't run unattended and waits for input. Binary caches share results across machines and untracked inputs aren't part of the ABI hash, so cached packages differ by machine or fail on other CPUs, and prompting builds hang. Which ISA to target is the triplet's decision (BLD-TRIP); downloads during configure or build are SRC-BTDL's.
- **Check:** `$ENV{...}` selecting options; `-march=native`/`-mtune=native` or host-CPU detection in upstream CMake or patches; ISA-autodetecting options (e.g. `AVX_TYPE`) left unset; configure scripts that prompt.
- **Severity:** high · **Scope:** all
- **Sources:** [Binary caching: ABI hash](https://learn.microsoft.com/vcpkg/reference/binarycaching#abi-hash); PRs: [#40868](https://github.com/microsoft/vcpkg/pull/40868#issuecomment-2348306503), [#54636](https://github.com/microsoft/vcpkg/pull/54636#discussion_r4488536756)

### BLD-STD: C++ standard forced on consumers or set without need

- **Rule:** The violation is a port that can't tolerate mixed C++ standards in one link; sets `CMAKE_CXX_STANDARD` in the portfile without a demonstrated need; pushes a standard onto consumers beyond what the API requires, such as `-std=` or `/std:` flags in exported targets or `.pc` Cflags; offers features that select the standard (`cxx17`, `cxx20`; an upstream minimum standard is not a feature); or has an ABI that depends on the standard used without recording that choice in the installed files. The standard is the user's toolchain or triplet choice: adding a dependency mustn't silently change the consumer's standard, and pkg-config can't reconcile conflicting standard flags. A consumer that must select a standard itself, or missing standard metadata, is not a violation.
- **Check:** `-DCMAKE_CXX_STANDARD=` in portfile options; patches adding `cxx_std_XX` usage requirements or standard detection; PRs "enabling C++20" to fix one user's link error; `-std` or `/std:` flags in exported targets or `.pc` files; features named `cxx17`/`cxx20`/`std-*`; public headers whose ABI follows `__cplusplus` without a recorded build choice.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#21942](https://github.com/microsoft/vcpkg/pull/21942#discussion_r785233302), [#25855](https://github.com/microsoft/vcpkg/pull/25855#issuecomment-1212433461)

### BLD-WKRD: Workaround applied beyond the target that needs it, or added for broken toolchains or vcpkg non-goals

- **Rule:** The violation is a workaround not conditioned on the platform or toolchain that needs it (e.g. a MinGW-only link fix applied everywhere) that pessimizes mainstream targets, such as by disabling SIMD globally; a patch for an incorrect custom toolchain, a broken platform linker, or a bug in a user-installed tool (e.g. Homebrew CMake) that doesn't reproduce with a correct toolchain; or a port, feature, option, patch, or toolchain change serving an explicit vcpkg non-goal: Windows XP targets (or proxies such as `mingw & x86`), invented target-OS-version settings (the triplet decides the target OS version, BLD-TRIP), or default Windows toolchain flags changed to mix native and /clr builds. Users fix their own toolchain, which has hooks for such settings; non-goal needs belong in custom triplets, toolchains, or overlay ports. These changes degrade mainstream builds and add maintenance for unsupported setups.
- **Check:** Unconditional `-D<X>=OFF` or disabled assembly added for one triplet's failure; options chosen for legacy OS support; `_WIN32_WINNT` values for XP, XP-named features or options, platform expressions used as OS-version proxies; toolchain or triplet edits removing default flags for /clr; patches justified only by a custom toolchain, FreeBSD linker, or tool bug (e.g. `NO_CMAKE_FIND_ROOT_PATH` additions, backported CMake modules).
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#48512](https://github.com/microsoft/vcpkg/pull/48512#issuecomment-3614902616), [#25761](https://github.com/microsoft/vcpkg/pull/25761#discussion_r920705181), [#46863](https://github.com/microsoft/vcpkg/pull/46863#issuecomment-4299859408)

### BLD-DLLX: Export macro for `__declspec(dllexport)` exposed to consumers

- **Rule:** The violation is a macro that switches declarations to `__declspec(dllexport)` (`FOO_EXPORTS`, `FOO_BUILD_DLL`) defined as a PUBLIC or INTERFACE compile definition or in installed metadata instead of as a PRIVATE compile definition of the library, or an installed header that applies dllexport without such a guard. Consumers then see dllexport instead of dllimport declarations, which causes link errors (e.g. for exported data) and wrong exports in their own binaries.
- **Check:** `target_compile_definitions(<lib> PUBLIC|INTERFACE ...EXPORTS...)` in patches or port-supplied CMakeLists; export macros in exported `INTERFACE_COMPILE_DEFINITIONS` or `.pc` Cflags; installed headers with unguarded dllexport.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#34517](https://github.com/microsoft/vcpkg/pull/34517#discussion_r1361183615), [#33679](https://github.com/microsoft/vcpkg/pull/33679#discussion_r1357831771)

### BLD-PDB: Release debug information removed, or /Z7 replaced with /Zi without installed PDBs

- **Rule:** The violation is a port that strips release debug information, or replaces MSVC `/Z7` with `/Zi` (e.g. to shrink static libraries) without unique per-target PDB names (`/Fd`) and the PDBs installed beside `lib/*.lib` and `debug/lib/*.lib`. vcpkg uses `/Z7` deliberately because static-library builds mishandle PDBs (colliding default names such as `vc140.pdb`). Users need to symbolize crash dumps even from release builds.
- **Check:** `string(REPLACE "/Z7" "/Zi" ...)`, `CMAKE_MSVC_DEBUG_INFORMATION_FORMAT` changes, or debug-info stripping in portfiles or patches; static packages lacking `.pdb` files next to their `.lib` files after such changes.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#53025](https://github.com/microsoft/vcpkg/pull/53025#issuecomment-5060170126), [#53401](https://github.com/microsoft/vcpkg/pull/53401#discussion_r3779573380)

### BLD-STB: Single-TU implementation of an stb-style library left to consumers

- **Rule:** The violation is a port of a library whose headers require exactly one translation unit to define an implementation macro (e.g. `*_IMPLEMENTATION` in stb-style or metal-cpp headers) that tells consumers to define it instead of compiling the implementation once into an installed library, unless upstream documents a different usage model. If two dependents in one link each define it, linking fails with duplicate symbols.
- **Check:** Usage text or docs telling consumers to `#define *_IMPLEMENTATION` in one source file; new header-only ports of such libraries.
- **Severity:** high · **Scope:** new-port
- **Sources:** PRs: [#51353](https://github.com/microsoft/vcpkg/pull/51353#discussion_r3134128791), [#24804](https://github.com/microsoft/vcpkg/pull/24804#discussion_r886047872)

### BLD-FORC: Duplicate-symbol link errors forced past with /FORCE:MULTIPLE

- **Rule:** The violation is `/FORCE:MULTIPLE` or a similar duplicate-symbol suppression added through patches, `target_link_options`, or flags to make a build, typically a static Windows one, link, instead of fixing the duplicate definitions or the dependency setup behind the actual linker error. Forcing past duplicate definitions is almost certainly unsafe: the binary silently uses one of the conflicting definitions.
- **Check:** grep portfile.cmake and patches for `/FORCE:MULTIPLE` or similar duplicate-symbol suppressions (e.g. `-Wl,--allow-multiple-definition`).
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#50698](https://github.com/microsoft/vcpkg/pull/50698#discussion_r3003917526)

### BLD-BSYS: vcpkg-written replacement for upstream's build system

- **Rule:** The violation is a port that doesn't build with upstream's build system (CMake when upstream offers several) configured with options and minimal patches, but with a vcpkg-written CMakeLists.txt, a CMake-only fork, or a wrapper that just runs make/nmake. Where the maintainer guide's allowance for rewriting unusual build systems into CMake applies, a replacement that isn't minimal and concrete (globbed sources, version from the portfile) or doesn't match upstream's install layout, names, and interface is also a violation. Replacements must be resynchronized with upstream on every update.
- **Check:** New `ports/<port>/CMakeLists.txt` copied into `SOURCE_PATH` although upstream ships CMake, Meson, or autotools; `vcpkg_install_msbuild` despite upstream CMake; hard-coded `VERSION`, GNUInstallDirs boilerplate, helper scripts, or custom platform-suffix logic in port-supplied build files.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Prefer using CMake](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#prefer-using-cmake); [Maintainer guide: Prefer options over patching](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#prefer-options-over-patching); PRs: [#48052](https://github.com/microsoft/vcpkg/pull/48052#issuecomment-3477477118), [#48344](https://github.com/microsoft/vcpkg/pull/48344#issuecomment-3559805456)

### BLD-FIND: Dependencies found outside their canonical find_package or pkg-config interfaces

- **Rule:** The violation is a build script or patch that finds a dependency outside its canonical interface. For CMake that is `find_package` with the exact installed package name, REQUIRED when mandatory, inside the owning feature's condition: module mode for packages CMake ships Find modules for (e.g. OpenMP, ZLIB), CONFIG only for packages that ship configs. For pkg-config it is `<PREFIX>_LINK_LIBRARIES` (`IMPORTED_TARGET` only for targets that aren't exported, INT-NPC) or `PKG_CHECK_MODULES` in autotools builds, preferring the dependency's CMake config when it ships one. Violations include `include(Find<X>)`, `find_library` chains, hard-coded HINTS, include paths or flags these interfaces don't provide, new or project-bundled Find modules for dependencies that install configs, patches to lookups that already work under vcpkg, and `VCPKG_*` variables or vcpkg paths in upstream code. These bypass vcpkg wrappers and transitive static requirements; linking the found targets is INT-RAW's.
- **Check:** `include(Find*)`; `${X_LIBRARIES}` from `pkg_check_modules`; `AC_SEARCH_LIBS` with hard-coded or debug-suffixed names; case-mismatched CONFIG package names; `find_package(OpenMP CONFIG)` or other forced CONFIG for module-only packages; working CONFIG lookups moved to modules; custom `find_path`/`find_library` blocks replacing `find_package`; new or project-bundled `Find*.cmake` for config-providing dependencies; one package resolved through both module and config; `#include` paths not backed by the dependency's `.pc` Cflags or `INTERFACE_INCLUDE_DIRECTORIES`; patches referencing `VCPKG_*` or vcpkg_installed.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#40597](https://github.com/microsoft/vcpkg/pull/40597#issuecomment-2348010550), [#49802](https://github.com/microsoft/vcpkg/pull/49802#issuecomment-3851268234), [#52429](https://github.com/microsoft/vcpkg/pull/52429#issuecomment-4736316036)

### BLD-WERR: Warnings-as-errors left enabled, or warning flags added

- **Rule:** The violation is a port that adds warning levels (`/W4`, `-Wall`) or warnings-as-errors (`/WX`, `-Werror`); leaves upstream warnings-as-errors on instead of turning it off through an option or minimal patch; removes an existing no-werror patch because current CI passes; or patches code or silences individual (e.g. deprecation) warnings where disabling `-Werror` would do. Warnings that may reveal real bugs are cited when `-Werror` is disabled. vcpkg's toolchain matrix and future compilers add warnings users can't fix, so warnings-as-errors breaks builds that would otherwise succeed.
- **Check:** `-Werror`, `/WX`, `CMAKE_COMPILE_WARNING_AS_ERROR`, `*_WARNINGS_AS_ERRORS=ON`, or `/W4` in upstream files, patches, or logs (C2220 "warning treated as an error"); PRs removing disable-werror patches or adding `-Wno-*` while `-Werror` stays.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#54692](https://github.com/microsoft/vcpkg/pull/54692#issuecomment-6427206457), [#41877](https://github.com/microsoft/vcpkg/pull/41877#discussion_r1824106562)

### BLD-HAND: Configure, make, nmake, or ninja run by hand instead of through vcpkg's helpers

- **Rule:** The violation is configure, make, nmake, or ninja run by hand or in per-configuration loops instead of through vcpkg's helpers (`vcpkg_make_configure`/`vcpkg_make_install` from vcpkg-make, `vcpkg_install_nmake`, the CMake and meson helpers; `vcpkg_configure_make`/`vcpkg_install_make` only in ports not yet converted to vcpkg-make), guessed `--host`/`--cross-prefix` values, or helper-set `CC`/`CCAS`/`CXX` overridden with `VCPKG_DETECTED_*` values. Plain Makefiles are wrapped so a helper drives them, and broken configure checks are bypassed with `ac_cv_*` cache variables. Without the helpers, the triplet's compilers, flags, CRT, and both build types don't reach the build.
- **Check:** `execute_process`/`vcpkg_execute_*` running configure, make, nmake, or ninja directly; `ENV{CC}` assignments; options such as `CCAS=${VCPKG_DETECTED_CMAKE_C_COMPILER}`; triplet flags missing from build logs; manual clean steps between configurations.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#29374](https://github.com/microsoft/vcpkg/pull/29374#discussion_r1166280636), [#46287](https://github.com/microsoft/vcpkg/pull/46287#discussion_r2186772620)

### BLD-RACE: Parallel-configure race left unfixed or hidden by serialization

- **Rule:** The violation is a race between vcpkg's parallel debug and release configure steps, which share one source tree, left unfixed or hidden by serialization: an upstream configure that writes into the source tree, where that can't be turned off, without `DISABLE_PARALLEL_CONFIGURE`; per-configuration state or outputs written into the source tree or parent directories (`add_subdirectory(../x)`) instead of being patched into the binary directory; fixed instead of unique temporary paths; or `DISABLE_PARALLEL`, `-j1`, `DISABLE_PARALLEL_INSTALL`, or `WINDOWS_USE_MSBUILD` without a diagnosed race or genuine project requirement. Races cause intermittent failures or mixed configuration outputs; blanket serialization slows every build and hides the real bug.
- **Check:** `configure_file`/`file(WRITE)` into `CMAKE_SOURCE_DIR`; "Permission denied" or missing-file configure errors; intermittent failures on many-core machines; fixed `/tmp` or mount-point paths; `DISABLE_PARALLEL*`, `-j1`, or `WINDOWS_USE_MSBUILD` without a stated diagnosis.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg_cmake_configure: DISABLE_PARALLEL_CONFIGURE](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_cmake_configure#disable_parallel_configure); PRs: [#46399](https://github.com/microsoft/vcpkg/pull/46399#issuecomment-3066513700), [#49397](https://github.com/microsoft/vcpkg/pull/49397#pullrequestreview-3748120825)

### BLD-AUTO: Generated autotools files patched, or regeneration not left to the helper

- **Rule:** The violation is a patch to generated `configure` or `Makefile.in` instead of `configure.ac`, `Makefile.am`, or m4 inputs; autoreconf run by the port instead of through the helper (`vcpkg_make_configure(... AUTORECONF)`, or `AUTOCONFIG` in legacy `vcpkg_configure_make`); or that option removed while such patches exist, so the patches have no effect or make regenerates files unpredictably. In ports not yet converted to vcpkg-make, `vcpkg_configure_make` cross builds without `AUTOCONFIG` need `DETERMINE_BUILD_TRIPLET`, and MSVC `ar-lib`/`compile` probe failures need `USE_WRAPPERS`; `vcpkg_make_configure` determines the build triplet and applies the MSVC wrappers by default. Existing `vcpkg_configure_make` code is not a violation by itself.
- **Check:** Patch hunks editing `configure` or `Makefile.in`; `autoreconf`/`autogen.sh` run via `vcpkg_execute_*`; `AUTORECONF`/`AUTOCONFIG` removed while `*.am` or `configure.ac` patches remain; "ar-lib: unknown action specified" in Windows static logs.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg_configure_make: AUTOCONFIG](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_configure_make#autoconfig); [vcpkg_make_configure: AUTORECONF](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_make_configure#autoreconf); [vcpkg_configure_make: USE_WRAPPERS](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_configure_make#use_wrappers); PRs: [#31607](https://github.com/microsoft/vcpkg/pull/31607#discussion_r1231898777), [#39050](https://github.com/microsoft/vcpkg/pull/39050#discussion_r1661414104)

### BLD-FLAG: Extra flags added to `VCPKG_*_FLAGS`, flag values replaced, or unquoted paths in flags

- **Rule:** The violation is a portfile that appends defines or compiler options (e.g. `/Zc:preprocessor`) to `VCPKG_C_FLAGS`/`VCPKG_CXX_FLAGS` instead of passing them as project configure options or patching them onto the affected target; make-build `CFLAGS`/`CXXFLAGS`/`LDFLAGS` that replace the existing value instead of extending it; or unquoted paths (`-I${CURRENT_PACKAGES_DIR}/include`) embedded in flag strings. Custom toolchains need not forward vcpkg flag variables, replaced values drop flags the helpers set, and unquoted paths break vcpkg roots containing spaces.
- **Check:** `set(VCPKG_C(XX)_FLAGS ...)` or `string(APPEND VCPKG_*_FLAGS ...)` in portfile.cmake; `CFLAGS=`/`CXXFLAGS=` options dropping the previous value; `-I${`, `-L${`, or `-isystem ${` inside `*_FLAGS`; install from a vcpkg root whose path contains spaces.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Prefer patching over overriding VCPKG_<VARIABLE> values](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#prefer-patching-over-overriding-vcpkg_variable-values); PRs: [#53264](https://github.com/microsoft/vcpkg/pull/53264#discussion_r3808817188), [#50278](https://github.com/microsoft/vcpkg/pull/50278#pullrequestreview-3890794473)

### BLD-PIC: Position-independent code forced by the port

- **Rule:** The violation is `-fPIC`, `--with-pic`, `CMAKE_POSITION_INDEPENDENT_CODE`, or an "fpic" feature added to an individual port. The vcpkg toolchain and triplet already control PIC and the make helpers forward it in `CFLAGS`, so a build that ignores `CFLAGS` is fixed to honor them. "Recompile with -fPIC" relocation errors usually stem from assembler objects or from linking static libraries into shared ones, and that root cause is what gets fixed. Port-level PIC settings override the triplet and mask the real defect.
- **Check:** `-fPIC`, `--with-pic`, or `CMAKE_POSITION_INDEPENDENT_CODE` in portfile options, patches, or new features, especially added in response to `R_X86_64_PC32` relocation errors.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#18610](https://github.com/microsoft/vcpkg/pull/18610#issuecomment-1126548089), [#38984](https://github.com/microsoft/vcpkg/pull/38984#issuecomment-2135709479)

### BLD-FLIB: Math library `m` or Apple frameworks located with `find_library`

- **Rule:** The violation is a build that links `m` only when `find_library(m)` or `check_library_exists` succeeds instead of unconditionally on UNIX (or through implicit link directories), or that locates standard Apple frameworks with `find_library` instead of linking them as `-framework <Name>`. These lookups fail in Linux cross builds such as arm64-linux and can drop `m` from static consumers' link interface. Whether installed CMake or pkg-config metadata lists `m` is INT-STAT's.
- **Check:** Upstream linking `m` only when `find_library` succeeds; undefined math symbols (e.g. `atan2`) on arm64-linux or in static dependents; `find_library` calls for CoreFoundation or IOKit in patches.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#52086](https://github.com/microsoft/vcpkg/pull/52086#issuecomment-4579554243), [#50514](https://github.com/microsoft/vcpkg/pull/50514#issuecomment-4384682786)

### BLD-CMKV: Newer CMake required than the build uses

- **Rule:** The violation is a port whose upstream `cmake_minimum_required` asks for a newer CMake than vcpkg provides although the build uses no feature introduced after vcpkg's version, while the port doesn't lower the requirement with a patch (or `vcpkg_replace_string`) suggested upstream (PAT-UPST); or a patch, port-supplied build file, or portfile that raises the minimum or otherwise forces a newer CMake without such a need. An unneeded minimum rejects CMake versions the sources build with; above vcpkg's version, the port fails to configure for every user. CMake features used by installed config files are INT-FPKG's.
- **Check:** Configure error "CMake 3.xx or higher is required" in CI or local logs; upstream `cmake_minimum_required` above the `cmake` version in `scripts/vcpkg-tools.json`; upstream CMake files using no command, option, or policy newer than that version (CMake release notes), confirmed by configuring with the requirement lowered (e.g. `vcpkg_replace_string` on `VERSION 3.31`); patches, port-supplied CMakeLists, or `CMAKE_VERSION` checks raising the required version without such a feature.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#46137](https://github.com/microsoft/vcpkg/pull/46137#issuecomment-3189817595)

## LAY: Installed layout and post-build checks

### LAY-PLCY: Post-build check silenced by a policy instead of fixed

- **Rule:** The violation is a `VCPKG_POLICY_*` enabled to silence a post-build check that flags a defect instead of fixing the defect at its root (patching the upstream build or rearranging files in portfile.cmake), or any policy enabled without a comment explaining why. A policy is appropriate only when the flagged situation is intended by design, such as `EMPTY_INCLUDE_FOLDER` for a tool-only port or `EMPTY_PACKAGE` for a metaport. Post-build problems usually reveal portfile or upstream-build bugs, and a silencing policy ships them to users.
- **Check:** "Found N post-build check problem(s)" or `POST_BUILD_CHECKS_FAILED` in local or CI logs; new `set(VCPKG_POLICY_... enabled)` lines, their comments, and whether the stated reason holds.
- **Severity:** high · **Scope:** all
- **Sources:** [Policies](https://learn.microsoft.com/vcpkg/reference/policies); PRs: [#48264](https://github.com/microsoft/vcpkg/pull/48264#pullrequestreview-3467590773), [#48052](https://github.com/microsoft/vcpkg/pull/48052#pullrequestreview-3408172450)

### LAY-ABS: Absolute build-machine paths in installed files

- **Rule:** The violation is an installed file (header, CMake or pkg-config file, script or launcher, data or config file, binary) that contains an absolute path into packages/, buildtrees/, installed/, downloads/, or the producer machine's compiler runtimes, or `VCPKG_POLICY_SKIP_ABSOLUTE_PATHS_CHECK` set instead of fixing the generation through config fixup, `vcpkg_replace_string`, or upstream options. Deliberate system-library paths in `.pc` `Libs` and non-essential fallback search paths are not violations. Such paths make the package depend on the build machine and break every binary-cache restore.
- **Check:** Post-build "There should be no absolute paths ... in an installed package"; grep installed text files and `strings` of binaries for the vcpkg root, buildtrees, or CI paths such as `D:\b` or `/mnt/vcpkg-ci`; the skip policy in the diff.
- **Severity:** high · **Scope:** all
- **Sources:** [Policies: VCPKG_POLICY_SKIP_ABSOLUTE_PATHS_CHECK](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_skip_absolute_paths_check); PRs: [#52688](https://github.com/microsoft/vcpkg/pull/52688#pullrequestreview-4621978966), [#46422](https://github.com/microsoft/vcpkg/pull/46422#issuecomment-3400357822)

### LAY-EXE: Executables outside tools/<port>

- **Rule:** The violation is an executable, including tests and Unix binaries, installed in bin/, debug/bin, or include/ instead of `tools/<port>`; a tool relocated by copying from buildtrees or by pointing a bindir that also receives DLLs at tools/, instead of letting upstream install it and calling `vcpkg_copy_tools(TOOL_NAMES ... AUTO_CLEAN)`, which also copies its DLLs; a tool meant to ship deleted instead of relocated; or extra code that moves tools the build already installs under `tools/<port>`. Everything in bin/ and debug/bin is treated as a DLL (or PDB) that consumers deploy. Which executables ship is decided under DEP-TOOL.
- **Check:** Post-build "The following EXEs were found in /bin or /debug/bin"; `VCPKG_POLICY_ALLOW_EXES_IN_BIN`; `file(REMOVE ... *.exe)` deleting wanted tools; copies from `${CURRENT_BUILDTREES_DIR}`; `--bindir` pointed at tools/.
- **Severity:** medium · **Scope:** all
- **Sources:** [Installation tree layout: tools](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-tools); [Policies: VCPKG_POLICY_ALLOW_EXES_IN_BIN](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_allow_exes_in_bin); [vcpkg_copy_tools](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_copy_tools); PRs: [#35439](https://github.com/microsoft/vcpkg/pull/35439#discussion_r1412757286), [#44100](https://github.com/microsoft/vcpkg/pull/44100#issuecomment-2704938183)

### LAY-OWN: Installed file, library, symbol, or package name owned by another port

- **Rule:** The violation is a port that installs a file, library, symbol, or package name another port owns: vendored copies or forks exporting another port's symbols, system SDK libraries (`opengl32.lib`), headers owned elsewhere (`GL/gl.h`), shared aggregate caches (`gschemas.compiled`), or CMake package, module, or target names another port uses (INT-OWN). Fixes are devendoring, minimal renaming into a port-specific path, or keeping the conflicting feature non-default. Conflicts between projects are resolved in favor of the already indexed port; exceptions are official successors, ports without platform overlap, and grandfathered ports with significant users. A port that otherwise inevitably conflicts isn't accepted. Permitted conflicts are skipped in CI per CI-CNFL. Probing for other ports outside declared dependencies falls under DEP-PROB. Every combination of ports and features must install and link together, and CI tests the registry as one combination.
- **Check:** Search existing ports for the same homepage or similar names; compare installed include/, lib/, and share/<pkg> entries and CMake package and target names with other ports' file lists and `vcpkg owns <file>`, flagging entries named after other projects; inspect exports (`dumpbin /exports`, `nm`) for third-party symbols; CI "The following files are already installed ... and are in conflict" or `FILE_CONFLICTS`.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Unique port attribution rule](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#unique-port-attribution-rule); [Maintainer guide: Ports must install simultaneously](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-install-simultaneously); PRs: [#51509](https://github.com/microsoft/vcpkg/pull/51509#pullrequestreview-4215893724), [#49868](https://github.com/microsoft/vcpkg/pull/49868#issuecomment-3874770372), [#49666](https://github.com/microsoft/vcpkg/pull/49666#issuecomment-4060263732), [#54250](https://github.com/microsoft/vcpkg/pull/54250#issuecomment-5966599320)

### LAY-HLAY: Headers installed in a layout that differs from upstream's

- **Rule:** The violation is public headers installed outside the layout that upstream's install rules and documentation define (layouts chosen through upstream's own install-path options count as upstream's): subdirectories upstream doesn't use (vcpkg-invented prefixes, versioned roots such as `include/foo-1.2`), upstream subdirectories dropped or renamed, headers parked in share/, or headers reachable only through include directories vcpkg adds. The only permitted deviation resolves a name conflict with the prefixed include form (LAY-HNAM). A direct include or link failure is judged by LAY-DINC's policy. A deviating layout breaks code that uses upstream's documented `#include` form with the include directories the package declares in its CMake or pkg-config metadata.
- **Check:** Compare the installed include/ tree and the include directories exported in `INTERFACE_INCLUDE_DIRECTORIES` and `.pc` Cflags with upstream's install rules, docs, and samples; flag subdirectories or include directories that vcpkg added, removed, or renamed and headers under share/. Upstream layouts that need a declared subdirectory, such as `include/opencv4`, are not violations (LAY-DINC).
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: include](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-include); [PR review guide](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); PRs: [#25108](https://github.com/microsoft/vcpkg/pull/25108#issuecomment-1150491324), [#32660](https://github.com/microsoft/vcpkg/pull/32660#issuecomment-1654592758)

### LAY-HNAM: Generic or reserved header names reachable from the include root

- **Rule:** The violation is a header or top-level include directory with a reserved or very common name (e.g., `err.h`, `time.h`, `getopt.h`, `uuid.h`, `config.hh`, `Utils/`) that consumers reach from the include root: installed directly in include/, or moved under `include/<port>/` while vcpkg exports that subdirectory as an include directory. Such headers belong under `include/<port>/` with the exported include directory staying `include`, the prefixed include form (e.g., `#include <port/err.h>`) documented in usage, and upstream's own includes patched to match where needed. Tools and data outside port-named paths such as `tools/<port>` and `share/<port>` are also violations. Root-level generic names clobber system headers or make ports mutually incompatible.
- **Check:** Restricted-header post-build failures or `VCPKG_POLICY_ALLOW_RESTRICTED_HEADERS`; new generic names directly in include/ or as top-level include directories; include subdirectories full of generic names like `array.h` that vcpkg adds to exported include directories; usage without the prefixed include form; other ports' file lists containing the same names.
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: include](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-include); [Maintainer guide: Unique port attribution rule](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#unique-port-attribution-rule); PRs: [#32340](https://github.com/microsoft/vcpkg/pull/32340#pullrequestreview-1512058639), [#51353](https://github.com/microsoft/vcpkg/pull/51353#discussion_r3140609431)

### LAY-DINC: Installed public headers that don't compile or link standalone

- **Rule:** The violation is an installed public header that doesn't compile and link, with MSVC and GCC/Clang on supported triplets, using only the include directories the package declares in its CMake or pkg-config metadata (only `<triplet>/include` when there is none): it includes something that isn't installed or can't be found (`../` paths into the source tree, bundled `external/` headers, backslash includes), declares functions the installed libraries don't implement, or belongs to an optional component installed without the feature that builds it. Upstream layouts that need a declared subdirectory, such as `include/opencv4`, are not violations. When direct include or link fails, determine the cause. A failure caused by vcpkg's packaging, such as an install layout that differs from upstream's, dropped headers, or build configuration not recorded in the installed headers, is a defect regardless of the size of the fix. A failure caused by upstream's own design is a defect only when a localized fix exists, such as one install rule, an exported include directory or definition, or one generated or config header adjusted with `vcpkg_replace_string`; when fixing it would require edits across many headers or restructuring upstream's include layout, record a note and suggest an upstream issue instead. Such headers leave the package unusable for consumers.
- **Check:** Compile a consumer that includes each public or umbrella header using exactly the include directories the package and its dependencies declare, also with default features disabled, and link a symbol in Release and Debug on Windows and Linux; watch for C1083 or unresolved externals. Grep installed headers for `#include "../`, `external/`, `third_party/`, or backslashes.
- **Severity:** high · **Scope:** all
- **Sources:** [PR review guide](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); PRs: [#54997](https://github.com/microsoft/vcpkg/pull/54997#pullrequestreview-5867727968), [#54379](https://github.com/microsoft/vcpkg/pull/54379#issuecomment-6087236244)

### LAY-DLL: DLLs outside bin, without matching import libraries, or in static-CRT builds

- **Rule:** The violation is a Windows DLL outside bin/ and debug/bin/ (e.g., in lib/), a DLL that exports no symbols or lacks an import library in lib/ that references its actual name, a dynamic build that produces no DLLs, or any DLL in a static-CRT triplet (a /MT plugin DLL embeds its own CRT); on other platforms, shared libraries separated from their version symlinks in lib/. DLL-only components such as plugins are acceptable in static triplets with a dynamic CRT (BLD-SCRT); other DLLs in static builds fall under BLD-LINK. The loader, app-local deployment, and consumers depend on this layout.
- **Check:** Post-build messages about DLLs in /lib, DLLs without libs or exports, or DLLs in a static build, and policies silencing them; dynamic file lists with lib/*.lib but no bin/*.dll; `install(TARGETS)` lacking `RUNTIME DESTINATION`; dangling .so symlinks; consumer LNK1107 or 0xC0000135.
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: bin](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-bin); [Policies: VCPKG_POLICY_ALLOW_DLLS_IN_LIB](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_allow_dlls_in_lib); [Policies: VCPKG_POLICY_DLLS_WITHOUT_LIBS](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_dlls_without_libs); [Policies: VCPKG_POLICY_DLLS_IN_STATIC_LIBRARY](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_dlls_in_static_library); PRs: [#36518](https://github.com/microsoft/vcpkg/pull/36518#issuecomment-1923074328), [#54093](https://github.com/microsoft/vcpkg/pull/54093#pullrequestreview-5325028910)

### LAY-DBG: debug/include or debug/share kept, or headers that encode the build configuration

- **Rule:** The violation is `${CURRENT_PACKAGES_DIR}/debug/include` or `debug/share` kept through `VCPKG_POLICY_ALLOW_DEBUG_INCLUDE` or `VCPKG_POLICY_ALLOW_DEBUG_SHARE` instead of deleted after config and pkg-config fixups, with anything important moved first; or installed headers that encode Debug- or Release-specific values. Such values are fixed in the providing port, or the feature is marked unsupported; requiring consumers to build release-only is no substitute. Only the release include/ is kept, so Debug consumers compile against release-configured headers.
- **Check:** Post-build "/debug/include should not exist" or "/debug/share should not exist"; either policy in portfile.cmake; no `file(REMOVE_RECURSE)` of them after `vcpkg_cmake_config_fixup`; generated config headers that differ between debug and release builds.
- **Severity:** high · **Scope:** all
- **Sources:** [Policies: VCPKG_POLICY_ALLOW_DEBUG_INCLUDE](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_allow_debug_include); [Policies: VCPKG_POLICY_ALLOW_DEBUG_SHARE](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_allow_debug_share); PRs: [#42347](https://github.com/microsoft/vcpkg/pull/42347#pullrequestreview-2459657059), [#31986](https://github.com/microsoft/vcpkg/pull/31986#issuecomment-1692655074)

### LAY-EMPT: Empty directories kept by policy or removed blindly

- **Rule:** The violation is a package that keeps empty directories through `VCPKG_POLICY_ALLOW_EMPTY_FOLDERS`, removes them generically instead of deleting the known ones explicitly with `file(REMOVE_RECURSE ...)`, or removes them without checking whether the emptiness reveals a bug, such as nothing being built on that platform. Several binary-cache providers and git can't represent empty directories, and blind removal hides such bugs.
- **Check:** Post-build "There should be no empty directories"; `VCPKG_POLICY_ALLOW_EMPTY_FOLDERS` or generic empty-directory removal in portfile.cmake; empty include/ or lib/ hinting at a failed build.
- **Severity:** medium · **Scope:** all
- **Sources:** [Policies: VCPKG_POLICY_ALLOW_EMPTY_FOLDERS](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_allow_empty_folders); PRs: [#50427](https://github.com/microsoft/vcpkg/pull/50427#issuecomment-4053190170), [#40126](https://github.com/microsoft/vcpkg/pull/40126#issuecomment-2319162231)

### LAY-RELO: Installed package not relocatable or self-contained

- **Rule:** The violation is an installed package that breaks when moved or restored from a binary cache for reasons other than absolute paths (LAY-ABS): lookups of the package's own installed files neither computed relative to the installed file (`$0`, `${CMAKE_CURRENT_LIST_DIR}`, `${prefix}`, `$ORIGIN` RPATHs, with correct depth for debug copies) nor left unset where upstream allows; lookups resolved against the current directory, an attack vector; `HOST_TRIPLET` baked into installed configs; writes outside `${CURRENT_PACKAGES_DIR}` (e.g., `export(PACKAGE)`), which binary caches don't restore; or components that can't be relocated, such as pip. Lookups relative to the installed file are required; PAT-UNSF doesn't forbid them. Such packages work only where they were built.
- **Check:** Prefix computations in installed scripts, including tools/<port>/debug copies; RUNPATH entries via `readelf -d`; relative default directories in configure options or patches; `export(PACKAGE)` or home/system-directory writes; `HOST_TRIPLET` in installed configs.
- **Severity:** high · **Scope:** all
- **Sources:** [Policies: VCPKG_POLICY_SKIP_ABSOLUTE_PATHS_CHECK](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_skip_absolute_paths_check); PRs: [#41527](https://github.com/microsoft/vcpkg/pull/41527#discussion_r1802254661), [#24076](https://github.com/microsoft/vcpkg/pull/24076#issuecomment-1125387641)

### LAY-BNAM: Binaries renamed away from upstream's names

- **Rule:** The violation is a library, DLL, or tool installed under a name other than upstream's: debug postfixes added or stripped, tool aliases dropped, postfixes added by a vcpkg-provided CMakeLists, or any `file(RENAME)` of binaries after install. Renaming is acceptable only to unify static/shared variants or resolve an actual clash such as a generic `common.lib`, preferably with upstream, by patching `OUTPUT_NAME` guarded to the affected toolchain. CMake package and target names fall under INT-TNAM. Configs, `.pc` files, import libraries, and consumers reference the original names.
- **Check:** `file(RENAME)` of .lib/.a/.so/.dll files; patches touching `OUTPUT_NAME` or `DEBUG_POSTFIX`; executables or aliases dropped from tool lists; installed names versus upstream's per-platform names.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Do not rename binaries outside the names given by upstream](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-rename-binaries-outside-the-names-given-by-upstream); PRs: [#51725](https://github.com/microsoft/vcpkg/pull/51725#issuecomment-4443459137), [#23658](https://github.com/microsoft/vcpkg/pull/23658#discussion_r832549266)

### LAY-LIB: Libraries not installed directly in lib/ and debug/lib/

- **Rule:** The violation is static or import libraries installed in private, versioned, or configuration-named subdirectories such as `lib/coco-4.7.1` or `lib/Release` instead of directly in lib/ and debug/lib/, where only manual-link, pkgconfig, and plugin subdirectories are standard; or a compiled port that doesn't actually install its libraries in both configurations, for which a successful `cmake --install` elsewhere isn't evidence. Non-CMake consumers search only the triplet's library roots.
- **Check:** Package file lists with .lib/.a/.so under lib/<subdir>/ or configuration-named directories; missing lib/ contents; a direct-link consumer using only `<triplet>/lib` failing.
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: lib](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-lib); PRs: [#52625](https://github.com/microsoft/vcpkg/pull/52625#pullrequestreview-4621945384), [#50240](https://github.com/microsoft/vcpkg/pull/50240#pullrequestreview-3878626187)

### LAY-PRIV: Headers installed beyond upstream's public API

- **Rule:** The violation is installed headers beyond the public API headers upstream installs: extra or private implementation headers (e.g., `*_p.h`, internal detail headers) copied from the source tree, or `install()` rules added for them because some consumer wants them; or private headers that must ship placed at the include root. Upstream maintainers decide what the package exposes, and extra headers publish internals upstream doesn't support.
- **Check:** `file(INSTALL)` or `file(COPY)` of source-tree headers beyond upstream's install rules; patches adding install rules for private headers; newly installed internal headers not referenced by the public API.
- **Severity:** medium · **Scope:** all
- **Sources:** [Installation tree layout: include](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-include); PRs: [#35143](https://github.com/microsoft/vcpkg/pull/35143#issuecomment-1984691417), [#52580](https://github.com/microsoft/vcpkg/pull/52580#issuecomment-4796184822)

### LAY-MLNK: Library with conflicting symbols outside manual-link

- **Rule:** The violation is a library that defines `main`, `malloc`, or other symbols defined elsewhere installed directly in lib/ or debug/lib/ instead of `lib/manual-link` and `debug/lib/manual-link` (its DLLs still belong in bin/). Auto-linking integrations such as MSBuild would otherwise link it into every consumer.
- **Check:** `*main*.lib`/`.a`, allocator replacements, or duplicate-symbol libraries directly in lib/.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Place conflicting libs in a manual-link directory](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#place-conflicting-libs-in-a-manual-link-directory)

### LAY-DEXE: Debug executables shipped without a runtime need

- **Rule:** The violation is debug executables installed although the debug library doesn't launch them at runtime (as it might a daemon), a tool-only port that builds both configurations instead of setting `VCPKG_BUILD_TYPE release`, debug-postfixed tools left in debug/bin, or runtime-needed debug executables that don't link the debug libraries. `vcpkg_copy_tools(... AUTO_CLEAN)` drops debug copies; either `tools/<port>/debug` or `debug/tools/<port>` is acceptable for needed debug tools. Debug tools mostly add build time.
- **Check:** tools/<port>/debug or debug/tools/<port> without a runtime need; tool-only ports building both configurations; debug-postfixed tools left in debug/bin; debug tools resolving release libraries.
- **Severity:** low · **Scope:** all
- **Sources:** [Installation tree layout: tools](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-tools); PRs: [#54764](https://github.com/microsoft/vcpkg/pull/54764#discussion_r4518487456), [#37964](https://github.com/microsoft/vcpkg/pull/37964#issuecomment-2075750162)

### LAY-TOOL: Installed tools that don't work from the installed tree

- **Rule:** The violation is a retained tool that doesn't run from `installed/<triplet>/tools/<port>` in every shipped configuration without the build toolchain on PATH: imported DLLs not deployed with `vcpkg_copy_tools` or `vcpkg_copy_tool_dependencies` (deprecated helpers don't qualify), config files, script modules, or resource directories missing where each relocated copy looks, or a lost executable bit; or packaging that loses functionality upstream advertises. Users can't run the tool, or get less than upstream ships.
- **Check:** Run installed tools (e.g., `--version`) from another working directory with the compiler directory removed from PATH; look for 0xC0000135, "cannot open file", or `ModuleNotFoundError`, and compare with upstream's archive layout.
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: tools](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-tools); [Maintainer guide: Avoid deprecated helper functions](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#avoid-deprecated-helper-functions); PRs: [#54093](https://github.com/microsoft/vcpkg/pull/54093#pullrequestreview-5397453930), [#53811](https://github.com/microsoft/vcpkg/pull/53811#discussion_r3963094186)

### LAY-PLUG: Runtime-loaded plugins or data outside the loader's search paths

- **Rule:** The violation is a runtime-loaded plugin, module, or data file installed where its loader doesn't look: in lib/ or bin/ instead of `plugins/<group>` by default, Qt's plugin directory for Qt-loaded plugins, `${PYTHON3_SITE}` for Python bindings, or conventional data directories such as `share/glib-2.0`; or plugins moved so that they no longer get post-build linting and app-local deployment. Dropping optional pieces vcpkg can't deploy, such as daemons, is not a violation. Misplaced plugins and data silently go unfound at runtime.
- **Check:** Plugin install options (e.g., `KDE_INSTALL_PLUGINDIR`) versus how the library loads plugins; plugin DLLs in lib/ or bin/; Python modules under lib/pythonX.Y instead of `${PYTHON3_SITE}`; a consumer test showing the plugin is found.
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: plugins](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-plugins); [Installation tree layout: share](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-share); PRs: [#54780](https://github.com/microsoft/vcpkg/pull/54780#discussion_r4489140118), [#50922](https://github.com/microsoft/vcpkg/pull/50922#discussion_r3067403200)

### LAY-DEL: bin or lib directories deleted without checking their contents

- **Rule:** The violation is the static-only `file(REMOVE_RECURSE bin debug/bin)` that post-build checks suggest, applied while those directories hold something users need, such as executables, which belong in tools/ via `vcpkg_copy_tools(AUTO_CLEAN)`, or DLLs, which mean linkage isn't controlled (BLD-LINK); or a wholesale deletion of lib/ or debug/lib. Deleting bin/ and debug/bin is acceptable when they are empty or hold nothing users need. Blind deletions can mask a completely broken package.
- **Check:** Static-only removal of bin/ or lib/ in portfile.cmake; what the static build placed in bin/ (executables, DLLs, scripts) per logs or file lists; a resulting package without the expected libraries.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#52310](https://github.com/microsoft/vcpkg/pull/52310#discussion_r3400131572), [#44447](https://github.com/microsoft/vcpkg/pull/44447#issuecomment-2741087109)

### LAY-XTRA: Build-system files, informational docs, or demo data installed

- **Rule:** The violation is installed content that isn't package content: build-system inputs or leftovers (Makefile.am/.in, meson.build, CMakeLists.txt, props or build.cfg files), informational files such as AUTHORS, NEWS, or README, demo, test, or benchmark data that no feature needs, or .c/.cpp sources installed as fake header-only libraries. Fixing the install rule or helper that copies them is preferred; removing them after install is acceptable. Such files add nothing for consumers and clutter the installed tree.
- **Check:** Installed file lists with *.am, *.in, meson.build, CMakeLists.txt, AUTHORS/NEWS/README, or example and test data under include/, lib/, or share/<port>; .c/.cpp files under include/.
- **Severity:** low · **Scope:** all
- **Sources:** [Maintainer guide: Do not build tests/docs/examples by default](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-build-testsdocsexamples-by-default); PRs: [#28352](https://github.com/microsoft/vcpkg/pull/28352#discussion_r1049419509), [#51728](https://github.com/microsoft/vcpkg/pull/51728#discussion_r3269784458)

## INT: Consumer integration (CMake and pkg-config)

### INT-FDEP: CMake config missing find_dependency for an exported link dependency

- **Rule:** The violation is an installed CMake config that doesn't `find_dependency` every package whose imported targets appear in its exported link interfaces, including `$<LINK_ONLY:...>` dependencies of static libraries, Threads, and feature- or platform-specific dependencies, so `find_package(<pkg> CONFIG REQUIRED)` fails on its own; or one that finds a package other than the one providing the target (`EXPAT::EXPAT` versus `expat::expat`). Consumers cannot know a package's private dependencies, so upstream config templates that omit calls need patching.
- **Check:** Compare `INTERFACE_LINK_LIBRARIES` in `share/<pkg>/*Targets.cmake` with the config's `find_dependency` calls, and configure a minimal consumer on static and dynamic triplets; look for "The link interface of target ... contains: X::Y but the target was not found".
- **Severity:** high · **Scope:** all
- **Sources:** [PR review checklist: c000010](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000010); PRs: [#35781](https://github.com/microsoft/vcpkg/pull/35781#discussion_r1637697330), [#51918](https://github.com/microsoft/vcpkg/pull/51918#discussion_r3306966178)

### INT-LKUP: Malformed find_dependency calls or lookups that don't mirror the build

- **Rule:** The violation is an installed config whose dependency lookups are malformed: `find_package` used instead of `find_dependency`, `find_dependency` used without including `CMakeFindDependencyMacro`, calls placed after the targets file is included, or `REQUIRED` or `QUIET` passed so the caller's choice doesn't propagate; or lookups that don't mirror the build's package name, mode, components, and feature, platform, or compiler conditions (e.g., OpenMP), that require something the installed build doesn't use, or that weren't updated when a patch changed the build's lookup. Wrappers and Find modules may use guarded `find_package(... REQUIRED)` instead. Such configs fail consumers' configure step or turn their optional lookups into fatal errors.
- **Check:** Look for `find_dependency(... REQUIRED)`, `find_package` in installed configs, calls placed after `include(<pkg>Targets.cmake)`, "Unknown CMake command find_dependency", unconditional lookups of optional-feature dependencies, and patched `find_package` calls without a matching config change.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#39255](https://github.com/microsoft/vcpkg/pull/39255#pullrequestreview-2113523641), [#53099](https://github.com/microsoft/vcpkg/pull/53099#pullrequestreview-4816095334)

### INT-UNOF: vcpkg-authored CMake export not named unofficial-<port>

- **Rule:** The violation is a CMake package or target that upstream doesn't provide or hasn't merged, installed under a name other than package `unofficial-<port>` in `share/unofficial-<port>` with targets in `unofficial::<port>::`; or an older port that predates this convention switching names without compatibility shims (INT-BRK). Backports of exports upstream already accepted, and names upstream already established, keep official names; older ports may keep their existing names. Obvious names create vcpkg lock-in and collide with later official exports.
- **Check:** New `install(EXPORT)`, `NAMESPACE`, or `*Config.cmake(.in)` in patches or port-supplied CMakeLists; compare with upstream's repository and verify the installed `share/unofficial-<port>` directory and `unofficial::` target prefix.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Add CMake exports in an unofficial- namespace](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#add-cmake-exports-in-an-unofficial--namespace); PRs: [#35579](https://github.com/microsoft/vcpkg/pull/35579#issuecomment-1848428064), [#50120](https://github.com/microsoft/vcpkg/pull/50120#discussion_r2874560031)

### INT-CNAM: CMake config misnamed or misplaced for find_package

- **Rule:** The violation is a CMake config that the documented `find_package(<Pkg>)` can't locate, or one added under an extra name: config files not named `<Pkg>Config.cmake` or `<pkg>-config.cmake` for the package users pass to `find_package` (which need not match the port name), configs outside a `share/` directory matching that name or sharing one with another package, configs moved into unsupported or version-suffixed directories, or alias configs for the port name. Because CMake matches `<name>` in search directories case-insensitively, `share/<lowercase-package>` is only the documented convention and a mixed-case directory isn't a violation. CMake only searches directories and files matching the requested name.
- **Check:** Compare `share/` directory names with config file names and run the documented `find_package(<Pkg> CONFIG REQUIRED)` from a consumer; look for "Could not find a package configuration file provided by" and portfile-written `<port>Config.cmake` forwarders.
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: CMake](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-cmake); PRs: [#54080](https://github.com/microsoft/vcpkg/pull/54080#pullrequestreview-5313176294), [#48276](https://github.com/microsoft/vcpkg/pull/48276#discussion_r2529541605)

### INT-CFIX: CMake config package not fixed up from upstream's exact install location

- **Rule:** The violation is a CMake config package the build installs without a `vcpkg_cmake_config_fixup` call whose `PACKAGE_NAME` names the package users pass to `find_package` (in any case) and whose `CONFIG_PATH` is where upstream installs it, so Config, ConfigVersion, and Targets files don't land together or debug and release aren't merged; files pre-moved or release-only builds forced to make the call succeed; a call on a Targets file without a Config, which is not a package and needs a fixed install or no call; or a `CONFIG_PATH`, config file name, or pkg-config module file name whose case differs from what upstream installs (`share/cmake/LightningScanner`, not `share/cmake/${PORT}`). Windows' case-insensitive file system hides case mismatches that fail on case-sensitive file systems such as Linux's.
- **Check:** Configs left in `lib/cmake` or `cmake/` (lib-cmake merge warning); fixup errors that a directory "does not exist", such as "'.../debug/share/cmake/<name>' does not exist" only on case-sensitive hosts; `set(VCPKG_BUILD_TYPE release)` or `file(RENAME)` of configs before the call; `*Config.cmake` and `*Targets.cmake` in different directories; `CONFIG_PATH` values built from `${PORT}` and module names compared with the installed file list; "Required package X is not available" only on case-sensitive hosts.
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: CMake](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-cmake); [vcpkg_cmake_config_fixup](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_cmake_config_fixup); [Policies: VCPKG_POLICY_SKIP_LIB_CMAKE_MERGE_CHECK](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_skip_lib_cmake_merge_check); PRs: [#48738](https://github.com/microsoft/vcpkg/pull/48738#issuecomment-3640526350), [#37381](https://github.com/microsoft/vcpkg/pull/37381#discussion_r1543634645), [#31631](https://github.com/microsoft/vcpkg/pull/31631#discussion_r1208940091)

### INT-PATH: Exported path missing from the installed tree

- **Rule:** The violation is a file or directory referenced by installed configs and targets that doesn't exist with matching case after `vcpkg_cmake_config_fixup`, including `IMPORTED_LOCATION_*`, `INTERFACE_INCLUDE_DIRECTORIES` (via `$<INSTALL_INTERFACE:include>`), custom `*_INCLUDE_DIR`/`*_LIB_DIR` variables, helper files, and tool executables, typically because the portfile relocated or deleted binaries without fixing the exports (`TOOLS_PATH`, patches, or not exporting them). One dangling reference breaks `find_package` for every consumer.
- **Check:** Consumer errors "references the file ... but this file does not exist" or "non-existent path ... in its INTERFACE_INCLUDE_DIRECTORIES"; targets for tools moved to `tools/<port>` or libraries deleted for one linkage; `share/<pkg>/../../` paths meant to reach `lib/`; dangling symlinks in `tools/`.
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: CMake](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-cmake); [vcpkg_cmake_config_fixup](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_cmake_config_fixup); PRs: [#46145](https://github.com/microsoft/vcpkg/pull/46145#issuecomment-3138228690), [#50240](https://github.com/microsoft/vcpkg/pull/50240#pullrequestreview-3878626187)

### INT-MIX: Debug and release libraries mixed in exported metadata

- **Rule:** The violation is an exported target, wrapper, or Find module that doesn't give Debug consumers the `debug/lib` binaries and Release consumers the `lib` binaries (via `IMPORTED_LOCATION_<CONFIG>` or separate `find_library` results merged with `select_library_configurations`), that fails with multi-config generators, or that collapses both configurations into one name, path, or variable. RelWithDebInfo and MinSizeRel are left to the mappings `vcpkg.cmake` already sets. Mixed configurations cause link and runtime failures.
- **Check:** Look for `*Targets-debug.cmake` locations outside `debug/lib`, a single `IMPORTED_LOCATION` or `find_library` result, variables mixing debug and release libraries, and cmake-user "Release lib for 'Debug' build" errors; build a Debug consumer with Ninja Multi-Config or Visual Studio.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#53185](https://github.com/microsoft/vcpkg/pull/53185#pullrequestreview-4849444838), [#38107](https://github.com/microsoft/vcpkg/pull/38107#issuecomment-2142845649)

### INT-TRGT: Public target missing from the export set or lacking its own usage requirements

- **Rule:** The violation is a consumer-facing library, or a target it links, missing from the package's namespaced export set, so one `find_package` doesn't provide all documented targets; or an exported target that doesn't carry its own include directories, definitions, and dependencies, so consumers must also link internal helpers such as `*_compiler_flags`, which belong outside the export. Incomplete exports leave documented targets unavailable or unusable on their own.
- **Check:** Consume each documented target alone from a test project; look for "requires target ... that is not in any export set", installed headers without a linkable target, per-library side configs, and dependents' patches adding this package's definitions.
- **Severity:** high · **Scope:** all
- **Sources:** [PR review checklist: c000010](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000010); PRs: [#53615](https://github.com/microsoft/vcpkg/pull/53615#pullrequestreview-5063316141), [#53929](https://github.com/microsoft/vcpkg/pull/53929#pullrequestreview-5555582918)

### INT-RAW: Dependencies linked by raw names or paths instead of imported targets

- **Rule:** The violation is a build, patch, or exported link interface that links dependencies through bare library names, `link_directories`, absolute paths, or hand-written debug/optimized name lists that miss vcpkg's debug and static names, instead of their imported targets (e.g., `OpenSSL::SSL`, `ZLIB::ZLIB`); exported targets without a namespace (`Pkg::target`); or un-exported ad-hoc IMPORTED targets in link interfaces. Without imported targets, CMake doesn't report a missing package at configure time and the linker can pick a wrong binary.
- **Check:** Plain names (`z`, `zlibd`, `uv`) or `${VCPKG_IMPORT_PREFIX}/lib/*.a` paths in exported `INTERFACE_LINK_LIBRARIES`; `install(EXPORT)` without `NAMESPACE`; configs that define no targets; patches adding `link_directories()` or un-namespaced `target_link_libraries` entries.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#53673](https://github.com/microsoft/vcpkg/pull/53673#pullrequestreview-5063075558), [#41649](https://github.com/microsoft/vcpkg/pull/41649#discussion_r1807417821)

### INT-HCFG: Build configuration, feature, or linkage choices not recorded in installed headers

- **Rule:** The violation is installed headers that, compiled without `-D` flags, don't match the installed build: feature, backend, polyfill, or ABI-affecting macros (e.g., `ASIO_STANDALONE`, index widths, external-library switches) not recorded, typically in a generated config header with library-prefixed names; linkage macros (`FOO_STATIC`, `FOO_DLL`) left to consumers or only in `INTERFACE_COMPILE_DEFINITIONS` or `.pc` Cflags, so static builds default to `__declspec(dllimport)` or DLL builds don't give consumers dllimport; integrations auto-enabled outside the selected features (e.g., via `__has_include`); or auto-link pragmas naming uninstalled libraries. Hard-coding the choice with a patch or `vcpkg_replace_string` is preferred over restricting linkage. A direct include or link failure is judged by LAY-DINC's policy. MSBuild and direct consumers get no exported flags.
- **Check:** Compile and link one consumer without `-D` flags, using only the include directories the package declares in its CMake or pkg-config metadata (only `<triplet>/include` when there is none) and the installed `.lib` files, on x64-windows and x64-windows-static in Release and Debug; look for unresolved `__imp_` symbols. Grep public headers for `#ifdef` or `__has_include` on build-time choices, macros defined only through `INTERFACE_COMPILE_DEFINITIONS` or `.pc` Cflags, and `#pragma comment(lib, ...)` names missing from `lib/`.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Bake polyfill replacements into the installed tree](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#a-feature-may-replace-polyfills-with-aliases-provided-that-replacement-is-baked-into-the-installed-tree); [Maintainer guide: No feature-controlled alternatives in published interfaces](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-use-features-to-control-alternatives-in-published-interfaces); [vcpkg PR review guide](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); PRs: [#25115](https://github.com/microsoft/vcpkg/pull/25115#discussion_r892708986), [#43506](https://github.com/microsoft/vcpkg/pull/43506#issuecomment-3423299432), [#53719](https://github.com/microsoft/vcpkg/pull/53719#issuecomment-5640914645)

### INT-PCF: pkg-config files misplaced, removed, or with broken content

- **Rule:** The violation is a `.pc` file installed outside `lib/pkgconfig` and `debug/lib/pkgconfig` (`share/pkgconfig` only when configuration-independent; never both; never platform-specific locations such as `libdata/pkgconfig`); upstream's default pkg-config directory overridden or emptied (e.g., `-DPKGDIR=`); no `vcpkg_fixup_pkgconfig` call; `.pc` files deleted by header-only ports that remove `lib/`; or content that doesn't resolve: prefix, libdir, includedir, or Version missing, empty, or not `${prefix}`-relative, Cflags that don't match the installed header layout (empty `-I`, `debug/include`), or fixes patched into a template the build doesn't use instead of the generator it does. Cosmetic fields such as `Name` are outside this violation (low impact). Misplaced, deleted, or broken files strand non-CMake consumers.
- **Check:** Installed `*.pc` outside those directories or in both `share/` and `lib/`; `file(REMOVE_RECURSE .../lib)` after `.pc` installation; pkgconfig post-build warnings; missing `vcpkg_fixup_pkgconfig()`; run `pkgconf --cflags --libs` on `lib/pkgconfig` and `debug/lib/pkgconfig` and look for empty `includedir=`, `libdir=`, or `Version:`, non-`${prefix}` absolute paths, unsubstituted `.pc.in` variables, and patched templates the build ignores (e.g., Meson's `pkgconfig.generate()`).
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: pkgconfig](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-pkgconfig); [vcpkg_fixup_pkgconfig](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_fixup_pkgconfig); [Policies: VCPKG_POLICY_SKIP_PKGCONFIG_CHECK](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_skip_pkgconfig_check); PRs: [#24587](https://github.com/microsoft/vcpkg/pull/24587#discussion_r868750941), [#53849](https://github.com/microsoft/vcpkg/pull/53849#pullrequestreview-5160619513), [#55112](https://github.com/microsoft/vcpkg/pull/55112#pullrequestreview-6001930232)

### INT-PCDP: .pc dependencies hardcoded as -l flags or unresolvable as modules

- **Rule:** The violation is a `.pc` file that hardcodes another vcpkg package's `-l` flags in `Libs` or `Libs.private` instead of naming it as a module in `Requires` or `Requires.private` (e.g., openssl, bzip2), since `Libs.private` is for system libraries; or that lists a module no declared (feature) dependency provides on that triplet. Fixing the entry, adding the dependency or the missing `.pc`, or dropping an unusable `.pc` resolves it; `SKIP_CHECK` only hides it. Module references carry each dependency's own transitive flags, and an unresolvable module makes pkg-config fail for consumers.
- **Check:** `Libs` or `Libs.private` with `-lssl -lcrypto`, `-lz`, or `-lbz2` for vcpkg ports; `vcpkg_fixup_pkgconfig` "--exists <module> failed" or "Package X ... not found" errors; `SKIP_CHECK` in the portfile; misspelled fields such as `Requires-private`; `Requires` entries without a matching vcpkg.json dependency.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg_fixup_pkgconfig: SKIP_CHECK](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_fixup_pkgconfig#skip_check); PRs: [#54536](https://github.com/microsoft/vcpkg/pull/54536#pullrequestreview-5606795789), [#49113](https://github.com/microsoft/vcpkg/pull/49113#issuecomment-3707156223)

### INT-VMET: Published version metadata that doesn't match the packaged release

- **Rule:** The violation is version metadata the package publishes (upstream `<Pkg>ConfigVersion.cmake`, `.pc` `Version`, version macros) that is malformed or differs from the packaged release, so versioned or versionless `find_package` calls fail; a version hardcoded in patches instead of passed from `${VERSION}`; or an update that leaves dependents' requested compatibility range without patching their requests to remove the requested version, not bump it (PAT-VCHK). Version files added to vcpkg-authored configs and version pins added to `find_dependency` are allowed but strongly discouraged by the review guide. Wrong metadata breaks consumers' version checks and dependents' builds.
- **Check:** Compare `PACKAGE_VERSION` in `share/<pkg>/*ConfigVersion.cmake` and `.pc` `Version:` with vcpkg.json; test `find_package(<pkg> <version> CONFIG REQUIRED)` and a versionless call; look for git-describe or stale hardcoded versions and dependents' `find_package(<pkg> X.Y)` requests.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg PR review guide](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); PRs: [#54249](https://github.com/microsoft/vcpkg/pull/54249#pullrequestreview-5399421092), [#54174](https://github.com/microsoft/vcpkg/pull/54174#discussion_r4141404522)

### INT-TNAM: Upstream CMake package, namespace, or target names changed or dropped

- **Rule:** The violation is a port that doesn't expose upstream's CMake names exactly: package names, config file names, namespaces, or target names changed through patches, `EXPORT_NAME`, or `file(RENAME)`; targets or CMake functions upstream documents dropped; old or alternative names provided by renaming instead of INTERFACE or ALIAS compatibility targets; or changes to upstream exports that aren't genuinely broken, or fixes not reported upstream. Upstream names are the interface users share with every other package source.
- **Check:** Patches changing `add_library` names, `EXPORT_NAME`, `install(EXPORT ... NAMESPACE|FILE)`, or config file names without a stated conflict; exported target names changing case or suffix between versions; removed upstream-documented targets or functions.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Do not rename binaries](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-rename-binaries-outside-the-names-given-by-upstream); PRs: [#50214](https://github.com/microsoft/vcpkg/pull/50214#issuecomment-3985950085), [#29952](https://github.com/microsoft/vcpkg/pull/29952#issuecomment-1453115783)

### INT-BRK: Port update that breaks existing consumers without a transition

- **Rule:** The violation is a port update that changes installed package or target names, library names, Find modules, wrappers, or pkg-config files without keeping the old interface working for a transition (e.g., a forwarding config that `find_dependency`s the new package, adds aliases, and prints a deprecation warning) and without an explicitly agreed break with the replacement documented in usage; or one that removes working integration without a reason. Existing user projects depend on that integration.
- **Check:** Diff installed `share/*/` configs, exported targets, `.pc` files, and lib/bin names between old and new versions; look for removed `unofficial-<port>` configs, `vcpkg-cmake-wrapper.cmake`, or `Find*.cmake` files without a shim, and dependents patched only to follow renamed targets.
- **Severity:** high · **Scope:** port-update
- **Sources:** PRs: [#55168](https://github.com/microsoft/vcpkg/pull/55168#pullrequestreview-5987191538), [#31551](https://github.com/microsoft/vcpkg/pull/31551#discussion_r1199960274)

### INT-OWN: CMake modules, packages, or targets under names the port doesn't own

- **Rule:** The violation is a port that installs Find modules for dependencies or other projects, configs or wrappers under package names other projects own, or targets that collide with another port's or mimic a dependency's (e.g., `ZSTD::zstd`), or whose installed configs append to `CMAKE_MODULE_PATH`. Moving such files to another `share/` directory doesn't disambiguate them, and a dependency's missing or broken config is fixed in that dependency's port (PAT-WKRD). Stray modules shadow CMake's and break consumers' own lookups.
- **Check:** `share/<port>/Find*.cmake` for other packages or upstream modules consumers can never use; `list(APPEND CMAKE_MODULE_PATH ...)` in installed configs; exported package or target names already used by existing ports; `if(NOT TARGET X)` blocks creating dependency-named targets.
- **Severity:** high · **Scope:** all
- **Sources:** [Maintainer guide: Ports must install simultaneously](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-install-simultaneously); PRs: [#38265](https://github.com/microsoft/vcpkg/pull/38265#issuecomment-2166880796), [#50214](https://github.com/microsoft/vcpkg/pull/50214#pullrequestreview-4942033904)

### INT-GEN: Port-added CMake config not generated from the build's export

- **Rule:** The violation is a config that a port or patch adds without generating it from the build, that is, `install(EXPORT)` to `<pkg>-targets.cmake` plus a `configure_package_config_file` config with `@PACKAGE_INIT@`: a Find module plus wrapper or hand-coded paths where the build knows its outputs, a raw export file installed as the config although dependencies exist, a config that doesn't find dependencies before including the targets file, or unpopulated placeholders. Generated exports get per-configuration properties for free; hand-coded configs must reproduce them by hand.
- **Check:** `<pkg>-config.cmake` that defines IMPORTED targets directly; `check_required_components` without `@PACKAGE_INIT@` ("Unknown CMake command"); empty `set_and_check` or `@PACKAGE_...@` values; port-supplied `Find*.cmake` plus wrapper where the build knows its outputs.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#24078](https://github.com/microsoft/vcpkg/pull/24078#issuecomment-1096162197), [#46137](https://github.com/microsoft/vcpkg/pull/46137#issuecomment-3190059243)

### INT-FPKG: Installed config or wrapper that breaks for some find_package calls

- **Rule:** The violation is an installed config or wrapper that fails on repeated, nested, QUIET, versioned, or component `find_package` calls: imported targets created without an `if(NOT TARGET)` guard, existing imported targets mutated, `message(FATAL_ERROR)` in wrappers, requested components neither provided nor failed at configure time, port-time decisions not baked in with `configure_file(@ONLY)`, or features newer than the oldest CMake vcpkg supports for consumer projects. Non-REQUIRED lookups that can't fail gracefully are also violations. Projects routinely reach one package through several dependents, so such configs break ordinary consumers.
- **Check:** `add_library(... IMPORTED)` without TARGET guards, FATAL_ERROR or unguarded target use in wrappers, unsubstituted `@VAR@`; test a second and a QUIET `find_package`, and build `scripts/test_ports/cmake-user` with its `cmake-3-16` feature to catch newer CMake features such as ALIAS of non-global IMPORTED targets.
- **Severity:** high · **Scope:** all
- **Sources:** [CMake guidelines: CMake versions to require](https://learn.microsoft.com/vcpkg/contributing/cmake-guidelines#cmake-versions-to-require); PRs: [#36303](https://github.com/microsoft/vcpkg/pull/36303#discussion_r1470695198), [#54705](https://github.com/microsoft/vcpkg/pull/54705#discussion_r4418558383)

### INT-FLAG: Producer build flags imposed on consumers through exported metadata

- **Rule:** The violation is installed binaries or exported metadata (CMake targets, `.pc` files, `*-config` scripts, qmake `.pri` files) that impose the producing build's settings on consumers: `-O3`, `-march=native`, `-flto`, `-fno-rtti`, sanitizer, warning, `-Werror`, or `/utf-8` options in `INTERFACE_COMPILE_OPTIONS`/`INTERFACE_LINK_OPTIONS` or the corresponding `.pc` and script flags; sanitizer instrumentation needing runtimes the port doesn't ship; or workaround flags exported instead of fixing the root cause. `-std=` and `/std:` flags follow BLD-STD. The triplet and the consumer choose these settings.
- **Check:** Grep `share/<port>/*Targets*.cmake`, `lib/pkgconfig/*.pc`, and `*-config` scripts for `-march`, `-O[0-3]`, `-flto`, `-fsanitize`, `-fno-rtti`, `-Werror`, and `/utf-8`; upstream `*_ENABLE_ASAN` or `*_ENABLE_WARNINGS` options defaulting ON; patches adding PUBLIC or INTERFACE compile options.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg PR review guide](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); PRs: [#42358](https://github.com/microsoft/vcpkg/pull/42358#issuecomment-2513165102), [#52203](https://github.com/microsoft/vcpkg/pull/52203#pullrequestreview-4440501517)

### INT-CTIM: Downloads, generation, or undeclared requirements at consume time

- **Rule:** The violation is an installed config or port-config script that, at `find_package` time, downloads (FetchContent, ExternalProject, or `file(DOWNLOAD)` fallbacks), generates files such as headers via `execute_process` instead of during the port build, or requires packages vcpkg didn't install or undeclared tools such as Python3; or that locates port-provided tools other than with `find_program(... REQUIRED)` under the host triplet's `tools/<port>`. Consume-time downloads bypass vcpkg's hash-checked acquisition, and consume-time work escapes binary caching and fails late.
- **Check:** Grep installed `share/<port>/*.cmake` and `vcpkg-port-config.cmake` for FetchContent, ExternalProject, `file(DOWNLOAD)`, `execute_process`, "Fetching" messages, `find_package` of undeclared packages, and `find_program` calls lacking vcpkg tools paths or using bare `EXISTS` checks.
- **Severity:** security · **Scope:** all
- **Sources:** PRs: [#52474](https://github.com/microsoft/vcpkg/pull/52474#discussion_r3456902342), [#47310](https://github.com/microsoft/vcpkg/pull/47310#pullrequestreview-3214704030)

### INT-VPC: vcpkg-authored pkg-config file that upstream doesn't provide

- **Rule:** The violation is a vcpkg-authored `.pc` file or module for a library that upstream doesn't canonically expose through pkg-config, or an accepted port-authored module not named as major distributions ship it (e.g., `mad.pc`). Installing an upstream `.pc.in` shipped in the release sources isn't a violation; project-specific needs belong in overlay ports or upstream. Non-native metadata becomes an unmaintained vcpkg-only interface.
- **Check:** New `*.pc.in`, `file(WRITE ... .pc)`, or `configure_file(... .pc)` in the port directory or patches without an upstream counterpart; compare chosen module names with Debian and RHEL packages.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#35813](https://github.com/microsoft/vcpkg/pull/35813#issuecomment-1877857360), [#47427](https://github.com/microsoft/vcpkg/pull/47427#issuecomment-3330328288)

### INT-STAT: Static link requirements missing from installed metadata

- **Rule:** The violation is installed metadata that doesn't let static consumers link without adding libraries by hand: an exported CMake target that doesn't list every transitive library, including dependency sub-libraries and Unix system libraries such as `m` (libm) or pthread under platform conditions; a `.pc` file that doesn't express them via `Requires.private` and `Libs.private`; or a C++ library whose metadata omits its C++ runtime. Windows SDK system libraries (`ws2_32`, `bcrypt`, ...) missing from metadata are out of scope. Static consumers otherwise fail with unresolved symbols.
- **Check:** Link minimal static consumers (x64-windows-static, x64-linux) once only via `find_package` and once only via `pkg-config --static`, in Release and Debug; look for unresolved symbols, CMake configs or `.pc` files lacking `m`, and upstream `.pc` logic that sets private libraries only for shared builds.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg_fixup_pkgconfig](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_fixup_pkgconfig); PRs: [#52902](https://github.com/microsoft/vcpkg/pull/52902#pullrequestreview-4699309526), [#28373](https://github.com/microsoft/vcpkg/pull/28373#pullrequestreview-1220362128)

### INT-WRAP: vcpkg-cmake-wrapper.cmake that changes the official module's interface

- **Rule:** The violation is a `vcpkg-cmake-wrapper.cmake` that does more than add vcpkg particulars (debug names, static transitive dependencies, triplet linkage) to an official CMake Find module or config: it drops or changes the module's documented variables and targets, adds vcpkg-only variables, invents an interface, or makes module and config modes disagree. Projects outside vcpkg rely on that contract.
- **Check:** For new or changed `share/<Pkg>/vcpkg-cmake-wrapper.cmake`, check whether CMake ships `Find<Pkg>.cmake` and whether documented results such as `JPEG::JPEG` survive; flag `<Pkg>_LIBRARIES` redefined as targets, `*_USE_STATIC_LIBS` branches, or targets created from scratch. Patches only filling `TARGET_RUNTIME_DLLS` are disputed.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#35559](https://github.com/microsoft/vcpkg/pull/35559#issuecomment-1848389510), [#36111](https://github.com/microsoft/vcpkg/pull/36111#issuecomment-1888495007)

### INT-PCLB: .pc Libs entries that don't match the installed libraries

- **Rule:** The violation is a `.pc` `Libs` entry that doesn't name the libraries actually installed for each configuration and linkage (debug postfixes, `-static` suffixes, MSVC lib-prefixed or versioned names), that advertises Unix-only libraries (`-lm`) or GNU-only flags such as `-Wl,-rpath` for MSVC, or that doesn't list independent system libraries last; or a mismatch fixed by renaming binaries instead of with `vcpkg_replace_string` or patches, or with broad replacements of short tokens. Mismatched names break MSVC, Meson, and autotools consumers.
- **Check:** Compare `-l` names in `lib/pkgconfig` and `debug/lib/pkgconfig` with files in `lib/` and `debug/lib/`; run `pkg-config --libs [--static]` for Release and Debug consumers and look for LNK1181 or "cannot find -l" errors.
- **Severity:** high · **Scope:** all
- **Sources:** [Installation tree layout: pkgconfig](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout#layout-pkgconfig); PRs: [#54959](https://github.com/microsoft/vcpkg/pull/54959#pullrequestreview-5835227960), [#51725](https://github.com/microsoft/vcpkg/pull/51725#issuecomment-4443459137)

### INT-DROP: Upstream's CMake config or pkg-config files dropped, replaced, or not installed

- **Rule:** The violation is a port that doesn't install the CMake config or pkg-config files upstream provides on every platform, including files the build generates but doesn't install; that deletes or replaces them instead of repairing defects with fixups or minimal patches; or that keeps an unofficial export after upstream ships an official one, instead of switching to it and updating dependents. Missing integration that upstream doesn't provide isn't a violation, so port-authored configs are optional. Users expect upstream's bindings, which upstream maintains.
- **Check:** `file(REMOVE)` of `*.pc` (see INT-PCF) or `*Config.cmake` in the portfile; port-supplied configs where upstream ships its own; upstream `install(EXPORT)` or `.pc.in` with nothing installed; triplets lacking `share/<pkg>` configs; unofficial exports kept after upstream adopted an official one.
- **Severity:** medium · **Scope:** all
- **Sources:** [PR review checklist: c000010](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000010); [vcpkg PR review guide](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); PRs: [#26188](https://github.com/microsoft/vcpkg/pull/26188#issuecomment-1212330371), [#31150](https://github.com/microsoft/vcpkg/pull/31150#issuecomment-1631231745)

### INT-NPC: Exported targets or configs that need pkg-config at consume time

- **Rule:** The violation is an exported target or installed config that needs pkg-config at consume time: `PkgConfig::` targets in exported link interfaces, `find_dependency(PkgConfig)`, or `pkg_check_modules` or `pkg_search_module` in installed configs, typically after a patch switched a working CMake lookup to pkg-config or used pkg-config for a dependency that ships a CMake config or official Find module. A build that needs pkg-config links `<PREFIX>_LINK_LIBRARIES` so nothing leaks into the export; lookups that don't reach the export follow BLD-FIND. MSVC users usually lack pkg-config, and it ignores multi-config generators.
- **Check:** Grep patches and installed `share/**/*.cmake` for `find_package(PkgConfig)`, `pkg_check_modules`, `pkg_search_module`, and `PkgConfig::`, especially for dependencies that ship CMake configs; inspect exported `INTERFACE_LINK_LIBRARIES` for `PkgConfig::` entries.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#52891](https://github.com/microsoft/vcpkg/pull/52891#discussion_r3825428562), [#49070](https://github.com/microsoft/vcpkg/pull/49070#discussion_r2660412800)

### INT-LINK: CMake or pkg-config names that differ by linkage

- **Rule:** The violation is a package whose consumers must use different CMake package, target, or pkg-config module names on static and dynamic triplets, such as separate `*_static`/`*_shared` targets or components, instead of letting the triplet choose linkage. When upstream's names differ by linkage, the fix is an INTERFACE target or alias that selects the installed variant; a uniform usage instruction with generator expressions is only a fallback (USE-VRBT). Upstream `_static` file suffixes themselves are legitimate. Uniform names keep consumer code triplet-independent.
- **Check:** Exported target or `.pc` names containing static/shared; usage differing between x64-windows and x64-windows-static; dependents patched with `$<IF:$<TARGET_EXISTS:...>>`, a symptom of the missing alias; configs unconditionally creating aliases for both variants.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Do not rename binaries](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#do-not-rename-binaries-outside-the-names-given-by-upstream); [Maintainer guide: Only static or shared](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#only-static-or-shared); PRs: [#48996](https://github.com/microsoft/vcpkg/pull/48996#issuecomment-3678013971), [#25004](https://github.com/microsoft/vcpkg/pull/25004#pullrequestreview-992589377)

### INT-HAND: Hand-written config or Find module that isn't portable

- **Rule:** The violation is a hand-written config, wrapper, or Find module that searches beyond vcpkg's `lib` and `debug/lib` (no `NO_DEFAULT_PATH`, PATHS turned into HINTS), calls `find_library` with `REQUIRED` or without checking the result, or hardcodes platform-specific file names instead of using `CMAKE_STATIC_LIBRARY_PREFIX`/`SUFFIX` or `NAMES_PER_DIR` and plain system names (`ws2_32`, not `ws2_32.lib`); or that creates INTERFACE imported targets carrying library paths instead of `UNKNOWN` imported targets with per-configuration locations (Windows DLLs use `SHARED IMPORTED` with `IMPORTED_IMPLIB`, INT-IMPL). Hardcoded names break other platforms such as MinGW, and default search paths can pick up system libraries.
- **Check:** Literal `lib*.a` or `*.lib` names, removed `NO_DEFAULT_PATH`, or PATHS turned into HINTS in `ports/<port>/*.cmake(.in)` and patches; INTERFACE IMPORTED targets carrying library paths; `find_library(... REQUIRED)` inside configs.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#51234](https://github.com/microsoft/vcpkg/pull/51234#discussion_r3114241772), [#31453](https://github.com/microsoft/vcpkg/pull/31453#discussion_r1194757991)

### INT-IMPL: Windows DLL exported without its import library

- **Rule:** The violation is a hand-written or patched CMake target for a Windows DLL that isn't `SHARED IMPORTED` with `IMPORTED_IMPLIB` set to the import library and `IMPORTED_LOCATION` set to the DLL, such as an `UNKNOWN` target whose location is the DLL. Consumers then pass the DLL to the linker.
- **Check:** `add_library(... UNKNOWN IMPORTED)` or `IMPORTED_LOCATION` pointing at `bin/*.dll` without `IMPORTED_IMPLIB`; consumer `LNK1107: invalid or corrupt file` errors.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#52689](https://github.com/microsoft/vcpkg/pull/52689#pullrequestreview-4622003238)

### INT-SPAN: One CMake package spanning independently released ports

- **Rule:** The violation is one CMake package or config spanning several ports that package related upstream components with independent repositories and release cycles, or a config that reaches into another port's internals, instead of each port shipping its own CMake package. Tightly coupled components can instead be features of one port. A shared config couples ports whose versions move independently.
- **Check:** New ports from the same upstream family that share one config or targets file, or configs that include files owned by another port.
- **Severity:** medium · **Scope:** new-port
- **Sources:** PRs: [#54705](https://github.com/microsoft/vcpkg/pull/54705#discussion_r4499297698)

## USE: Usage text

### USE-VRBT: Printed usage that doesn't work verbatim

- **Rule:** The violation is usage that vcpkg prints, custom or generated, that doesn't work verbatim: a target referenced without its `find_package`; consumers needing extra definitions (e.g., `NOMINMAX`) or include paths; names (packages in exact case, targets, pkg-config modules, variables, paths) not installed for the enabled features on every supported triplet, or invented, copied from another port, or stale after a layout change; internal helpers such as `*_compiler_flags` or other targets users don't link directly; instructions that hold only for one linkage, platform, feature set, or plugin set, such as aggregate targets whose contents vary with features; feature-provided targets without the providing feature named; or missing mandatory steps (required exports, behavior-changing triplet variables). When names differ by linkage and no alias or INTERFACE target exists (INT-LINK), a uniform instruction such as `$<IF:$<TARGET_EXISTS:a>,a,b>` is the fallback. Users copy usage verbatim, so errors break their builds.
- **Check:** Paste `vcpkg print-usage <port>:<triplet>` output into a minimal CMake project that uses the vcpkg toolchain and includes a main public header; configure, build, and link Release and Debug on x64-windows, x64-windows-static, and x64-linux, flagging "target was not found", "Could not find a package configuration file", C1083, or LNK1104. Compare names with the installed `share/<pkg>/*Config.cmake`, `*Targets.cmake`, `add_library(... IMPORTED)` calls, `INTERFACE_LINK_LIBRARIES`, `.pc` files, and documented paths; flag helper or underscore targets, inspect feature-gated targets, and check that advice such as adding `tools/` to PATH holds for Debug.
- **Severity:** high · **Scope:** all
- **Sources:** [Usage documentation: Overview](https://learn.microsoft.com/vcpkg/maintainers/handling-usage-files#overview); [Usage documentation: Supplying a usage file](https://learn.microsoft.com/vcpkg/maintainers/handling-usage-files#supplying-a-usage-file); PRs: [#35412](https://github.com/microsoft/vcpkg/pull/35412#issuecomment-1833242760), [#44263](https://github.com/microsoft/vcpkg/pull/44263#issuecomment-2709640841), [#45436](https://github.com/microsoft/vcpkg/pull/45436#discussion_r2132641167), [#40673](https://github.com/microsoft/vcpkg/pull/40673#issuecomment-2318331446)

### USE-INST: Port usage file left uninstalled with the install check silenced

- **Rule:** The violation is a `usage` file in the port directory that isn't installed as `share/${PORT}/usage`, normally with `file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")`, while `VCPKG_POLICY_SKIP_USAGE_INSTALL_CHECK` silences the post-build check that reports it; a file that isn't usage text gets another name instead. Appending feature-specific notes to the installed copy in the portfile is fine. The maintained usage never reaches users, who see heuristically generated usage instead.
- **Check:** A `usage` file in the port directory together with `VCPKG_POLICY_SKIP_USAGE_INSTALL_CHECK` in `portfile.cmake`, which hides the post-build message "this port contains a file named "usage" but didn't install it"; no `share/${PORT}/usage` in the installed package.
- **Severity:** medium · **Scope:** all
- **Sources:** [Usage documentation: Supplying a usage file](https://learn.microsoft.com/vcpkg/maintainers/handling-usage-files#supplying-a-usage-file); [Policies: VCPKG_POLICY_SKIP_USAGE_INSTALL_CHECK](https://learn.microsoft.com/vcpkg/reference/policies#vcpkg_policy_skip_usage_install_check); PRs: [#45923](https://github.com/microsoft/vcpkg/pull/45923#pullrequestreview-2918615325), [#51353](https://github.com/microsoft/vcpkg/pull/51353#discussion_r3134073630)

### USE-DUPL: Custom usage file substantially identical to generated usage

- **Rule:** The violation is a `ports/<port>/usage` file, with its install line, supplied although `vcpkg print-usage --generated` is correct and complete, such as a file that differs from the generated text only in indentation or the heuristic disclaimer. Redundant copies drift from what the port installs. Where generated usage is correct, an empty `share/${PORT}/usage-accurate` marker, which drops the heuristic warning, can be installed instead of copying the text.
- **Check:** Install the port and compare `vcpkg print-usage <port>:<triplet>` with `vcpkg print-usage --generated <port>:<triplet>`; for new ports, ask the contributor to confirm the generated text is accurate.
- **Severity:** medium · **Scope:** all
- **Sources:** [Usage documentation: Overview](https://learn.microsoft.com/vcpkg/maintainers/handling-usage-files#overview); [Usage documentation: Affirming generated usage](https://learn.microsoft.com/vcpkg/maintainers/handling-usage-files#affirming-generated-usage); [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); PRs: [#53527](https://github.com/microsoft/vcpkg/pull/53527#discussion_r3884053488), [#54372](https://github.com/microsoft/vcpkg/pull/54372#discussion_r4233671631)

### USE-SHRT: Usage that isn't a short synopsis of upstream's recommended targets

- **Rule:** The violation is usage that is more than the minimum integration with the imported targets upstream recommends: implementation-specific targets where an implementation-agnostic one such as `JPEG::JPEG` exists; separately consumable APIs not listed separately, or other targets listed as instructions instead of in comments; or banners, URLs, install commands, linkage or triplet explanations, tool instructions such as `x-add-path`, upstream FetchContent or `add_subdirectory` blocks, legacy variables, bare `#include` advice, `${VCPKG_*}` paths, and patterns that only work through vcpkg wrappers. Longer guidance belongs in the manifest's `"documentation"` field. Extra material buries the lines users need to copy.
- **Check:** Usage with many targets or lines, URLs or ASCII art, `vcpkg install` lines, `include_directories(${X_INCLUDE_DIRS})`, or sub-port notes in a meta-port such as boost; a long target list can signal a packaging problem.
- **Severity:** low · **Scope:** all
- **Sources:** [Usage documentation: Content format](https://learn.microsoft.com/vcpkg/maintainers/handling-usage-files#content-format); PRs: [#38704](https://github.com/microsoft/vcpkg/pull/38704#discussion_r1597885398), [#36195](https://github.com/microsoft/vcpkg/pull/36195#discussion_r1456387357)

### USE-TMPL: Custom usage that deviates from the standard template

- **Rule:** The violation is a custom usage file that doesn't follow the documented template: a first line other than `<port> provides CMake targets:` (port name, not package name) or `<port> is header-only and can be used from CMake via:`; snippets without a preceding blank line or not indented by two spaces; snippets that depart from the `find_package(<Pkg> CONFIG REQUIRED)` and `target_link_libraries(main PRIVATE <targets>)` form, such as a consumer target other than `main`; header-only usage that doesn't pair `find_path` with `target_include_directories`; the heuristic disclaimer; or a missing final newline. Template usage reads like generated usage, so users find the same structure in every port. Normalizing an edited usage file to the template is expected and isn't churn (PR-CHRN).
- **Check:** The first line, tab or four-space indentation, a consumer target other than `main`, "heuristically generated" text in a custom file, or `\ No newline at end of file`.
- **Severity:** low · **Scope:** all
- **Sources:** [Usage documentation: Content format](https://learn.microsoft.com/vcpkg/maintainers/handling-usage-files#content-format); PRs: [#41150](https://github.com/microsoft/vcpkg/pull/41150#discussion_r1777649666), [#53133](https://github.com/microsoft/vcpkg/pull/53133#discussion_r3693634000)

### USE-NCMK: pkg-config snippets or incomplete find_library recipes in usage for non-CMake packages

- **Rule:** The violation is usage for a package consumed through pkg-config that gives `find_package(PkgConfig)` or `pkg_check_modules` snippets, which misbehave on Windows, instead of naming the pkg-config modules as generated usage does; the 2022–2023 practice of requesting such snippets is superseded. For a package with neither CMake config nor pkg-config files, the violation is missing or untested usage, or a recipe that doesn't use `find_path` and one `find_library` per library, with platform-specific names and debug/release handled. The absence of a CMake config is not itself a violation. Such packages are only as usable as their usage text.
- **Check:** Usage containing `pkg_check_modules` or `find_package(PkgConfig`; a package with no `share/<pkg>/*Config.cmake`, `.pc` file, or usage file; a single `find_library` expected to find several libraries or both configurations.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#35813](https://github.com/microsoft/vcpkg/pull/35813#discussion_r1441172003), [#24584](https://github.com/microsoft/vcpkg/pull/24584#issuecomment-1121969958)

## LIC: License and copyright

### LIC-SPDX: License expression missing, invalid, or not covering everything installed

- **Rule:** The violation is a `vcpkg.json` `"license"` that is missing (in a new port, or in a touched port that lacks one), isn't a valid SPDX 3.19 expression or `null` (DocumentRefs and free text aren't valid), contradicts upstream's grant (BSD-3-Clause text is not MIT), or doesn't cover, combined with AND (e.g., `MIT AND BSL-1.0`), everything always installed or compiled in: vendored, derived, or downloaded third-party code, installed tools, and data-generated tables, unless that part is removed or unvendored. Unbuilt sources and separately packaged dependencies, which declare their own licenses, don't count; content a feature adds is covered by that feature's own license (LIC-FLIC), and `null` fits only per LIC-NULL. License metadata feeds SBOMs and users' compliance decisions.
- **Check:** Compare `"license"` with upstream LICENSE, COPYING, and NOTICE files, per-file headers of installed headers and compiled sources, and vendored directories (`third_party/`, `extern/`, `contrib/`); flag, e.g., an MIT-only declaration when installed files carry BSD, BSL-1.0, Zlib, or Apache-2.0 terms. Also flag values that aren't valid SPDX expressions and a `vcpkg.json` without `"license"`, which the PR workflow only warns about.
- **Severity:** legal · **Scope:** all
- **Sources:** [vcpkg.json: license](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#license); [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); [untrustedPR workflow](https://github.com/microsoft/vcpkg/blob/master/.github/workflows/untrustedPR.yml); PRs: [#52310](https://github.com/microsoft/vcpkg/pull/52310#pullrequestreview-4472695426), [#54076](https://github.com/microsoft/vcpkg/pull/54076#pullrequestreview-5313704141), [#28032](https://github.com/microsoft/vcpkg/pull/28032#discussion_r1033088067)

### LIC-CPYR: Applicable license texts or notices missing from copyright

- **Rule:** The violation is a `share/${PORT}/copyright` that doesn't aggregate every license text and attribution notice in the packaged upstream sources that applies to installed content, including license blocks that repeat the same text for different copyright holders: all upstream license files (e.g., COPYING plus COPYING.LESSER), Apache-2.0 NOTICE files, and licenses of vendored or derived code compiled into libraries or tools. When an applicable text is absent from the packaged sources, a missing `vcpkg_install_copyright(COMMENT ...)` that identifies the affected content and points to an authoritative source for the text is also a violation; copying the text in is LIC-EDIT's. License files or LICENSES folders installed separately in `share/<port>/`, file lists not updated when an update renames or adds license files, and copies of the licenses of declared vcpkg dependencies, even statically linked ones, are also violations: those ports install their own copyright files. Redistribution requires these texts. `vcpkg_install_copyright(FILE_LIST ...)` is preferred for new code; an existing `file(INSTALL ... RENAME copyright)` is acceptable.
- **Check:** Compare the files passed to `vcpkg_install_copyright` or `file(INSTALL ... RENAME copyright)` with `LICENSE*`, `COPYING*`, and `NOTICE*` files in the source root and vendored directories; for a license the sources name but don't contain, look for a `COMMENT` pointing to an authoritative source; flag `share/<port>/` holding extra license files or LICENSES folders, copyright files repeating a declared dependency's license, and the error "vcpkg_install_copyright was passed a non-existing path".
- **Severity:** legal · **Scope:** all
- **Sources:** [Maintainer guide: Install copyright file](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#install-copyright-file); [vcpkg_install_copyright](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_install_copyright); [PR review guide](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); PRs: [#47014](https://github.com/microsoft/vcpkg/pull/47014#discussion_r2324410686), [#53220](https://github.com/microsoft/vcpkg/pull/53220#pullrequestreview-4870205048), [#25239](https://github.com/microsoft/vcpkg/pull/25239#issuecomment-1171623665)

### LIC-EDIT: Copyright text not taken unedited from upstream's own license files

- **Rule:** The violation is a copyright file not built from the packaged source's own license files, unedited: forwarding stubs ("see LICENCE"), lists of file names, regex-extracted excerpts, hand transcriptions, text the source doesn't authorize (e.g., from the project a fork derives from), or copies of license text absent from the packaged upstream sources, whether committed to the port, written by the portfile, or downloaded. vcpkg isn't the licensor, so only upstream's own text states the terms. Notices that exist only in headers are covered by passing one representative header to `vcpkg_install_copyright`; a text the packaged sources lack, including a non-text license such as a PDF, is covered by a `vcpkg_install_copyright(COMMENT ...)` that identifies the affected content and points to an authoritative source.
- **Check:** Read the installed copyright and how the portfile produces it; flag `string(REGEX)` or `file(STRINGS)` extraction, license text written with `file(WRITE)`, license or `copyright` files committed under `ports/<port>/`, and license files downloaded separately from the packaged sources.
- **Severity:** legal · **Scope:** all
- **Sources:** [Maintainer guide: Install copyright file](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#install-copyright-file); [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); [PR review guide](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); [libunibreak portfile](https://github.com/microsoft/vcpkg/blob/master/ports/libunibreak/portfile.cmake); PRs: [#24781](https://github.com/microsoft/vcpkg/pull/24781#issuecomment-1132066338), [#54564](https://github.com/microsoft/vcpkg/pull/54564#pullrequestreview-5621102638)

### LIC-NULL: Guessed SPDX expression where null belongs, or null where an expression fits

- **Rule:** The violation is a misleading SPDX expression: an identifier guessed for a non-standard variant of a known license (MIT with extra clauses), for custom restrictions such as unRAR's, or for licensing that can't be identified confidently, where `"license": null` with the copyright file explaining the situation belongs; or an AND expression assembled from whichever license files exist although not all terms apply to the installed content. `null` outside those three cases is also a violation. A wrong identifier misstates users' obligations.
- **Check:** Compare license texts with SPDX templates; flag AND expressions assembled from whichever license files exist and identifiers guessed for non-standard text. Treat an existing `null` as intentional and inspect the copyright file instead.
- **Severity:** legal · **Scope:** all
- **Sources:** [vcpkg.json: license](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#license); PRs: [#32475](https://github.com/microsoft/vcpkg/pull/32475#discussion_r1427364454), [#32528](https://github.com/microsoft/vcpkg/pull/32528#pullrequestreview-1529038962)

### LIC-RDST: Content that may not legally be redistributed

- **Rule:** The violation is downloaded or installed content whose terms don't permit the redistribution vcpkg performs: a non-OSS or commercial license without that permission, installed artifacts (e.g., PDBs, SDK files) outside the license's redistributable set or shipped without its terms, downloaded sources containing proprietary or unclear-redistribution material even behind a disabled feature, an upstream violation of a bundled component's license, or disputed provenance. These remain violations until upstream resolves them. Shipping such content exposes vcpkg and its users to legal claims.
- **Check:** For prebuilt, NuGet, or SDK ports, compare installed files with the license's redistributable list; check that vendored components keep their required notices upstream; question sources named in DMCA or provenance disputes.
- **Severity:** legal · **Scope:** new-port
- **Sources:** PRs: [#53127](https://github.com/microsoft/vcpkg/pull/53127#pullrequestreview-4824578623), [#51956](https://github.com/microsoft/vcpkg/pull/51956#discussion_r3344804586)

### LIC-FLIC: Differently licensed feature content without a feature license

- **Rule:** The violation is a feature that installs or compiles in content under terms the port's `"license"` doesn't cover without declaring the feature's own `"license"` and adding its notices to the copyright file when the feature is enabled, or a feature that only switches to a licensing upstream discourages when upstream offers alternative licensings and states a preference. Users enabling the feature otherwise get content whose terms the metadata doesn't declare.
- **Check:** Features enabling GPL-only, proprietary, or otherwise differently licensed code without a feature `"license"` or matching copyright entries; features that only switch to a license variant upstream discourages.
- **Severity:** legal · **Scope:** all
- **Sources:** [vcpkg.json: feature license](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#feature-license); PRs: [#51956](https://github.com/microsoft/vcpkg/pull/51956#discussion_r3344804586), [#41618](https://github.com/microsoft/vcpkg/pull/41618#issuecomment-2632911890)

### LIC-GPL: Deprecated or wrongly chosen GPL-family SPDX identifier

- **Rule:** The violation is a GPL, LGPL, or AGPL license declared with a deprecated SPDX identifier (`GPL-2.0`, `LGPL-2.1+`) instead of a current one (`GPL-2.0-only`, `LGPL-2.1-or-later`), or with -only or -or-later chosen from COPYING, which never says, instead of from upstream's actual grant (source headers saying "or (at your option) any later version", the README, or a licensing FAQ). When upstream is silent or contradictory, keeping the deprecated identifier and asking upstream is correct; a guessed variant is a violation. The choice affects license compatibility.
- **Check:** Deprecated-license notices from the PR workflow (which `vcpkg format-manifest` doesn't catch); bare GPL/LGPL/AGPL version identifiers or `+` suffixes; grep installed headers and sources for "any later version" and compare with the declared variant.
- **Severity:** legal · **Scope:** all
- **Sources:** PRs: [#43863](https://github.com/microsoft/vcpkg/pull/43863#discussion_r1962720861), [#53324](https://github.com/microsoft/vcpkg/pull/53324#issuecomment-5247656916)

## PLT: Platform and triplet support

### PLT-BRKN: Port broken or hacked to pass on an official triplet that "supports" allows

- **Rule:** The violation is an official CI triplet that the port's `"supports"`, or a tested feature's, allows but on which the port doesn't really work: the build fails, or it was made to pass with a hack such as disabling debug builds or installing an empty package where the build silently produced nothing. Errors such as x86-only intrinsics or SSE headers on ARM are port bugs. `"supports"` tells users where the port works, so users of that triplet get failed or useless installs. The remedy is a working build or an exclusion backed by evidence; a cascade from a dependency that excludes the triplet is neither a failure of the port nor such evidence (PLT-NARW).
- **Check:** Compare `"supports"` with per-triplet CI results. Read the "failure logs for <triplet>" artifacts (`*-out.log`; console output is insufficient) and `REGRESSION:` lines naming the port, and compare with master or the baseline version before attributing a failure to the PR; rule out infrastructure outages. Binary- and asset-cache hits can let CI pass without rebuilding changed sources, so also install from source with binary caching disabled (`--binarysource=clear`) on the triplets a fix targets plus x64-windows or x64-linux. Look for "The folder /include is empty" or `VCPKG_POLICY_EMPTY_INCLUDE_FOLDER` on one platform, `set(VCPKG_BUILD_TYPE release)` for one platform, and errors like "This header is specific to X86, X64 and ARM64EC targets" or C3861 on intrinsics.
- **Severity:** high · **Scope:** all
- **Sources:** [PR review checklist: c000006](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000006); [vcpkg.json: supports](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#supports); PRs: [#52495](https://github.com/microsoft/vcpkg/pull/52495#issuecomment-4775597580), [#48026](https://github.com/microsoft/vcpkg/pull/48026#issuecomment-3466293018), [#47918](https://github.com/microsoft/vcpkg/pull/47918#issuecomment-3434660280)

### PLT-NARW: "supports" narrowed without evidence of real incompatibility

- **Rule:** The violation is a `"supports"` exclusion without evidence (a build or configure error, or an upstream statement) that the configuration can't work for anyone, not just in one environment, CI image, or toolchain setup. This includes exclusions citing dependencies vcpkg provides, copied from a dependency's `"supports"` or from upstream's marketing matrix or CI notes, or covering trivially fixable breaks; allowlists where known-bad exclusions fit, since unknown platforms stay supported (prebuilt-binary ports list exactly the shipped platforms); and exclusions kept after an update fixes them. A failure caused only by a dependency excluding a triplet isn't evidence that the port's `"supports"` is too broad: vcpkg reports such cascades, and an overlay or another version of the dependency may support the triplet. Over-restriction hides working platforms from users and CI.
- **Check:** `"supports"` narrowed without a linked log or upstream reference; previously working platforms dropped; allowlists like `linux | osx`; expressions identical to a dependency's (e.g., wangle copying folly's). Verify suspect exclusions with `--allow-unsupported`, and don't count cascade failures as evidence of a too-broad `"supports"`. Copyleft ports that fail on Xbox may simply be marked `!xbox`.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg.json: supports](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#supports); [PR review checklist: c000006](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000006); [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); PRs: [#52231](https://github.com/microsoft/vcpkg/pull/52231#issuecomment-4646368139), [#30333](https://github.com/microsoft/vcpkg/pull/30333#issuecomment-1481514121), [#45176](https://github.com/microsoft/vcpkg/pull/45176#issuecomment-2829524095)

### PLT-FAIL: Platform limit enforced by a portfile failure instead of "supports"

- **Rule:** The violation is an unsupported platform or feature/platform combination rejected in the portfile, typically by a `message(FATAL_ERROR)` platform check, instead of declared in port- or feature-level `"supports"` in `vcpkg.json`. vcpkg can then reject the configuration only after building its dependencies, so users build them only to fail. Only conditions that platform expressions can't express, such as minimum compiler versions or MSVC versus clang-cl, are checked at configure time with a clear error (plus a commented baseline entry, CI-SUPP).
- **Check:** `if(VCPKG_TARGET_IS_...) message(FATAL_ERROR ...)` or feature/platform FATAL_ERROR checks without a matching `"supports"`; calls to the removed `vcpkg_fail_port_install(`, whose message says to move such limits to `supports`; `"supports"` terms that try to encode compiler versions.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg.json: supports](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#supports); [vcpkg_fail_port_install](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_fail_port_install); [PR review checklist: c000001](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist#c000001); PRs: [#29150](https://github.com/microsoft/vcpkg/pull/29150#issuecomment-1404157602), [#48059](https://github.com/microsoft/vcpkg/pull/48059#discussion_r2487691995)

### PLT-EXCL: "supports" logic that excludes other configurations than intended

- **Rule:** The violation is a port or feature `"supports"` expression whose boolean logic doesn't match the PR's stated intent: `windows & !arm64` drops every non-Windows platform whereas `!(windows & arm64)` drops only Windows ARM64; `arm` also matches arm64 (including arm64-osx); and `linux & !static` leaves no official CI triplet to test the port (NEW-NOCI). A wrong expression silently removes platforms that used to work.
- **Check:** Evaluate the old and new expressions for windows, linux, osx, android, uwp, arm64, static, and staticcrt; compare the result with the PR's title and description and with CI coverage.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg.json: supports](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#supports); PRs: [#28022](https://github.com/microsoft/vcpkg/pull/28022#discussion_r1034649722), [#23034](https://github.com/microsoft/vcpkg/pull/23034#discussion_r805106335)

### PLT-FEAT: Feature-only platform limit not declared on the feature

- **Rule:** The violation is a platform limit that only a feature has but that isn't declared as that feature's own `"supports"`, derived from its own requirements: port-level `"supports"` or ci.baseline.txt entries for a feature-only failure; a feature useless without a platform-limited dependency that platform-qualifies the dependency instead of declaring its own `"supports"` and keeping the dependency unconditional; a feature `"supports"` copied from another feature; or a feature documented as a no-op on some platforms that still does something there. Requests for the feature on unsupported platforms are then silently ignored instead of failing clearly, or the whole port loses platforms. DEP-PLAT covers dependencies needed only on some platforms by otherwise portable ports or features.
- **Check:** Port-level `"supports"` or baseline entries for feature-only failures; features whose dependencies are all platform-qualified (e.g., alsa only on linux) but that lack a feature `"supports"`; a feature `"supports"` identical to another feature's; what features documented as no-ops install on those platforms.
- **Severity:** medium · **Scope:** all
- **Sources:** [vcpkg.json: feature supports](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#feature-supports); PRs: [#44722](https://github.com/microsoft/vcpkg/pull/44722#discussion_r2023531913), [#27740](https://github.com/microsoft/vcpkg/pull/27740#pullrequestreview-1179985843)

### PLT-NICH: vcpkg-only enablement of niche toolchains or platforms upstream doesn't want

- **Rule:** The violation is piecemeal patches for toolchain variants (e.g., mingw-lite) or large platform-enablement patches upstream doesn't want (e.g., X11 libraries on Windows) when upstream isn't interested and no committed contributors maintain them. vcpkg can't maintain that surface. Small port-local workarounds that make a platform work are acceptable technical debt if they don't worsen other triplets.
- **Check:** Patches conditioned on unusual toolchains or platforms without upstream links or upstream interest; whether platform workarounds alter behavior on existing triplets.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#54407](https://github.com/microsoft/vcpkg/pull/54407#issuecomment-6348148881), [#21584](https://github.com/microsoft/vcpkg/pull/21584#pullrequestreview-853465866)

### PLT-ARCH: Piecemeal multi-architecture support in scripts or triplets

- **Rule:** The violation is piecemeal support for a list-valued `VCPKG_TARGET_ARCHITECTURE` (for example macOS universal binaries) added to scripts or triplets without a long-term strategy and post-build checks that verify every claimed architecture is present. Multi-architecture builds aren't a first-class vcpkg feature, and unverified support can install binaries that lack a claimed architecture. A port that doesn't support multi-architecture builds isn't a violation.
- **Check:** Triplets, scripts, or portfiles that set several `VCPKG_OSX_ARCHITECTURES` or `CMAKE_OSX_ARCHITECTURES` values, and whether anything verifies each claimed architecture in the installed binaries (e.g., `lipo -info`). Don't flag missing multi-architecture support, especially in ports with assembly or architecture-specific code.
- **Severity:** medium · **Scope:** all
- **Sources:** PRs: [#25299](https://github.com/microsoft/vcpkg/pull/25299#pullrequestreview-1016009052), [#22978](https://github.com/microsoft/vcpkg/pull/22978#issuecomment-1310963495)

## CI: CI, baselines, and testing

### CI-DEPS: Dependent ports or test ports broken by the change

- **Rule:** The violation is a change that breaks reverse dependencies or vcpkg-ci test ports without fixing them in the same PR by patching or updating dependents, adjusting test ports, or constraining new dependencies by platform or feature. This covers REGRESSION and "cascaded, but it is required to pass" failures in other ports, whether left in place or recorded in ci.baseline.txt, and API breaks in dependents' code that CI doesn't build, such as non-default features. The registry ships one version of each port, so every user of a broken dependent is affected.
- **Check:** CI "REGRESSION: <other-port>:<triplet>" lines and their logs; ci.baseline.txt entries added for dependents; reverse dependencies found by grepping ports/*/vcpkg.json for the changed port or its targets, checked for removed or changed APIs; `vcpkg depend-info` or `--dry-run` installs with `--overlay-ports=scripts/test_ports` to find newly unsupported dependencies.
- **Severity:** high · **Scope:** port-update
- **Sources:** [Maintainer guide: Make separate pull requests per port](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#make-separate-pull-requests-per-port); PRs: [#42678](https://github.com/microsoft/vcpkg/pull/42678#issuecomment-2902024580), [#51046](https://github.com/microsoft/vcpkg/pull/51046#issuecomment-4212471836)

### CI-COMB: Feature, feature combination, or core that fails where "supports" allows it

- **Rule:** The violation is a feature, a combination of features, or the core alone that fails to build or link on a triplet the port's and the feature's `"supports"` allow, for example a static all-feature build that doesn't link. Users may request any combination, while PR CI's `vcpkg x-test-features` covers only the core alone, each feature alone, and all features combined. A component without which the core can't build, link, or do its basic task, offered as a feature instead of built unconditionally, is also a violation (DEP-FUNC); whether other components are default features follows DEP-DFLT. Genuinely unsupported features get a feature-level `"supports"` (PLT-FEAT).
- **Check:** CI "There are some feature test problems!" or "<feature-spec> build failed but was expected to pass"; new ci.feature.baseline.txt entries for the port; locally `vcpkg x-test-features <port>` or `vcpkg install <port>[*]:<triplet>` on x86-windows, x64-windows, x64-windows-static, and x64-linux; core builds that fail, or can't do their basic task, without a feature.
- **Severity:** high · **Scope:** all
- **Sources:** [vcpkg x-test-features](https://learn.microsoft.com/vcpkg/commands/test-features); PRs: [#52937](https://github.com/microsoft/vcpkg/pull/52937#issuecomment-5060581015), [#53645](https://github.com/microsoft/vcpkg/pull/53645#issuecomment-5474209012)

### CI-UNEX: ci.baseline.txt entry without a demonstrated, understood failure

- **Rule:** The violation is a new scripts/ci.baseline.txt entry without a reproducible failure in a linked CI run, without an understood cause, without a `# reason` comment, or outside its alphabetical position among the existing entries. Sporadic ICEs and infrastructure hiccups are rerun, not recorded. An entry stops PR CI from testing the port, and its dependents, on that triplet, so an unjustified one hides regressions. Whether a limit belongs in the baseline or in `"supports"` follows CI-SUPP.
- **Check:** Added `<port>:<triplet>=fail|skip` lines: a linked failing CI run, a stated cause, a comment, and alphabetical placement (`vcpkg format-feature-baseline`, which the PR workflow runs, sorts only consecutive entries between comment or blank lines); one-off failures cited as justification.
- **Severity:** medium · **Scope:** ci-baseline
- **Sources:** [ci.baseline.txt](https://github.com/microsoft/vcpkg/blob/master/scripts/ci.baseline.txt); [Maintainer guide: Ports must be tested in at least one official triplet](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-be-tested-in-at-least-one-official-triplet); PRs: [#28332](https://github.com/microsoft/vcpkg/pull/28332#discussion_r1058958656), [#31084](https://github.com/microsoft/vcpkg/pull/31084#issuecomment-1522141731)

### CI-SUPP: Limit recorded in the CI baseline instead of "supports", or the reverse

- **Rule:** The violation is a limit recorded in the wrong place. Limits that apply to everyone (upstream doesn't support the platform, or the build can't work there) belong in `"supports"`, sparing users from building dependencies only to fail; scripts/ci.baseline.txt records only the build lab's inability to test what users can build (missing SDK, old NDK, CI-only failure). The only library-linkage term that belongs in `"supports"` is `!(static & staticcrt)` for `ONLY_DYNAMIC_LIBRARY` (BLD-SCRT). Limits `"supports"` can't express (compiler identity or version, e.g. clang-only) take a clear configure-time error plus a commented baseline entry (BLD-CMPL, PLT-FAIL). Baseline entries duplicating `"supports"`, disagreement between ci.baseline.txt and ci.feature.baseline.txt, and narrowed `"supports"` without updated entries for dependents are also violations.
- **Check:** Baseline additions for platforms upstream doesn't support; long-standing `fail` entries upstream won't fix; `"supports"` exclusions justified only by a CI failure; other `static` terms in `"supports"` (BLD-VCL); CI "is marked as fail but not supported for <triplet>" or "is marked as fail but one dependency is not supported for <triplet>"; when `"supports"` changes, grep ci.baseline.txt and ci.feature.baseline.txt for the port and its dependents.
- **Severity:** medium · **Scope:** all
- **Sources:** [ci.baseline.txt](https://github.com/microsoft/vcpkg/blob/master/scripts/ci.baseline.txt); [vcpkg.json: supports](https://learn.microsoft.com/vcpkg/reference/vcpkg-json#supports); PRs: [#54264](https://github.com/microsoft/vcpkg/pull/54264#discussion_r4458796014), [#51067](https://github.com/microsoft/vcpkg/pull/51067#issuecomment-4228927340)

### CI-OBSL: Baseline entries the PR makes obsolete left in place

- **Rule:** The violation is a stale `fail`, `skip`, or `cascade` entry in scripts/ci.baseline.txt or ci.feature.baseline.txt for a port, feature, or test port that builds with the PR's changes. PR CI silently skips ports marked `fail` in ci.baseline.txt and never builds `skip` entries, so the PR doesn't reveal stale port entries; they hide future regressions, and the next scheduled run fails with "PASSING, REMOVE FROM FAIL LIST". Once an entry is removed, breaking that port counts as a regression.
- **Check:** Grep both baseline files for the ports, features, and test ports the PR fixes or updates, and find out why each entry existed so flaky ports aren't reintroduced; feature-test messages "<feature-spec> passed but was marked expected to fail" (or "... to be a cascaded failure"); "PASSING, REMOVE FROM FAIL LIST: <port>:<triplet>" in scheduled runs.
- **Severity:** medium · **Scope:** ci-baseline
- **Sources:** [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md); [ci.baseline.txt](https://github.com/microsoft/vcpkg/blob/master/scripts/ci.baseline.txt); PRs: [#45287](https://github.com/microsoft/vcpkg/pull/45287#issuecomment-2843111760), [#51727](https://github.com/microsoft/vcpkg/pull/51727#issuecomment-4449273951)

### CI-FBL: Avoidable or imprecise ci.feature.baseline.txt entries

- **Rule:** The violation is a scripts/ci.feature.baseline.txt entry for a failure not caused by a CI lab limitation or an unavoidable feature combination: a fixable failure, a feature that can't work anywhere (remove it, DEP-OBSL), or a platform limit (a feature `"supports"`, PLT-FEAT). Imprecise entries are also violations: a state other than the fitting one of `feature-fails`, `combination-fails`, `cascade` (dependency unsupported, with a comment), or `options` (only for legacy mutually exclusive or required features); no comment; or per-triplet lines where a supports-expression selector such as `port[feat](!windows)` fits. Each entry removes feature coverage and can hide regressions.
- **Check:** CI "ci.feature.baseline.txt: error: <port>[core,<feature>]:<triplet> ..." messages and the states they suggest; added entries without a comment or lab reason, `options` entries for new features, or triplets listed one by one; features failing on every triplet; entries disagreeing with ci.baseline.txt (CI-SUPP).
- **Severity:** medium · **Scope:** ci-baseline
- **Sources:** [vcpkg x-test-features: --ci-feature-baseline](https://learn.microsoft.com/vcpkg/commands/test-features#--ci-feature-baseline); [vcpkg format-feature-baseline](https://learn.microsoft.com/vcpkg/commands/format-feature-baseline); [ci.feature.baseline.txt](https://github.com/microsoft/vcpkg/blob/master/scripts/ci.feature.baseline.txt); PRs: [#48276](https://github.com/microsoft/vcpkg/pull/48276#issuecomment-3533960711), [#46147](https://github.com/microsoft/vcpkg/pull/46147#issuecomment-3083071317)

### CI-CNFL: Permitted conflicting ports not skipped on every affected triplet

- **Rule:** The violation is a pair of ports whose conflict LAY-OWN permits (official successors during a transition, grandfathered pairs such as libressl/openssl and kf5/kf6) without an `=skip` entry with a comment in scripts/ci.baseline.txt on every triplet where both would build, including triplets that a new port or a widened `"supports"` adds. PR CI doesn't notice a missing skip, but the full scheduled run then fails with file conflicts. Feature tests run isolated, so the skipped port's features are still tested.
- **Check:** When a port is added or its `"supports"` widens, check whether a permitted conflicting port installs the same files on those triplets and whether skip entries cover all of them; FILE_CONFLICTS in scheduled CI logs.
- **Severity:** medium · **Scope:** ci-baseline
- **Sources:** [Maintainer guide: Ports must install simultaneously](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-install-simultaneously); [ci.baseline.txt](https://github.com/microsoft/vcpkg/blob/master/scripts/ci.baseline.txt); PRs: [#36022](https://github.com/microsoft/vcpkg/pull/36022#issuecomment-1876468846), [#35201](https://github.com/microsoft/vcpkg/pull/35201#discussion_r1398659869)

### CI-STAT: Wrong or missing state in ci.baseline.txt

- **Rule:** The violation is a scripts/ci.baseline.txt entry with the wrong state: `=skip` for a port that is merely broken on a triplet, which needs `=fail` so scheduled runs still build it and notice fixes; `=skip` without a comment, or for anything but flaky or conflicting ports; or a vcpkg-ci test port not listed as `=pass` on every triplet where it should work, so a cascade isn't reported as a regression. Skipped ports are never built and hide both regressions and fixes.
- **Check:** New `=skip` lines without a flakiness or conflict reason; vcpkg-ci-* `=fail` lines without matching `=pass` lines for other triplets; CI "cascaded, but it is required to pass".
- **Severity:** medium · **Scope:** ci-baseline
- **Sources:** [ci.baseline.txt](https://github.com/microsoft/vcpkg/blob/master/scripts/ci.baseline.txt); PRs: [#40278](https://github.com/microsoft/vcpkg/pull/40278#discussion_r1847649246), [#51160](https://github.com/microsoft/vcpkg/pull/51160#discussion_r3089029617)

### CI-EVID: Packaging change to an existing port without consumer evidence

- **Rule:** The violation is a non-trivial packaging change to an existing port (build-system surgery, custom configs or wrappers, unusual consumption models, claimed target or usage fixes, changes to header-only or leaf ports) without evidence that consumers work: an added or extended minimal `scripts/test_ports/vcpkg-ci-<port>`, or a sample project, that links each claimed target through a real symbol via every advertised path (CMake, pkg-config, direct include and link) in Release and Debug. CI only installs ports and runs post-build checks, so broken consumption goes unnoticed. Heavy integration test ports are provisional; NEW-CONS covers new ports. A direct include or link failure is judged by LAY-DINC's policy.
- **Check:** Packaging or usage changes without a vcpkg-ci-* test or sample consumer; test ports that don't call a function from each target; vcpkg-ci-* logs in CI, or run them locally with `--overlay-ports=scripts/test_ports`. Compile direct consumers with only the include directories the package declares in its CMake or pkg-config metadata (only `<triplet>/include` when there is none) and no extra definitions.
- **Severity:** medium · **Scope:** port-update
- **Sources:** PRs: [#48264](https://github.com/microsoft/vcpkg/pull/48264#pullrequestreview-3467590773), [#43917](https://github.com/microsoft/vcpkg/pull/43917#discussion_r1969044776)

### CI-LOCL: Change to configurations CI doesn't build without reported local results

- **Rule:** The violation is a change affecting configurations no CI triplet builds (community triplets such as wasm32-emscripten or MinGW, cross builds CI doesn't run, autotools build-triplet detection) without a reported local build: triplet, command, and outcome. Code paths, features, overlay variants, or files that no CI triplet exercises are also violations unless clearly justified, because they silently rot.
- **Check:** PRs touching cross-compilation logic, or triplets outside the CI jobs in scripts/azure-pipelines/azure-pipelines.yml, without stated local results; features, overlay variants, or extra files that no CI triplet builds.
- **Severity:** medium · **Scope:** all
- **Sources:** [Maintainer guide: Ports must be tested in at least one official triplet](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#ports-must-be-tested-in-at-least-one-official-triplet); PRs: [#33780](https://github.com/microsoft/vcpkg/pull/33780#issuecomment-1720718944), [#44602](https://github.com/microsoft/vcpkg/pull/44602#issuecomment-2753053017)

### CI-IMG: CI image change instead of a port, or not in its own PR

- **Rule:** The violation is a change to the CI build images or provisioning files under scripts/azure-pipelines that adds system packages for a dependency vcpkg can provide as a port; an image change that isn't a separate, justified PR, for example one bundled with port changes; or an image change no longer needed that isn't reverted. Heavy system packages clash with vcpkg-provided libraries. Image changes take effect only after the monthly Patch Tuesday image rebuild, so port changes that rely on them can't be tested before then (the affected feature may be skipped temporarily).
- **Check:** Port PRs that also edit scripts/azure-pipelines Dockerfiles or provisioning scripts (e.g., linux/provision-image.sh, windows/deploy-*.ps1); `apt`, `brew`, `pip`, or `npm` installs added to provisioning; ports requiring -dev system packages absent from the CI image.
- **Severity:** medium · **Scope:** scripts
- **Sources:** PRs: [#48304](https://github.com/microsoft/vcpkg/pull/48304#discussion_r2532971288), [#49486](https://github.com/microsoft/vcpkg/pull/49486#issuecomment-3797807568)

### CI-DRV: Drive-by ci.baseline.txt edits

- **Rule:** The violation is an edit to scripts/ci.baseline.txt that the PR's change doesn't require, such as entries for ports the PR doesn't touch. Any ci.baseline.txt edit stops PR CI from using parent hashes, so it rebuilds every port missing from the binary cache and can surface unrelated or flaky failures. Otherwise PR CI rebuilds only ports affected by the change and feature-tests only modified ports, so its cascades and conflicts can differ from full scheduled CI.
- **Check:** ci.baseline.txt changes for ports the PR doesn't modify, including ones justified only by full scheduled CI results; "Tool or baseline modified, not using parent hashes" in CI logs followed by unrelated failures. When the "Check for common mistakes" workflow fails unexplainably on a branch more than about 50 commits behind master, update the branch before investigating.
- **Severity:** low · **Scope:** all
- **Sources:** PRs: [#29568](https://github.com/microsoft/vcpkg/pull/29568#issuecomment-1524882570), [#28467](https://github.com/microsoft/vcpkg/pull/28467#issuecomment-1364547889)

## SCR: Scripts, tooling, triplets, and helper ports

### SCR-TRIP: Triplet added without a distinct configuration or demonstrated users

- **Rule:** The violation is a new community triplet that is known to be broken or doesn't provide a genuinely different configuration (as uwp or Emscripten do) that real users need. Variants that merely "complete the set" (extra `-release` or `-static-md` flavors), pin a toolset, or serve one project don't qualify; they belong in overlay triplets. A new triplet outside `triplets/community`, including a community triplet promoted to the official CI-tested set, is also a violation, because official triplets depend on CI budget a contributor PR can't provide. Every registry triplet is a configuration that users expect to work and maintainers must keep working.
- **Check:** New or moved files under `triplets/` (a move out of `triplets/community` is a promotion): does the PR name actual users, show that the triplet works (e.g., relocatable outputs), and configure something beyond recombining existing settings?
- **Severity:** medium · **Scope:** scripts
- **Sources:** [Maintainer guide: Triplets](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#triplets); PRs: [#37116](https://github.com/microsoft/vcpkg/pull/37116#issuecomment-1984892359), [#36181](https://github.com/microsoft/vcpkg/pull/36181#issuecomment-3422275672)

### SCR-RBLD: Cache-invalidating or world-rebuilding change without a demonstrated need

- **Rule:** The violation is a change that invalidates many binary caches or forces world rebuilds without a functional need shown, as for vcpkg tool changes, by a detailed rationale with clear customer benefit, an issue, a reproduction, and a look at how upstream and other distributions handle it. Affected are `scripts/cmake`, `scripts/ports.cmake`, vcpkg-* helper ports (vcpkg-cmake, vcpkg-make), widely depended-on ports (curl, libiconv, qtbase), and very expensive ports (qtwebengine). Cosmetic or incidental changes never qualify, nor do single-port needs that existing per-call options (e.g., `ADDITIONAL_MSYS_PACKAGES`) cover. Designs that rebuild more than needed (a new mode instead of a new function), script changes mixed into port updates, and expensive ports updated together with other changes are also violations. Every user and CI pays for the rebuild, and shared changes reach triplets CI doesn't test.
- **Check:** Diffs under `scripts/cmake`, `scripts/ports.cmake`, `scripts/buildsystems`, `ports/vcpkg-*`, or high-fan-in or long-build ports: is the change separate from port updates, justified in the description with an issue and a reproduction, and assessed for triplets CI doesn't test (e.g., dynamic Linux)? Flag comment, whitespace, or unexplained port-version changes in such ports, and justifications citing only one downstream application's build.
- **Severity:** medium · **Scope:** all
- **Sources:** [PR review guide](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); [Maintainer guide: Avoid unrelated cosmetic changes](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#avoid-trivial-changes-in-untouched-files); PRs: [#54450](https://github.com/microsoft/vcpkg/pull/54450#issuecomment-6408275467), [#48003](https://github.com/microsoft/vcpkg/pull/48003#discussion_r2479560761), [#52260](https://github.com/microsoft/vcpkg/pull/52260#discussion_r3477919840)

### SCR-FRZN: Frozen scripts/cmake build helper changed instead of a versioned helper port

- **Rule:** The violation is a behavior change, even a bug fix, to an unversioned `scripts/cmake` build helper (`vcpkg_configure_make`, `vcpkg_build_make`, `vcpkg_configure_meson`, ...) instead of an implementation in the versioned helper port that ports adopt as a host dependency (vcpkg-make, vcpkg-tool-meson, vcpkg-cmake, ...). Editing a frozen helper that has a vcpkg-* replacement, instead of moving the affected ports to that replacement, is also a violation. Users can't pin `scripts/cmake` helpers, so such edits silently change how older port versions build.
- **Check:** Diffs changing the semantics of `scripts/cmake/vcpkg_configure_*.cmake`, `vcpkg_build_*.cmake`, or other helpers that have a vcpkg-* replacement; make or autotools work outside `ports/vcpkg-make`.
- **Severity:** medium · **Scope:** scripts
- **Sources:** [Maintainer guide: Avoid deprecated helper functions](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide#avoid-deprecated-helper-functions); [PR review guide](https://github.com/microsoft/vcpkg/blob/master/.github/skills/shared/review-vcpkg-pr-guide.md); PRs: [#47024](https://github.com/microsoft/vcpkg/pull/47024#issuecomment-3372400865), [#31228](https://github.com/microsoft/vcpkg/pull/31228#issuecomment-1692369384)

### SCR-CALL: Helper or script change that breaks existing callers

- **Rule:** The violation is a change to a `scripts/cmake` function or a helper port that breaks existing callers, including older port versions, older baselines, and overlay ports: removed or repurposed arguments, new mandatory arguments, changed defaults that callers rely on, emitted options that older tool versions reject, or failed builds turned into successes. Newly detected misuse, including calls to deprecated functions, that stops with `FATAL_ERROR` instead of being reported at `"${Z_VCPKG_BACKCOMPAT_MESSAGE_LEVEL}"` (fatal in CI, a warning for users) is also a violation. Users build older and overlay ports with the current scripts, so such changes break their builds or hide failures.
- **Check:** Compare changed signatures, defaults, and emitted options in `scripts/cmake/*.cmake` and `ports/vcpkg-*` with existing callers (grep `ports/`); flag new `message(FATAL_ERROR ...)` for previously accepted input or for calls to deprecated functions.
- **Severity:** high · **Scope:** scripts
- **Sources:** [CMake guidelines: Changing existing functions](https://learn.microsoft.com/vcpkg/contributing/cmake-guidelines#changing-existing-functions); PRs: [#34546](https://github.com/microsoft/vcpkg/pull/34546#issuecomment-2045645999), [#33198](https://github.com/microsoft/vcpkg/pull/33198#discussion_r1623278505)

### SCR-GEN: Generated port edited by hand instead of at its generator or upstream

- **Rule:** The violation is a hand edit to a generated port without the matching change at its source: for boost-* ports, `scripts/boost/generate-ports.ps1`, edited and rerun (patch files go in the port directory; the port's `$portVersions` entry is bumped); for vulkan-sdk-components data, its `get-vulkan-sdk-components-info.ps1`; for azure-*-cpp ports, the Azure SDK release process, so fixes go to Azure/azure-sdk-for-cpp. The next regeneration or release overwrites hand edits and silently drops the fix.
- **Check:** Diffs to `ports/boost-*/`, `ports/azure-*-cpp/`, or other generated manifests and portfiles without a matching generator or upstream change; rerun the generator and compare its output with the committed files.
- **Severity:** medium · **Scope:** port-update
- **Sources:** PRs: [#40823](https://github.com/microsoft/vcpkg/pull/40823#issuecomment-2379826975), [#34393](https://github.com/microsoft/vcpkg/pull/34393#issuecomment-1757983039)

### SCR-INTG: Buildsystem integration change that breaks existing user setups

- **Rule:** The violation is a change to user-facing integration (`scripts/buildsystems` such as `vcpkg.cmake` and the MSBuild props/targets, toolchains and their defaults, installed CMake wrappers, or bootstrap scripts) that ignores user overrides (e.g., `VcpkgConfiguration`), breaks per-manifest or per-triplet installed trees, stops working with the oldest supported CMake or MSBuild version, or regresses concurrency or performance. A bootstrap that deletes a working vcpkg before its replacement succeeds, and support dropped without specific rationale, are also violations. Customers keep older tools and setups, so such changes break builds that worked.
- **Check:** Diffs to `scripts/buildsystems/**`, `scripts/toolchains/*.cmake`, `vcpkg-cmake-wrapper.cmake` files, or bootstrap scripts: unguarded newer CMake commands or policies, changed defaults, removed variables, files deleted before downloads succeed; run the cmake-user test port.
- **Severity:** high · **Scope:** scripts
- **Sources:** [CMake guidelines: CMake versions to require](https://learn.microsoft.com/vcpkg/contributing/cmake-guidelines#cmake-versions-to-require); PRs: [#22086](https://github.com/microsoft/vcpkg/pull/22086#issuecomment-1205745012), [#24493](https://github.com/microsoft/vcpkg/pull/24493#issuecomment-1414442114)

### SCR-HLPR: Helper port not structured per the script-port guidelines

- **Rule:** The violation is a helper (script) port that doesn't set `VCPKG_POLICY_CMAKE_HELPER_PORT`, doesn't install `vcpkg-port-config.cmake` into `share/${PORT}`, leaves included files without `include_guard(GLOBAL)`, relies on helpers it doesn't include explicitly, or installs headers. A catch-all utility collection, or helpers bundled into the tool port they drive, instead of a focused port with `vcpkg_<tool>_<verb>` functions, is also a violation. Helper ports load into every dependent portfile, and unfocused ones grow without bound.
- **Check:** New or changed `ports/vcpkg-*`: helper-port policy, `vcpkg-port-config.cmake` location, include guards, version scheme (`"version-date"` is preferred), installed headers, and whether unrelated helpers are bundled together.
- **Severity:** medium · **Scope:** helper-port
- **Sources:** [Authoring script ports](https://learn.microsoft.com/vcpkg/maintainers/authoring-script-ports); PRs: [#33198](https://github.com/microsoft/vcpkg/pull/33198#discussion_r1408245226), [#28084](https://github.com/microsoft/vcpkg/pull/28084#discussion_r1139499408)

### SCR-ABI: Build-affecting input missing from the ABI hash

- **Rule:** The violation is a new script, triplet, or CI input that changes build outputs (files listed in `VCPKG_POST_PORTFILE_INCLUDES`, chainloaded toolchains, SDK or JDK files, CUDA versions on CI images) without feeding the package ABI hash, e.g., via `VCPKG_HASH_ADDITIONAL_FILES`. Machine-specific paths passed through `VCPKG_ENV_PASSTHROUGH` instead of `VCPKG_ENV_PASSTHROUGH_UNTRACKED`, and diagnostic-only data in the hash, are also violations. Missing inputs make binary caches serve stale artifacts, and machine-specific or diagnostic data causes needless cache misses.
- **Check:** Changes to `scripts/ports.cmake`, toolchains, triplet variables, or CI images: does the ABI hash change whenever outputs can (compare the installed `share/<port>/vcpkg_abi_info.txt` before and after)? Flag `VCPKG_ENV_PASSTHROUGH` used for install paths.
- **Severity:** high · **Scope:** scripts
- **Sources:** [Triplets: VCPKG_HASH_ADDITIONAL_FILES](https://learn.microsoft.com/vcpkg/users/triplets#vcpkg_hash_additional_files); PRs: [#25847](https://github.com/microsoft/vcpkg/pull/25847#pullrequestreview-2104003043), [#55118](https://github.com/microsoft/vcpkg/pull/55118#issuecomment-6996898146)

### SCR-ACQ: Acquired tool version changed without a needed fix or feature

- **Rule:** The violation is a version change of a tool vcpkg acquires or requires (`scripts/vcpkg-tools.json`, acquire scripts, minimum-version checks) that no needed fix or feature requires; a CMake or PowerShell bump that doesn't match the versions in the CI build lab; or an update that requires port changes or stops working on a supported host. A CMake change is a world rebuild, and raised minimums force users to replace working copies. Breakage only on hosts outside the supported-hosts policy (distributions over five years old) is not a violation.
- **Check:** Version changes in `scripts/vcpkg-tools.json`, `vcpkg_find_acquire_program` scripts, or minimum-version checks: is a required fix cited, do the CI images match, and which supported distributions would lose support?
- **Severity:** medium · **Scope:** scripts
- **Sources:** [Supported hosts: Full support expected](https://learn.microsoft.com/vcpkg/concepts/supported-hosts#full-support-expected); PRs: [#52533](https://github.com/microsoft/vcpkg/pull/52533#pullrequestreview-4549461348), [#34433](https://github.com/microsoft/vcpkg/pull/34433#issuecomment-1760713130)

### SCR-HOST: New host-tool requirement without a public use case

- **Rule:** The violation is a script or helper port that introduces a new host-tool requirement (e.g., git-lfs, dumpbin) without a public use case; binary inspection implemented in scripts instead of vcpkg-tool; a port that needs a new host tool such as node for a step CMake can do or for an artifact upstream can ship; or a new port packaging autoconf, automake, or libtool, which are expected from the host system (ports needing them follow DEP-SYS). Ports start depending on new host tools by accident, and builds then fail on hosts that lack them.
- **Check:** New `find_program` or executable calls in `scripts/cmake` or `ports/vcpkg-*`; portfiles requiring node, npm, or similar just for generation steps; new ports packaging autoconf, automake, or libtool.
- **Severity:** high · **Scope:** all
- **Sources:** PRs: [#22158](https://github.com/microsoft/vcpkg/pull/22158#issuecomment-1007076125), [#29743](https://github.com/microsoft/vcpkg/pull/29743#discussion_r1124986843)

### SCR-CAN: Non-canonical VCPKG_TARGET_IS_* variables or architecture names

- **Rule:** The violation is a new `VCPKG_TARGET_IS_<X>` variable that doesn't mirror an official CMake platform name (`APPLE` yes, `APPLE_MOBILE` no); a triplet or toolchain that sets `VCPKG_TARGET_IS_*` or exports other vcpkg-internal variables to projects; a platform-derived value made triplet-overridable although it isn't an "unknown platform" default such as a file suffix; or an alternate spelling of an existing `VCPKG_TARGET_ARCHITECTURE` value (`aarch64` for `arm64`). Portfile logic must agree with platform-expression evaluation, and scripts and portfiles keyed on the canonical names take the wrong branch for other spellings.
- **Check:** Script diffs defining new `VCPKG_TARGET_IS_*` names; triplets or toolchains assigning `VCPKG_TARGET_IS_*` or exporting vcpkg-internal variables to projects; new architecture values or aliases.
- **Severity:** high · **Scope:** scripts
- **Sources:** PRs: [#47816](https://github.com/microsoft/vcpkg/pull/47816#pullrequestreview-3346337052), [#55057](https://github.com/microsoft/vcpkg/pull/55057#issuecomment-6930123832)

### SCR-TIDY: Helpers renamed for tidiness or deprecated before callers are migrated

- **Rule:** The violation is a rename, merge, or reshuffle of existing helper functions or helper ports for tidiness without meaningful customer benefit, or a deprecation that leaves in-tree callers unmigrated or doesn't document the mechanical replacement. Old names must keep working anyway (SCR-CALL), so cosmetic renames add only churn, and unmigrated callers keep the tree on the deprecated path.
- **Check:** PRs renaming `scripts/cmake` functions or `ports/vcpkg-*` without functional need; deprecations that leave callers in `ports/` or lack a migration recipe.
- **Severity:** medium · **Scope:** scripts
- **Sources:** [CMake guidelines: Changing existing functions](https://learn.microsoft.com/vcpkg/contributing/cmake-guidelines#changing-existing-functions); PRs: [#37280](https://github.com/microsoft/vcpkg/pull/37280#issuecomment-1998536946), [#22523](https://github.com/microsoft/vcpkg/pull/22523#issuecomment-1092084628)

### SCR-VCMK: CMake command override, per-project environment switch, or triplet read in vcpkg.cmake

- **Rule:** The violation is a new or extended override of a CMake built-in command (`find_package`, `try_compile`, ...) in `scripts/buildsystems/vcpkg.cmake` instead of using existing opt-in variables such as `VCPKG_OVERRIDE_FIND_PACKAGE_NAME` or waiting for a CMake fix; a new per-project toolchain knob exposed as an environment variable instead of a CMake variable (environment variables are for machine-wide resources); or toolchain code that expects triplet variables, although the toolchain never reads the triplet file. Upstream CMake treats overriding built-in commands as undefined behavior, and environment switches affect every project built in that environment.
- **Check:** New `function()` or `macro()` definitions in `vcpkg.cmake` that shadow CMake commands; new `ENV{...}` switches for per-project behavior; code expecting triplet variables inside `vcpkg.cmake`.
- **Severity:** medium · **Scope:** scripts
- **Sources:** PRs: [#24493](https://github.com/microsoft/vcpkg/pull/24493#issuecomment-1198489610), [#23195](https://github.com/microsoft/vcpkg/pull/23195#pullrequestreview-963795631)

### SCR-NEED: Helper interface or triplet variable added without a concrete need

- **Rule:** The violation is a new helper port, helper function, public option, or triplet variable without a concrete, specified use case that existing mechanisms can't cover (`vcpkg_add_to_path`, per-call options, `VCPKG_<LANG>_FLAGS`, per-PORT triplet customization, `VCPKG_CHAINLOAD_TOOLCHAIN_FILE`), or one not added in a dedicated PR. Interfaces larger than needed, heavy optional dependencies that aren't opt-in, new parameters not documented in MicrosoftDocs/vcpkg-docs, and triplet lines that restate defaults are also violations. Each option is permanent API that enlarges the configuration matrix.
- **Check:** New `cmake_parse_arguments` keywords, functions, or dependencies in `scripts/cmake` or `ports/vcpkg-*`, and new `VCPKG_*` triplet variables: is there a real caller, a rationale, and a docs update? Flag triplet lines restating defaults.
- **Severity:** medium · **Scope:** scripts
- **Sources:** [Triplets: Per-port customization](https://learn.microsoft.com/vcpkg/users/triplets#per-port-customization); PRs: [#44602](https://github.com/microsoft/vcpkg/pull/44602#issuecomment-3530349349), [#25361](https://github.com/microsoft/vcpkg/pull/25361#issuecomment-1164739626)

### SCR-STYL: Script code that departs from the vcpkg CMake guidelines

- **Rule:** The violation is code in `scripts/` or a vcpkg-* helper port that departs from the CMake guidelines: macros instead of functions, arguments not parsed with `cmake_parse_arguments(PARSE_ARGV ... arg ...)`, unparsed arguments not rejected, unquoted expansions, loops without `IN LISTS` or `IN ITEMS`, needless `CACHE` variables, or internals without the `z_vcpkg_`/`Z_VCPKG_` prefix. Switches that aren't zero-argument keywords (like `DISABLE_MSVC_TRANSFORMATIONS`) or are compared to literals such as `"ON"`, and names that describe the caller instead of the behavior (`NO_CONFIGURE` on a configure function) or resemble global variables, are also violations. Such code mishandles arguments, leaks state, and invites using the wrong identifier.
- **Check:** Changed functions in `scripts/` or `ports/vcpkg-*`: macros, positional or boolean-valued parameters, missing `arg_UNPARSED_ARGUMENTS` checks, `CACHE` use, unprefixed globals, misleading names, or names resembling `VCPKG_TARGET_IS_*`.
- **Severity:** medium · **Scope:** scripts
- **Sources:** [CMake guidelines](https://learn.microsoft.com/vcpkg/contributing/cmake-guidelines); [CMake guidelines: Naming variables](https://learn.microsoft.com/vcpkg/contributing/cmake-guidelines#naming-variables); PRs: [#23846](https://github.com/microsoft/vcpkg/pull/23846#discussion_r841944701), [#39050](https://github.com/microsoft/vcpkg/pull/39050#discussion_r1806026786)

### SCR-TEST: Script or helper change not covered by a test port

- **Rule:** The violation is a change to scripts, toolchains, or helper ports without a same-PR update of the `scripts/test_ports` port that exercises it (unit-test-cmake, cmake-user, vcpkg-find-acquire-program, rpath-test, ...) and of that test's CI trigger. A test that CI can't run yet may be checked in disabled with a comment. Many script bugs only surface in use, so untested changes reach every port that uses the script.
- **Check:** Diffs to `scripts/cmake`, `scripts/buildsystems`, `scripts/toolchains`, or `ports/vcpkg-*` without matching `scripts/test_ports` changes; CI regressions in cmake-user or unit-test-cmake.
- **Severity:** medium · **Scope:** scripts
- **Sources:** PRs: [#45417](https://github.com/microsoft/vcpkg/pull/45417#issuecomment-2862047797), [#28693](https://github.com/microsoft/vcpkg/pull/28693#issuecomment-1381010981)

### SCR-FAP: New build tool added to vcpkg_find_acquire_program or vcpkg-tools.json instead of a vcpkg-tool-* port

- **Rule:** The violation is a new build tool provided by extending `vcpkg_find_acquire_program` or `scripts/vcpkg-tools.json` instead of as a vcpkg-tool-<name> port, consumed as a host dependency, that exposes a function through `vcpkg-port-config.cmake`; `vcpkg-tools.json` is reserved for tools needed before CMake runs, compressors, and binary-caching providers. Because `vcpkg_find_acquire_program` is being retired, per-program scripts that hold more than program-specific details, ignore user overrides, share a `tool_subdirectory` between versions, or are bumped for tools that have tool ports are also violations. Tool ports are versioned like other ports; the acquisition scripts aren't.
- **Check:** New `vcpkg_find_acquire_program(<TOOL>).cmake` files or `vcpkg-tools.json` entries; version, caching, or string logic added to acquire scripts; acquire-script version bumps for tools with a vcpkg-tool-* port.
- **Severity:** medium · **Scope:** scripts
- **Sources:** [Authoring script ports](https://learn.microsoft.com/vcpkg/maintainers/authoring-script-ports); PRs: [#30483](https://github.com/microsoft/vcpkg/pull/30483#issuecomment-1504673507), [#43309](https://github.com/microsoft/vcpkg/pull/43309#discussion_r1919431354)

### SCR-PLMB: Per-port workaround for shared build plumbing, or flags mishandled in shared scripts

- **Rule:** The violation is a per-port workaround for a problem caused by `vcpkg.cmake`, toolchains, or shared flag handling instead of a generic fix in those scripts for all build-system helpers (flags from `vcpkg_cmake_get_vars`/`VCPKG_DETECTED_*`); per-port RPATH or install-name relocation instead of the generic post-build fixup (`VCPKG_FIXUP_ELF_RPATH`, `VCPKG_FIXUP_MACHO_RPATH`); or a shared-script change that mixes C and C++ flags (C++ flags pushed into `_CL_`), splits flag strings on spaces, adds build-system-specific fixups inside `vcpkg_cmake_get_vars`, or reverts deliberately chosen past behavior. Frozen helpers with versioned replacements are excluded; their problems are fixed in the helper port (SCR-FRZN). Per-port workarounds accumulate debt, and mishandled flags silently change how ports compile.
- **Check:** Port patches or portfile code working around generic toolchain behavior; build-system-specific fixups inside `vcpkg_cmake_get_vars`; helpers mixing C and C++ flags or splitting them on spaces; reverts of deliberate script lines (check git history).
- **Severity:** medium · **Scope:** scripts
- **Sources:** PRs: [#48512](https://github.com/microsoft/vcpkg/pull/48512#issuecomment-3588409633), [#31720](https://github.com/microsoft/vcpkg/pull/31720#issuecomment-1583292827)

### SCR-XCMP: Cross-compilation decided from triplet names or the system name alone

- **Rule:** The violation is a cross-compilation decision in scripts or toolchains (passing `--host` to configure, setting `CMAKE_SYSTEM_NAME` or `CMAKE_CROSSCOMPILING`) based on triplet-name prefixes, extra cache variables, or the system name alone, instead of `VCPKG_CROSSCOMPILING` or an explicit host-versus-target comparison of system name and processor. Another architecture on the same OS (arm64 Linux on x64 Linux) is cross-compiling, so leaving `CMAKE_SYSTEM_NAME` unset when the system or processor differs from the host is also a violation. Misclassified builds configure for the wrong target or try to run target binaries on the host.
- **Check:** Diffs to `scripts/toolchains/*.cmake`, make/configure helpers, or `vcpkg_cmake_configure` logic keyed on triplet-name prefixes, comparing only `CMAKE_SYSTEM_NAME` with `CMAKE_HOST_SYSTEM_NAME`, or forcing `CMAKE_CROSSCOMPILING`.
- **Severity:** high · **Scope:** scripts
- **Sources:** PRs: [#22331](https://github.com/microsoft/vcpkg/pull/22331#issuecomment-1030758825), [#37734](https://github.com/microsoft/vcpkg/pull/37734#issuecomment-2040995861)

### SCR-TCHN: Built-in toolchain or triplet with risky defaults or hard-coded tools

- **Rule:** The violation is a built-in toolchain or triplet that sets a risky default such as `/fp:fast` instead of a safe general-purpose one; hard-codes compiler or tool names or paths instead of using `find_program` honoring user input (fixed values belong in custom toolchains); hard-codes a platform default such as the Android API level in the toolchain where the triplet file could set it; or sets toolchain values with `CACHE ... FORCE` instead of as regular variables (`INTERNAL` if caching is unavoidable). Built-in toolchains serve every user of a triplet, so such values silently change results or break setups that differ from the author's.
- **Check:** Diffs to `scripts/toolchains/*.cmake` or `triplets/*.cmake` adding aggressive optimization flags, fixed tool names or paths, hard-coded platform values, or `CACHE STRING "" FORCE` entries.
- **Severity:** high · **Scope:** scripts
- **Sources:** PRs: [#29210](https://github.com/microsoft/vcpkg/pull/29210#discussion_r1088690294), [#35084](https://github.com/microsoft/vcpkg/pull/35084#discussion_r1401511455)

### SCR-DIAG: Helper script diagnostics that are inaccurate or not actionable

- **Rule:** The violation is a helper script error that doesn't tell users how to fix the problem or doesn't print the inputs behind the decision (e.g., `VCPKG_TARGET_ARCHITECTURE`, `ENV{VisualStudioVersion}`), or a friendly hint such as "install the Windows SDK" that fires on output that doesn't unambiguously identify that cause. Misleading advice is worse than none, and errors without inputs or remediation can't be acted on. Unchecked command results are PF-EXEC's.
- **Check:** New `FATAL_ERROR` text lacking values or remediation; `MATCHES` branches mapping generic errors ("The system cannot find the file specified") to installation advice.
- **Severity:** medium · **Scope:** scripts
- **Sources:** PRs: [#39889](https://github.com/microsoft/vcpkg/pull/39889#discussion_r1861245028), [#26339](https://github.com/microsoft/vcpkg/pull/26339#discussion_r955268159)

### SCR-TLOG: Tool logic implemented in scripts, or newer vcpkg behavior used without a minimum-version bump

- **Rule:** The violation is CI or tool behavior that belongs in microsoft/vcpkg-tool (test-result publishing, version handling, binary inspection) implemented as growing PowerShell or CMake scripts here; ports or scripts that rely on newer vcpkg behavior without raising `vcpkg_minimum_required` in `scripts/ports.cmake`; or documentation of, or external workflows built on, vcpkg `z-*` commands, which are internal interfaces. Such scripts become impenetrable, and without the minimum-version bump outdated executables fail unclearly.
- **Check:** Substantial new logic under `scripts/` or pipeline YAML that the vcpkg executable owns; script changes needing new tool features without a `vcpkg_minimum_required` bump; docs describing `z-*` commands.
- **Severity:** medium · **Scope:** scripts
- **Sources:** [vcpkg_minimum_required](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_minimum_required); PRs: [#23477](https://github.com/microsoft/vcpkg/pull/23477#issuecomment-1089178145), [#27692](https://github.com/microsoft/vcpkg/pull/27692#issuecomment-1414418816)

### SCR-DOCS: Documentation edited in microsoft/vcpkg instead of MicrosoftDocs/vcpkg-docs

- **Rule:** The violation is documentation added or edited under `docs/` in microsoft/vcpkg, or a new link to a `docs/` path in this repository instead of learn.microsoft.com. vcpkg documentation lives in MicrosoftDocs/vcpkg-docs and is published at learn.microsoft.com/vcpkg; the `docs/` files here only point there, so edits to them never reach users.
- **Check:** Diffs adding or editing Markdown under `docs/`; new links to `github.com/microsoft/vcpkg/blob/master/docs/...`.
- **Severity:** medium · **Scope:** scripts
- **Sources:** PRs: [#29121](https://github.com/microsoft/vcpkg/pull/29121#issuecomment-1425723436), [#19692](https://github.com/microsoft/vcpkg/pull/19692#issuecomment-1426534451)

## Sources and method

These rules were compiled on 2026-11-24 from two kinds of sources:

- **Documentation:**
  - The [maintainer guide](https://learn.microsoft.com/vcpkg/contributing/maintainer-guide).
  - The [PR review checklist](https://learn.microsoft.com/vcpkg/contributing/pr-review-checklist).
  - The [CMake style guide](https://learn.microsoft.com/vcpkg/contributing/cmake-guidelines).
  - The [port policies](https://learn.microsoft.com/vcpkg/reference/policies).
  - The [installation tree layout](https://learn.microsoft.com/vcpkg/reference/installation-tree-layout).
  - The [vcpkg.json reference](https://learn.microsoft.com/vcpkg/reference/vcpkg-json).
  - The [versioning reference](https://learn.microsoft.com/vcpkg/users/versioning).
  - The [usage documentation](https://learn.microsoft.com/vcpkg/maintainers/handling-usage-files).
  - The [script ports](https://learn.microsoft.com/vcpkg/maintainers/authoring-script-ports) and [host dependencies](https://learn.microsoft.com/vcpkg/users/host-dependencies) guides.
  - The [helper function reference](https://learn.microsoft.com/vcpkg/maintainers/functions/vcpkg_cmake_configure).
  - Repository files: the [PR template](https://github.com/microsoft/vcpkg/blob/master/.github/pull_request_template.md), the [common mistakes workflow](https://github.com/microsoft/vcpkg/blob/master/.github/workflows/untrustedPR.yml), the [CI baseline](https://github.com/microsoft/vcpkg/blob/master/scripts/ci.baseline.txt), [CONTRIBUTING.md](https://github.com/microsoft/vcpkg/blob/master/CONTRIBUTING.md), and [review-vcpkg-pr-guide.md](review-vcpkg-pr-guide.md).
- **Review history:** Every closed pull request in microsoft/vcpkg, from 2016-09 to 2026-11:
  - 30,759 closed PRs: 25,376 merged and 5,383 closed without merging.
  - 51,358 inline review comments.
  - 86,546 conversation comments.
  - 17,069 reviews.

The review history was distilled in several steps:

1. Comments by PR authors, bots, and trivial comments such as thanks or pings were removed. 73,291 substantive reviewer comments remained.
2. The remaining comments were bucketed by topic. 4,350 representative comments were then sampled, favoring:
   - Text that maintainers repeat as canned feedback.
   - The 45 most active reviewers.
   - Recent years.
   - The last reviewer comments on rejected PRs.
3. Candidate rules were extracted from the sample and merged with the documented policy. Duplicates were consolidated, and practices that current tooling has made obsolete were dropped.

The rules were revised on 2026-12-08:

1. All human comments, reviews, and inline review comments on the 31,268 microsoft/vcpkg pull requests opened from 2016-09 to 2026-12 were grouped into 80,932 review threads. Each of the 61,556 non-trivial threads was classified against the rules, giving the frequency of every rule.
2. Rules that only restated GitHub, CI, or post-build gates, or that described pull request process rather than a problem in the change, were removed. Duplicate and contradicting rules were merged or reconciled.
3. Every rule was rewritten to describe a violation, and severity was reassessed as impact.

Evidence links point to individual review comments. Practice can change over time, so prefer the most recent documentation when it conflicts with an older comment.
