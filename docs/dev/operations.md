<!--
SPDX-FileCopyrightText: 2026 The freelance-persona_theme Project Contributors

SPDX-License-Identifier: MIT
-->

# Development operations

This is the developer/agent runbook for validation, local serving, tests, snapshots, and releases. Run every command below from the repository root unless a command explicitly says otherwise.

Start with [AGENTS.md](../../AGENTS.md) and [CONTEXT.md](../../CONTEXT.md). The [theme contract](../../theme/CONTEXT.md) and [starter contract](../../theme/starter/CONTEXT.md) own their respective source areas; this document owns procedures, not feature behavior or design decisions. Recurring implementation traps belong in [theme gotchas](theme-gotchas.md).

## Operating boundaries

- `theme/` is the canonical publishable package. `theme/starter/` is the canonical demo, template, and test source.
- `playground/` is a generated, gitignored copy of the starter with the local theme linked. It is disposable execution space, not a second source of truth.
- Root scripts delegate to `playground/`. Normal workflows do not require changing directories.
- Never install, build, serve, or test directly inside `theme/` or `theme/starter/`. Do not use their package-local scripts as the repository workflow.
- Treat unfamiliar or uncommitted edits as user work. Diff and preserve them before any reset or copy operation; never use a reset, clean, or bulk overwrite to discard them.
- Copy intentional durable changes from `playground/` back to their canonical paths under `theme/` or `theme/starter/`. Do not promote downstream-site customizations unless they are intentional starter changes.

The playground is a copy, not a live mirror: theme changes are linked, but starter pages, content, tests, and configs must be copied into a refreshed playground before root commands can validate them.

## Prerequisites and initial setup

The authoritative minimums in [root `package.json`](../../package.json) are:

- Node.js `>=22.14.0`
- Bun `>=1.1.0`

The older Node/Bun versions in the README are stale. Use the manifest minimums above.

From a fresh checkout:

```sh
bun install
bun run playground:setup
```

`bun install` is root-only and installs the Bun workspaces (`theme` and `theme/starter`). CI uses the lockfile-exact, lifecycle-script-free form:

```sh
bun install --frozen-lockfile --ignore-scripts
```

The repository's `bunfig.toml` files enforce a five-day minimum package release age, except for `astro-freelance-persona_theme`. If a newly published dependency is unexpectedly unavailable during resolution, check [root `bunfig.toml`](../../bunfig.toml) before changing dependency policy.

For contribution privacy and licensing rules, see [CONTRIBUTING.md](../../CONTRIBUTING.md). The README's **Local Development Setup (For Contributors)** section in [README.md](../../README.md) is background orientation; current manifests and this runbook take precedence where they differ.

## Playground lifecycle

`bun run playground:setup` performs all of the following:

1. Kills processes listening on TCP ports `4321` and `4322`.
2. Links the canonical `theme/` package with Bun.
3. Deletes and recreates `playground/`.
4. Copies `theme/starter/.` into it, including local ignored files that happen to be present.
5. Links `astro-freelance-persona_theme` into the playground.

> **Destructive:** rerunning setup erases playground edits, `dist/`, `.astro/`, reports, test results, and any baselines that have not been copied back to the starter. It also stops default-port servers. Get explicit approval before rerunning it against an existing playground, and never use it while a manually managed server must remain available.

Use setup for initial creation or an approved refresh/reset. Before a reset:

