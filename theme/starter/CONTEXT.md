<!--
SPDX-FileCopyrightText: 2026 The freelance-persona_theme Project Contributors

SPDX-License-Identifier: MIT
-->

# Starter contract

This directory is the canonical consumer-style Astro template, demo content, and test suite. Read [AGENTS.md](../../AGENTS.md) and [root CONTEXT.md](../../CONTEXT.md) first. This file may be copied or shared with users, so keep its wording public-safe.

## Canonical responsibilities

| Concern | Canonical location |
|---|---|
| Demo routes, blog/legal views, and utility/error pages | `src/pages/` |
| Frontmatter-driven demo content | `src/content/sections/`, `src/content/blog_posts/`, `src/content/legal/` |
| Content-schema connection | `src/content.config.ts` re-exports the theme collections; schema authority stays in [the theme](../CONTEXT.md) |
| Consumer configuration and presentation inputs | `src/freelance-persona.config.ts`, `src/fonts.ts`, `src/assets/`, `src/icons/` |
| Consumer integration and project config | `astro.config.mjs`, `package.json`, `tsconfig.json`, Playwright configs |
| Behavior and visual regression coverage | `testing/tests/`, including committed snapshot directories |
| Config-matrix variants and assertions | `testing/configs/`, `testing/utils/verify-config.ts`, `testing/tests/config-matrix.spec.ts` |
| Matrix build/test lifecycle | `scripts/test-config-matrix.ts`, `playwright.matrix.config.ts` |

Demo frontmatter must validate against the theme's collections. Current matrix variants cover colors, contact settings, fonts, layout, and animation behavior; `testing/utils/content-parser.ts` supports assertions derived from canonical content.

## Relationship to the playground

`playground/` is a generated, gitignored copy of this starter with the local theme linked. Root scripts and CI execute there; it is disposable, not a second source of truth.

- Make durable content, template, config, and test edits here. Copy intentional changes out of `playground/` back to these canonical paths.
- Dependency, Astro build, and Playwright report/result directories are generated output, not durable source.
- Downstream user customisations remain outside this repository unless intentionally promoted; keep the starter's theme dependency range aligned with `theme/package.json`.

## Safe repository checks

| Need | Root command |
|---|---|
| Static check / production build | `bun run check` / `bun run build` |
| Development server / built-site preview | `bun run dev` / `bun run preview` |
| Quick / full visual tests | `bun run test` / `bun run test:full` |
| Config matrix / release validation | `bun run test:matrix` / `bun run test:release` |

Run these from the repository root, never by installing, building, serving, or testing inside `theme/starter/`. Do not rerun `bun run playground:setup` without explicit approval: it recreates `playground/` and kills ports 4321/4322.

## Public wording and references

Use placeholder or example values; exclude personal data, machine-specific paths, private deployments, and session-specific state. Describe supported template behavior rather than internal debugging history.

- [Theme package contract](../CONTEXT.md) for implementation and schema ownership.
- [Operations](../../docs/dev/operations.md) for procedures and server safety, and [theme gotchas](../../docs/dev/theme-gotchas.md) for recurring technical traps.
