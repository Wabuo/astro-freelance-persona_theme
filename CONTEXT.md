<!--
SPDX-FileCopyrightText: 2026 The freelance-persona_theme Project Contributors

SPDX-License-Identifier: MIT
-->

# Repository context — stable map

This is an orientation map, not a code-reorganisation plan or an operations runbook. Start with [AGENTS.md](AGENTS.md); load only the contract and references needed for the task.

## Flow and canonical areas

`theme/` implementation + `theme/starter/` demo/tests → generated `playground/` → root validation → Changesets release → published npm package/downstream sites.

| Area | Role | Authority |
|---|---|---|
| `theme/` | Publishable package. `theme/package.json` defines its version, exports, files, and dependencies; `theme/src/freelance-persona/` holds the implementation. | Canonical package source. |
| `theme/starter/` | Consumer-style Astro template. `src/` holds canonical demo pages, content, config, and fonts; `testing/` holds canonical Playwright specs, configs, fixtures, and utilities; `scripts/` holds the config-matrix runner. | Canonical demo/template/test source. |
| `playground/` | Gitignored copy of `theme/starter/` with the local theme linked. Root scripts and CI execute here. | Generated and disposable; never the durable home for edits. |
| `docs/` | End-user documentation. `docs/features/` explains features; `docs/decisions/` records adopted design decisions. | Canonical human-facing docs. |
| `.changeset/` | Pending release metadata and Changesets configuration, including prerelease state. | Canonical release intent. |
| `.github/workflows/` | CI, visual baselines, demo deployment, release-PR creation, and package publication. | Automation; follows the root/playground command flow. |

Root `package.json`, `bun.lock`, and `tsconfig.json` provide workspace scripts, dependency locking, and the `@theme/*` / `@starter/*` aliases. Package-local execution scripts are not the repository workflow.

## Current command pointers

The authoritative definitions are in root `package.json`. Procedures, prerequisites, server safety, and snapshot handling belong in [docs/dev/operations.md](docs/dev/operations.md).

| Need | Root entry point | Pointer |
|---|---|---|
| Create/reset execution workspace | `bun run playground:setup` | Destructive; explicit approval before resetting an existing playground. |
| Static check | `bun run check` | Runs in `playground/`. |
| Production build | `bun run build` | Runs in `playground/`. |
| Development server | `bun run dev` | Runs in `playground/`. |
| Built-site preview | `bun run preview` | Runs in `playground/`. |
| Quick visual tests | `bun run test` | Runs the quick project tier in `playground/`. |
| Full visual tests | `bun run test:full` | Runs the full project tier in `playground/`. |
| Config matrix | `bun run test:matrix` | Runs the copied starter matrix runner in `playground/`. |
| Release validation | `bun run test:release` | Full tier plus config matrix. |
| Release note | `bunx changeset` | Creates metadata under `.changeset/`. |

## Source, docs, tests, and release ownership

- **Theme behavior:** edit `theme/`; its package manifest is the public export boundary.
- **Demo/template behavior and tests:** edit `theme/starter/`; copy intentional durable changes out of `playground/` back to their canonical starter paths.
- **User documentation:** edit `docs/`; use `docs/features/` for feature behavior and `docs/decisions/` for durable architectural choices.
- **Developer/agent reference:** [docs/dev/operations.md](docs/dev/operations.md) owns procedures; [docs/dev/theme-gotchas.md](docs/dev/theme-gotchas.md) owns recurring technical traps.
- **Release intent:** add Changesets metadata. The Version Packages PR owns versions/changelogs; publication uses the version already in `theme/package.json` and does not bump it. Commit signing, PR protection, secret scanning, and the exact changeset gates are listed in the [commit/PR checklist](docs/dev/operations.md#commit-push-and-pr-requirements).

Scoped contracts are at [theme/CONTEXT.md](theme/CONTEXT.md) and [theme/starter/CONTEXT.md](theme/starter/CONTEXT.md). They should name each area's inputs, outputs, and checks without duplicating this map or the developer runbooks.

## External and downstream boundary

Standalone user sites are outside this repository: their content, configuration, dependencies, installs, and local links are not managed here. The starter demonstrates the consumer import pattern, but it is not a downstream site's source of custom content.

Downstream sites receive theme changes through a published npm release/tag or an explicitly approved local link. A green playground build does not prove a downstream site is using the new package. Do not copy downstream customisations into the canonical starter unless they are intentional template changes.