- Preserve intentional playground edits in canonical source.
- Preserve required visual baselines using the snapshot procedure below.
- Record any diagnostic reports or results you still need.
- Stop or relocate manual servers as described in [Server safety](#server-safety).

An existing playground can also be stale. `bun run check` only verifies that `playground/package.json` exists; it does not prove the copy matches current starter source.

### Browser installation

The canonical root entry point is:

```sh
bun run playwright:install
```

This resolves Playwright through the generated playground and safely provisions the matching browser revisions into the shared user-wide Playwright cache. That cache is intentional and preferred: reuse it across theme and downstream-site work rather than vendoring browsers into the repository or adding browser dependencies to each site.

Do not replace the root script with bare `bunx playwright install` from the repository root: it can resolve a different Playwright version and disturb shared browser revisions. The README and Playwright preflight messages currently print bare-`bunx` advice; for repository work, the root script above is the canonical policy.

Provisioning differs by tier:

- `bun run test` and `bun run test:full` delegate to starter scripts that run `playwright install && playwright test`; they self-provision the project-matched browsers in that shared cache.
- `bun run test:matrix` does not install browsers. Run `bun run playwright:install` after initial setup and whenever the resolved Playwright version changes, before the first matrix run in that environment.
- A populated shared cache may still lack the revision required by the current lockfile; use the project-version-matched root script to add it.

The current `bun.lock` resolves `@playwright/test`/`playwright` to `1.64.1` and `astro-icon` to `1.2.0`. Re-check the lockfile after dependency changes rather than assuming these versions remain current.

## Root command map

| Need | Root command | Effect |
|---|---|---|
| Create/reset execution workspace | `bun run playground:setup` | Destructive reset; approval required for an existing playground. |
| Install project-resolved Playwright browsers | `bun run playwright:install` | Runs Playwright install from the generated playground. |
| Static analysis | `bun run check` | Runs `astro check` in the playground; fails with a setup hint if the playground is absent. |
| Production build | `bun run build` | Builds the playground; output is `playground/dist/`. |
| Development server | `bun run dev` | Serves the playground in development mode, normally at `http://localhost:4321`. |
| Built-site preview | `bun run preview` | Previews existing `playground/dist/`; build first. |
| Quick visual tests | `bun run test` | Two projects: `firefox-light` and `chrome-mobile-dark`. |
| Full visual tests | `bun run test:full` | All six configured projects. |
| Config matrix | `bun run test:matrix` | Five current config variants, each built and tested separately. |
| Release validation | `bun run test:release` | Full tier, then matrix; stops if the full tier fails. |
| Create release metadata | `bunx changeset` | Interactively creates a changeset under `.changeset/`. |

`check` and `build` are separate gates. A production build can catch issues that development mode does not. Tests build automatically, so a separate `bun run build` is not required before a test tier.

## Server safety

### Manual verification

For rapid iteration:

```sh
bun run dev
```

For verification against production output, prefer:

```sh
bun run build
bun run preview
```

Do not insert a blanket port kill between build and preview. If an earlier preview is still registered, stop it cleanly first. Development mode can differ from the built site; use preview for production-oriented manual checks.

Astro 7 preview can run as a persistent daemon, especially in agent environments. Root preview arguments are forwarded to the playground, so inspect and stop it from the root with:

```sh
bun run preview status
bun run preview logs
bun run preview stop
```

Killing only the listening process with `fuser` can leave the daemon manager believing preview is still running. Later previews may then report `Preview server already running at ...` and exit, even when a different `--port` is supplied. Stop the daemon before resorting to a port kill.

Only if a non-daemon process remains and you have confirmed that it belongs to this repository's playground, use:

```sh
fuser -k 4321/tcp
fuser -k 4322/tcp
```

Never kill an unknown process or a manually managed user preview. If development mode finds `4321` occupied, it may use `4322`; verify the actual URL rather than assuming the default port.

### Test-owned servers

Playwright's main [webServer configuration](../../theme/starter/playwright.config.ts) automatically performs a test-mode build and starts preview. You do not need to start a server before `bun run test` or `bun run test:full`.

The configured command unsets `AGENT` and `OPENCODE`, sets `PLAYWRIGHT_TEST=true` for the build, and starts preview on the selected test port. Keep the `unset AGENT OPENCODE` prefix: without it, Astro's agent-environment detection can daemonize preview, causing Playwright to report `Process exited early`.

Outside CI, `reuseExistingServer: !CI` allows Playwright to reuse a server already on the test port. In that case it may skip its build and silently test a stale or foreign site. Before a default-port run, ensure port `4321` is free or intentionally owned by the exact build under test.

To preserve a manual preview on `4321`, use a free alternate port:

```sh
TEST_PORT=4323 bun run test
TEST_PORT=4323 bun run test:full
TEST_PORT=4323 bun run test:matrix
```

All test tiers honor `TEST_PORT`; ensure the alternate port is also free. Two limits matter:

- `bun run playground:setup` always kills `4321` and `4322`, regardless of `TEST_PORT`.
- The matrix runner invokes `bun run preview stop` before each variant even when `TEST_PORT` is set. Do not run the matrix alongside a manually managed preview that must survive.

A content-dependent failure wave across SEO metadata, attribution locators, or error pages is a strong signal that Playwright tested the wrong server/build. Check the port, preview status, and playground freshness before changing assertions or rerecording screenshots.

## Check, build, and test tiers

| Tier | Command | Coverage and cost |
|---|---|---|
| Static check | `bun run check` | Astro static analysis; fast fail-fast gate. |
| Production build | `bun run build` | Validates the generated playground and emits `playground/dist/`. |
| Quick tests | `bun run test` | Fast feedback during development; two projects. |
| Full tests | `bun run test:full` | All configured browser/device/scheme projects; use for broader validation and before release. |
| Matrix | `bun run test:matrix` | Separate build/preview/test cycle for each config variant. |
| Release validation | `bun run test:release` | Full tests plus matrix; the comprehensive local gate. |

The main Playwright config already uses HTML and list reporters. If overriding the reporter, retain a terminal reporter, for example:

```sh
bun run test --reporter=list
```

Do not declare success from a shortened tail of the output: failure and flaky counts can appear above the final passed/skipped lines. Review the full summary and fresh artifacts.

### Main test projects

| Project | Device/browser | Color scheme | Tier |
|---|---|---|---|
| `firefox-light` | Desktop Firefox | Light | Quick + full |
| `chrome-mobile-dark` | Pixel 5 / Chromium | Dark | Quick + full |
| `firefox-dark` | Desktop Firefox | Dark | Full only |
| `chrome-light` | Desktop Chrome | Light | Full only |
| `firefox-mobile-light` | Pixel 5 profile / Firefox | Light | Full only |
| `noscript` | Desktop Chrome, JavaScript disabled | Not forced | Full only |

WebKit is commented out in the current config; the full tier is not Safari/WebKit coverage. To target one full-tier project from the root, for example:

```sh
bun run test:full --project=noscript
```

Locally the main suite is fully parallel with no retries. On CI it uses one worker, two retries, and rejects focused tests via `forbidOnly`.

### Test authoring constraints

- Canonical specs live in [theme/starter/testing/tests/](../../theme/starter/testing/tests/); root commands run their playground copies.
- Use [testing/utils/content-parser.ts](../../theme/starter/testing/utils/content-parser.ts) for expected values derived from content. Do not hardcode demo content in assertions.
- `PLAYWRIGHT_TEST=true` is set by the test build, not by the developer invoking the root command. It enables test-mode behavior used to stabilize animations and reveals.
- The `noscript` project verifies graceful degradation: the preloader is hidden and revealed content has `opacity: 1`.
- Preserve the starter's explicit path mappings when changing configs. `@/*` maps to `src/*`, `@content/*` maps to `src/content/*`, and the theme aliases retain workspace-relative paths before the installed-package fallback. Prefer aliases over deep relative imports; see [starter `tsconfig.json`](../../theme/starter/tsconfig.json). Workspace tooling can also use the root `@theme/*` and `@starter/*` aliases in [root `tsconfig.json`](../../tsconfig.json).

## Config matrix

The [matrix runner](../../theme/starter/scripts/test-config-matrix.ts) discovers `testing/configs/config-*.ts` dynamically. The current five variants are:

| Variant | Focus |
|---|---|
| `config-colors` | Light/dark CSS custom properties. |
| `config-contact` | Contact provider, action, and checkbox count. |
| `config-fonts` | Font families and sizes. |
| `config-layout` | Global margins and navigation dimensions. |
| `config-noanim` | Disabled-animation state. |

For each variant, the runner:

1. Stops the preview daemon and clears the selected test port.
2. Builds with `PLAYWRIGHT_TEST=true` and `THEME_CONFIG_PATH` pointing at that variant.
3. Starts preview with both `--host` and `--port`. `--host` is required for the IPv4 `localhost` readiness check; `--port` is required for `TEST_PORT`.
4. Runs only `config-matrix.spec.ts` with the `chromium` and `firefox-dark` projects.
5. Stops preview and continues to the next variant, even after a failure. The final exit code is nonzero if any variant failed.

The matrix does not use the main Playwright `webServer`; the script owns that lifecycle. Do not remove its daemon cleanup, host flag, or port flag to work around a timeout.

Config expectations live in [testing/configs/expectations.ts](../../theme/starter/testing/configs/expectations.ts), and computed-style/DOM verification lives in [testing/utils/verify-config.ts](../../theme/starter/testing/utils/verify-config.ts). When adding a variant, add a matching expectation entry; otherwise the matrix spec skips it.

Matrix runs do not install browsers. Provision them from the root first:

```sh
bun run playwright:install
bun run test:matrix
```

## Snapshots, reports, and generated artifacts

All paths below are relative to the repository root.

| Artifact | Location | Lifetime |
|---|---|---|
| Production build | `playground/dist/` | Generated; erased by playground setup. |
| Main HTML report | `playground/testing/playwright-report/` | Generated; erased by setup or a later report run. |
| Main test artifacts | `playground/testing/test-results/` | Generated diffs/screenshots and retry traces. |
| Matrix HTML report | `playground/testing/playwright-report-matrix/` | Generated; the runner reuses this path for each variant. |
| Matrix test artifacts | `playground/testing/test-results-matrix/` | Generated; inspect promptly after a matrix run. |
| Main/matrix baselines in execution space | `playground/testing/tests/*-snapshots/` | Copied from starter or generated locally; erased by setup unless copied back. |
| Canonical local baseline copy | `theme/starter/testing/tests/*-snapshots/` | Survives setup locally, but baseline PNGs are gitignored. |

Baseline PNGs and `*-snapshots/` directories are ignored by [root `.gitignore`](../../.gitignore); they are not distributed through Git. Some `.png.license` sidecars are tracked. Follow [CONTRIBUTING.md](../../CONTRIBUTING.md) for any licensing metadata you add.

### Generate or update baselines

Update the quick tier from the root:

```sh
bun run test --update-snapshots
```

Update all main-suite projects:

```sh
bun run test:full --update-snapshots
```

Update matrix baselines:

```sh
MATRIX_UPDATE_SNAPSHOTS=1 bun run test:matrix
```

Review generated images and diffs before accepting them. After an intentional update, preserve the baseline directories in canonical starter source so the next playground setup copies them back:

```sh
cp -r playground/testing/tests/*-snapshots/ theme/starter/testing/tests/
```

That copy overwrites same-named files. Diff first and preserve unrelated local work. Because the PNGs are ignored, this copy is a local continuity measure, not a substitute for CI's snapshot cache.

Before rerecording after dependency changes, verify the resolved Playwright and `astro-icon` versions in `bun.lock`. Browser binaries must match the resolved Playwright version. `astro-icon` 1.2.x changed SVG sprite emission and can produce icon-related visual differences; do not mask an unexplained dependency-driven diff by automatically accepting new baselines.

### CI snapshot flow

The [visual-test CI job](../../.github/workflows/ci.yml) restores the snapshot cache **before** `playground:setup`, because setup is what carries baselines into the playground. If no usable cache exists, the job attempts to trigger [Generate Baselines](../../.github/workflows/generate-baselines.yml) on `main` and fails with instructions to rerun after it completes. Fork PRs may require a maintainer to run that workflow manually.

Generate Baselines runs the playground's unrestricted `test` script with `--update-snapshots`, so it records all configured main-suite projects, copies the snapshot directories back to the starter, and saves them in the Actions cache. It does not generate matrix baselines.

## CI and release flow

### What CI actually runs

| Workflow | Trigger | Relevant behavior |
|---|---|---|
| [CI Gatekeeper](../../.github/workflows/ci.yml) | Relevant PRs to `main`, or manual dispatch | Secret scan, changeset-presence check, frozen dependency install, optional Renovate validation, playground setup, and `bun run check`. |
| [Playwright Visual Regression](../../.github/workflows/ci.yml) | Manual dispatch or PR label `run-visual-tests`, after validation | Restores snapshots, sets up playground, installs Chromium/Firefox, and runs the **quick** `bun run test` tier. |
| [Release Engine](../../.github/workflows/create_release_pr.yml) | Relevant pushes to `main`, or manual dispatch | Uses Changesets to create/update the Version Packages PR with `bunx changeset version`. |
| [Deploy Demo](../../.github/workflows/deploy-demo.yml) | Relevant pushes to `main`, or manual dispatch | Sets `SITE_URL`/`BASE_PATH`, builds the playground, and deploys `playground/dist/` to Pages. |
| [Secure Theme Package Release](../../.github/workflows/publish.yml) | Published GitHub release, or manual dispatch | Reinstalls, sets up playground, runs `bun run check`, audits the package, guards the version, and publishes with provenance. |

A green default PR check does not imply that the full suite or config matrix ran. `bun run test:release` is the comprehensive local release-validation command; current CI does not enforce that combined tier on every PR or publication.

## Commit, push, and PR requirements

These requirements come from the active GitHub ruleset, CI workflow, and repository hooks. A changeset is a push/PR gate, not a requirement for every individual commit.

| Requirement | Enforced by | Exact rule |
|---|---|---|
| Signed commits | [main branch ruleset](../../.github/rulesets/main-branch-protection.json) | `main` requires signed commits. Local git/jj are configured for SSH signing; do not bypass it. |
| Pull request | [main branch ruleset](../../.github/rulesets/main-branch-protection.json) | `main` requires a PR; direct pushes and force-pushes are blocked. The current ruleset requires zero approving reviews. |
| Pending changeset on PRs | [CI Gatekeeper](../../.github/workflows/ci.yml) | Relevant non-bot PRs need at least one `.changeset/*.md` file other than `README.md`. Dependabot, Renovate, and `changeset-release/main` are exempt. The check is global: it does not prove the PR itself added a changeset. |
| Pending changeset + pushed-diff check | [jj pre-push hook](../../.jj-hooks/pre-push.sh) | Every push, including development on a fork's `main`, requires at least one pending `.changeset/*.md` anywhere, matching CI. When pushed commits touch `theme/` or root `package.json`, the push must also add or modify a changeset in the pushed diff. |
| Pending changeset on git pushes | [git pre-push hook](../../.githooks/pre-push) | Every push, including a fork's `main`, requires at least one pending changeset anywhere in `.changeset/`. |
| Secret scan | [git pre-commit/pre-push hooks](../../.githooks/), [jj pre-push hook](../../.jj-hooks/pre-push.sh), CI | Betterleaks must be installed and pass. Never commit credentials, tokens, private keys, or production secrets. |
| Validation | [CI Gatekeeper](../../.github/workflows/ci.yml) | Relevant PRs run a frozen install, playground setup, and `bun run check`. Visual tests run only when requested by label or manual dispatch; run the appropriate local tier before pushing. |

For routine fixes in this single-maintainer repository, use a **patch** changeset. For a package-facing change, create it from the root and include it in the same push/PR:

```sh
bunx changeset
```

New or moved text files also need the SPDX headers described in [CONTRIBUTING.md](../../CONTRIBUTING.md). The Version Packages PR, not a normal feature/fix PR, owns package version and changelog updates.

### Changesets and versions

For a package-facing change, create release metadata from the root:

```sh
bunx changeset
```

Commit the resulting `.changeset/*.md` with the change. CI requires at least one non-README changeset on relevant PRs, except for bot PRs and the `changeset-release/main` Version Packages PR. The check establishes presence, not semantic correctness; choose the intended package and bump deliberately.

The repository is currently in Changesets prerelease mode with tag `beta`; see [.changeset/pre.json](../../.changeset/pre.json) and [.changeset/config.json](../../.changeset/config.json).

The normal flow is:

1. Make canonical source changes and add a changeset.
2. Run `bun run check`, `bun run build`, and the test tiers appropriate to the change; use `bun run test:release` before release.
3. Merge to `main`. Release Engine opens or updates the Version Packages PR.
4. Review that PR's versions/changelogs and keep the starter's `astro-freelance-persona_theme` dependency range aligned with [theme/package.json](../../theme/package.json).
5. Merge the Version Packages PR, then publish a GitHub release for the merged version.

The Version Packages PR owns version and changelog updates. Publication does **not** bump the version: [publish.yml](../../.github/workflows/publish.yml) publishes exactly the version already in `theme/package.json`. It derives the npm dist-tag from a prerelease version when present, otherwise uses `latest`.

If publication reports that the version already exists, do not retry unchanged. Merge the Version Packages PR first, or otherwise land the intended version through the Changesets flow, then cut the release again. Do not use a local manual publish as a workaround; the workflow provides the trusted-publication and provenance path.

## Failure recovery

| Symptom | Safe recovery |
|---|---|
| `playground/ missing` or a root script cannot enter the playground | Run `bun run playground:setup` only for initial creation or after approval to reset existing work. Do not fall back to package-local execution. |
| Playground behavior does not reflect starter/test/config edits | The playground is a copy. Preserve any playground work, then request an approved setup refresh. Theme edits are linked and normally do not require this. |
| Stale schema/type errors, missing props, or odd compile metadata | Preserve work, then use an approved playground reset followed by `bun run check` and `bun run build`. Avoid deleting package-local output as a first response. |
| Port conflict, stale preview, or tests hitting the wrong site | Inspect `bun run preview status`/`logs`; stop a repository-owned daemon with `bun run preview stop`. Kill a remaining process only after confirming ownership, or use a free `TEST_PORT`. |
| `Preview server already running` after a port kill | Stop the daemon with `bun run preview stop`, check status, then retry. `fuser` alone does not clear daemon state. |
| Playwright reports `Process exited early` | Check for an orphaned preview daemon and preserve the webServer command's `unset AGENT OPENCODE` prefix. |
| Matrix reports `Preview server did not start in time` | Check daemon state first. Confirm the runner still passes `--host` and `--port`, and that `TEST_PORT` is free and reaches the same port in the runner and matrix config. |
| `Executable doesn't exist` or browsers are not installed | Run `bun run playwright:install` from the root to provision the project-matched revision into the shared user-wide cache. Matrix runs need this explicitly; main test tiers self-provision. |
| `A snapshot doesn't exist` on a fresh checkout | Expected: baseline PNGs are gitignored. Generate the required tier locally with `--update-snapshots`, or use the CI Generate Baselines workflow. Do not treat missing baselines as a product regression. |
| Unexpected visual differences | Inspect the full test summary and fresh diff artifacts. Check resolved Playwright and `astro-icon` versions before considering a baseline update. |
| Theme dependency resolution fails after a version change, or builds use an old registry copy | Check that the starter dependency range still accepts `theme/package.json`'s version. Align the canonical manifest/lockfile through the normal root dependency workflow, then use an approved setup refresh to relink the playground. |
| Unresolved `@freelance-persona/*` imports or `No cached compile metadata` | Verify the ordered workspace-relative and `node_modules` fallbacks in [starter `tsconfig.json`](../../theme/starter/tsconfig.json); do not remove the standalone-project fallback. |
| Theme schema updates appear ignored | Verify [starter `src/content.config.ts`](../../theme/starter/src/content.config.ts) still re-exports `collections` from `astro-freelance-persona_theme/content.config`. |
| Subpath-hosted links resolve at the domain root | Build with a non-root base, for example `BASE_PATH=/repo/ bun run build`, and inspect `playground/dist/`. A default-base build cannot prove subpath rewriting. See [Internal Links in Markdown](../features/internal-links-in-markdown.md). |
| A downstream site does not reflect a green playground build | Downstream sites are outside this repository. Confirm they use a published npm release/tag or an explicitly approved local link; playground success alone does not update them. See the [external boundary in CONTEXT.md](../../CONTEXT.md#external-and-downstream-boundary). |
