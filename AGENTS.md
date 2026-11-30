<!--
SPDX-FileCopyrightText: 2026 The freelance-persona_theme Project Contributors

SPDX-License-Identifier: MIT
-->

# Astro freelance-persona theme — agent entry

Bun workspace for the publishable Astro theme, canonical starter, and release tooling.

## Read order
1. Start here, then [CONTEXT.md](CONTEXT.md) for the stable repo map.
2. Before editing, read the scoped [theme contract](theme/CONTEXT.md) or [starter contract](theme/starter/CONTEXT.md).
3. Load only the task-specific references below.

## Canonical boundaries
| Area | Authority |
|---|---|
| `theme/` | Publishable npm package and implementation. |
| `theme/starter/` | Canonical demo/template content and test suite. |
| `playground/` | Generated, gitignored copy of starter; disposable execution workspace. |
| `docs/` | End-user docs; features in `docs/features/`, decisions in `docs/decisions/`. |
| `.changeset/` | Release metadata, not general changelog prose. |

## Safe command entry points
Run from the repository root; root scripts delegate to `playground/`. See [operations](docs/dev/operations.md) before serving or testing.
- Check/build: `bun run check`, `bun run build`.
- Test: `bun run test`, `bun run test:full`, `bun run test:matrix`, `bun run test:release`.
- Serve: `bun run dev`, `bun run preview`. Release notes: `bunx changeset`.
Never install, build, dev, or preview inside `theme/` or `theme/starter/`.
Never rerun `bun run playground:setup` without explicit approval: it deletes/recreates `playground/` and kills ports 4321/4322.

## Preserve work and choose supported solutions
- Treat unfamiliar or uncommitted edits and manual tuning as user work. Diff and surface changes before replacing values; never discard them with resets, cleans, or bulk overwrites.
- If an overwrite happens, report what was lost immediately and help recover it.
- Prefer native web-platform features and ecosystem-supported solutions. Assess and propose a supported option before custom plumbing; when custom code is necessary, say so and label its maintenance cost.

## Docs and release
- End-user docs belong in `docs/`; developer runbooks belong in `docs/dev/operations.md` and `docs/dev/theme-gotchas.md`. Keep this file and `CONTEXT.md` routing-only.
- Before committing, pushing, or opening a PR, follow the [commit/PR checklist](docs/dev/operations.md#commit-push-and-pr-requirements): sign commits, scan for secrets, and satisfy the changeset gates.
- Package-facing changes need a `.changeset/*.md` (use `bunx changeset`); non-bot PRs need at least one pending changeset even when the gate is global rather than per-PR.
- Changesets' Version Packages PR owns versions/changelogs; keep the starter's theme dependency range aligned with `theme/package.json`.
- Publishing a GitHub release publishes the existing `theme/package.json` version; it does not bump it.

## Route by task
| Task | Read first | Work belongs in |
|---|---|---|
| Theme implementation | [theme contract](theme/CONTEXT.md) | `theme/` |
| Demo, template, or tests | [starter contract](theme/starter/CONTEXT.md) | `theme/starter/` |
| Commands, servers, validation | [operations](docs/dev/operations.md) | Generated results only in `playground/` |
| Recurring technical trap | [theme gotchas](docs/dev/theme-gotchas.md) | `docs/dev/theme-gotchas.md` |
| User feature or design decision | `docs/features/` or `docs/decisions/` | `docs/` |
| Release preparation | `.changeset/README.md`, `.github/workflows/` | `.changeset/` and release-owned files |

This repository uses the ICM AGENTS.md pattern, coined by Jake Van Clief — https://github.com/RinDig/Interpretable-Context-Methodology. The related skill is icm-architect (https://github.com/RinDig/icm-architect).
