<!--
SPDX-FileCopyrightText: 2026 The freelance-persona_theme Project Contributors

SPDX-License-Identifier: MIT
-->

# Theme package contract

This directory is the canonical source of the publishable `astro-freelance-persona_theme` npm package. Read [AGENTS.md](../AGENTS.md) and [root CONTEXT.md](../CONTEXT.md) first; this is orientation, not an operations runbook.

## Source map

| Concern | Canonical location |
|---|---|
| Integration and build wiring | `src/freelance-persona/integration.ts`, `src/freelance-persona/plugins/`, `src/freelance-persona/uno.config.ts` |
| Content collections and validation schemas | `src/freelance-persona/content.config.ts` |
| Components, layouts, pages, utilities, and types | `src/freelance-persona/components/`, `layouts/`, `pages/`, `utils/`, `types/` under that source root |
| UnoCSS and plain-CSS styling | `src/freelance-persona/uno.config.ts`, `src/freelance-persona/styles/` |
| Package-local Astro config and compatibility exports | `astro.config.ts`, `index.js` |

`package.json` is authoritative for dependencies, peer/engine support, exports, and published files. Current exports map `.` to the integration; component, layout, page, style, and utility wildcard subpaths to source files; and expose `./config`, `./content.config`, and `./types`.

The explicit npm `files` allowlist is `src/`, `index.js`, and `astro.config.ts`; npm also includes standard package metadata, README, and LICENSE. The starter, tests, repository docs, and other development configuration are not part of that package allowlist.

## Edit and validation route

- Change reusable theme behavior, schemas, integration hooks, and styles here; change consumer examples and tests in [the starter](starter/CONTEXT.md).
- Treat the manifest as the public API boundary. Package-facing changes need a `.changeset/*.md`; Changesets owns version/changelog updates.
- Keep implementation changes in canonical source, not generated build output or `playground/`.
- Root scripts execute against the generated `playground/` with the local theme linked; package-local scripts are not the repository workflow.

| Need | Root command |
|---|---|
| Static check | `bun run check` |
| Production build | `bun run build` |
| Quick visual tests | `bun run test` |
| Full visual tests | `bun run test:full` |
| Config matrix / release validation | `bun run test:matrix` / `bun run test:release` |

Run commands from the repository root. Never install, build, dev, or preview inside `theme/` or `theme/starter/`. Do not rerun `bun run playground:setup` without explicit approval: it recreates `playground/` and kills ports 4321/4322.

## References

- [Starter contract](starter/CONTEXT.md) for canonical demo content and tests.
- [Operations](../docs/dev/operations.md) for procedures and server safety.
- [Theme gotchas](../docs/dev/theme-gotchas.md) for recurring technical traps.
- [Feature docs](../docs/features/) and [decision records](../docs/decisions/) for user-facing behavior and adopted design choices.
