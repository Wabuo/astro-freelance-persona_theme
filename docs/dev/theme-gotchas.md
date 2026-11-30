<!--
SPDX-FileCopyrightText: 2026 The freelance-persona_theme Project Contributors

SPDX-License-Identifier: MIT
-->

# Theme implementation gotchas

Recurring traps for agents working in `theme/`. This is not an operations runbook: command procedures belong in `docs/dev/operations.md`, and user-facing behavior belongs in `docs/features/` or `docs/decisions/`.

`theme/` is the package authority, `theme/starter/` is the demo/template/test authority, and `playground/` is generated. Current source and the canonical docs linked below win over historical notes.

## Styling, Astro, and CSP

### Scoped `<style>` imports silently miss other components' markup

- **Problem:** A partial imported inside a normal Astro `<style>` is scoped to that component. Selectors then fail against child components, slotted Markdown, or plugin-generated HTML.
- **Current rule:** Import reusable partials from `<style is:global>`, normally as `@import "…" layer(components)`. Keep those import blocks before local literal `<style>` blocks so same-specificity ties retain their intended order. If a partial's classes render in several components, each renderer must import it; the bundler deduplicates the result. Reserve scoped styles for the owning component's markup, using `:global()` deliberately for child/plugin content.
- **Sources:** [Astro styles and cascade order](https://docs.astro.build/en/guides/styling/#cascading-order), [`FilteredPostsSection.astro`](../../theme/src/freelance-persona/components/sections/FilteredPostsSection.astro), [`ShareMenu.astro`](../../theme/src/freelance-persona/components/ui/ShareMenu.astro).

### Grouped selectors can raise specificity in every context

- **Problem:** `:is()` and a CSS nesting selector list take the highest specificity among their arguments. Grouping a simple context with a descendant context silently promotes all of them and breaks per-context overrides.
- **Current rule:** Split selector groups when their members have different complexity. Do not respond by adding another `!important`. `_attribution.css` deliberately separates simple and descendant contexts for this reason.
- **Sources:** [MDN: `:is()`](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/Selectors/:is), [MDN: nesting and specificity](https://developer.mozilla.org/en-US/docs/Web/CSS/Guides/Nesting/Nesting_and_specificity), [`_attribution.css`](../../theme/src/freelance-persona/styles/_attribution.css).

### Cascade layers are contractual; Wind4's utility layer is named `default`

- **Problem:** An unlayered reset beats layered component rules regardless of specificity. The layer name seen in built CSS is also surprising: Wind4 emits utilities into `default`, not `utilities`.
- **Current rule:**
  - Keep `outputToCssLayers: true` and the nested `preflights.reset: true` in `uno.config.ts`; a top-level reset key is ignored.
  - Preserve the early `@layer theme, base, components, utilities;` statement in `BaseLayout`. First declaration wins, and vendor layers must be named before `components`.
  - `default` is unlisted in that statement, so it sorts after `components`; the `utilities` name currently matches nothing. Normal utilities therefore beat layered theme rules. Change the markup's utility rather than fighting it with a layered selector.
  - `!important` reverses layer priority. Remove stale important utilities instead of escalating specificity.
  - Keep `_code-blocks.css` unlayered: its `:root:root` overrides are designed to beat Expressive Code's unlayered rules and would invert if layered.
- **Sources:** [`uno.config.ts`](../../theme/src/freelance-persona/uno.config.ts), [`BaseLayout.astro`](../../theme/src/freelance-persona/layouts/BaseLayout.astro), [`main.css`](../../theme/src/freelance-persona/styles/main.css), [MDN: cascade layers](https://developer.mozilla.org/en-US/docs/Learn_web_development/Core/Styling_basics/Cascade_layers).

### The Wind4 reset changes layout and typography assumptions

- **Problem:** Replaced elements become block-level, `max-width: 100%` clamps deliberate oversizing, universal padding removal collapses table cells, and the mono stack becomes config-driven. Removing an "unused" legacy class can also remove a positioning carrier.
- **Current rule:** Expect `img`, `svg`, and `video` to be blockified; use `mx-auto` for centering, explicit inline display for icons, and re-declare `max-width` when intentionally exceeding a container. `_type.css` owns the restored table-cell padding and the narrower semantic `.container`; keep the Wind4 `container` utility blocked. Mono identity flows through `theme.font.mono` → `var(--font-mono)`. Before deleting legacy classes, inspect computed layout rather than assuming they are decorative.
- **Sources:** [`base.css`](../../theme/src/freelance-persona/styles/base.css), [`_type.css`](../../theme/src/freelance-persona/styles/_type.css), [`uno.config.ts`](../../theme/src/freelance-persona/uno.config.ts), [`_theme-dropdown.css`](../../theme/src/freelance-persona/styles/_theme-dropdown.css).

### Inline styles must be checked against the built CSP, not dev mode

- **Problem:** Inline styles can work in development or a non-CSP build and disappear in production. A hash or nonce in a directive makes `'unsafe-inline'` ineffective in that directive, and browsers do not fall back from `style-src-elem`/`style-src-attr` to `style-src`.
- **Current rule:** Do not simplify the style policy in `integration.ts`. It explicitly declares `style-src-elem 'self' 'unsafe-inline'` and `style-src-attr 'unsafe-inline'` so `set:html` style blocks, config nudges, `define:vars`, and syntax-highlighting colors remain covered. Register custom script/style hashes before the layout `<head>` is serialized; a child component's render-time registration can be too late. Raw inline scripts from content are still blocked unless deliberately hashed or allowed. Prefer static CSS for reusable or behavior-critical styling, but do not assume the current policy bans all style attributes.
- **Version correction:** The legacy claim that object-form `styleDirective.resources` always serializes as `[object Object]` is superseded on Astro ≥7.1, which supports scoped `{ resource, kind }` entries and documents suppressing hashes on directives containing `'unsafe-inline'`. The package also peers on Astro 6, so retain the current compatibility-safe string/directive form unless the peer range and built output are revalidated. The note in `mobile-grid-order.md` saying CSP blocks style attributes whenever hashes exist is not current.
- **Sources:** [`integration.ts`](../../theme/src/freelance-persona/integration.ts), [`BaseLayout.astro`](../../theme/src/freelance-persona/layouts/BaseLayout.astro), [SECURITY.md](../../SECURITY.md), [Astro CSP configuration](https://docs.astro.build/en/reference/configuration-reference/#securitycspstyledirectiveresources), [mobile grid order](../features/mobile-grid-order.md).

### The fluid root dial makes mixed-unit formulas drift

- **Problem:** Desktop `rem` values scale with the root dial, while `vw`/`vh` continue tracking the viewport. They diverge in the dial's floor and cap zones; fixed `px` sizes also break photographic proportionality.
- **Current rule:** Follow the adopted scaling decision: use `rem` for page-scaled geometry, `cqi` for component-proportional geometry, and reserve `px` for hairlines or sub-pixel optical fixes. Do not mix `vw`/`vh` with `rem` in one formula inside the floor/cap zones. The separate display-heading and prose-heading regimes are intentional; do not "unify" them without revisiting the heading ADR.
- **Sources:** [Proportional desktop scaling ADR](../decisions/2026-09-06-proportional-desktop-scaling.md), [Heading regimes ADR](../decisions/2026-09-14-heading-regimes.md), [`base.css`](../../theme/src/freelance-persona/styles/base.css).

### CSS minification is deliberately disabled for an anchored container query

- **Problem:** The pinned Lightning CSS version cannot parse the `@container anchored(…)` rule in `nav-home.css`. Enabling minification as cleanup can fail the build or alter valid CSS.
- **Current rule:** Keep `vite.build.cssMinify: false` until the CSS toolchain supports that syntax and the navigation visuals have been revalidated. Treat the root Lightning CSS override and this setting as a coupled compatibility constraint.
- **Sources:** [`integration.ts`](../../theme/src/freelance-persona/integration.ts), [`nav-home.css`](../../theme/src/freelance-persona/styles/nav-home.css), [root `package.json`](../../package.json).

## Routing and content

### Post folders are organizational; the filename is the URL slug

- **Problem:** Using raw `post.id` in a route or link exposes folder depth and produces 404s. Two files with the same basename flatten to one URL; Astro's default conflict behavior can warn and keep only one page.
- **Current rule:** Keep flattening in both `getStaticPaths` and every post-link builder. There is no `slug` frontmatter field. Category URLs are derived from titles with the shared `slugify()` helper and live under `/blogs/<slug>`. Duplicate post basenames are a hard build failure by design. Use base-aware link construction; `resolveLink()` is the helper for new code-created links, while existing direct `BASE_URL` concatenation must preserve trailing-slash behavior.
- **Sources:** [URL slugs](../url-slugs.md), [`BlogPost.astro`](../../theme/src/freelance-persona/pages/posts/BlogPost.astro), [`FilteredPostsSection.astro`](../../theme/src/freelance-persona/components/sections/FilteredPostsSection.astro), [`BlogCategoriesSection.astro`](../../theme/src/freelance-persona/components/sections/BlogCategoriesSection.astro), [`BlogSidebar.astro`](../../theme/src/freelance-persona/components/blog/BlogSidebar.astro).

### Root-absolute links and font URLs fail on subpath hosting

- **Problem:** `marked.parseInline()` does not know `BASE_URL`; hard-coded `/…` links work at a domain root and 404 under a project subpath. A root-only build cannot prove subpath correctness. MathJax font URLs have the same base-path requirement.
- **Current rule:** Pass code-created internal links through `resolveLink()` and parsed Markdown HTML through `resolveParsedInline()`. Exercise a non-root base when changing link behavior. Keep MathJax's `fontURL` base-aware and without a trailing slash: MathJax adds its own slash, so a doubled slash produces missing fonts and fallback metrics.
- **Sources:** [Internal links in Markdown](../features/internal-links-in-markdown.md), [`linkUtils.ts`](../../theme/src/freelance-persona/utils/linkUtils.ts), [`integration.ts`](../../theme/src/freelance-persona/integration.ts), [starter `astro.config.mjs`](../../theme/starter/astro.config.mjs), [Math and chemistry](../features/math-and-chemistry.md).

### Image attribution is conditional and path-specific

- **Problem:** The legacy "all content images require `img_credit` and `img_license`" rule is too broad. It also hides differences between frontmatter images, MDX figures, and bare Markdown images.
- **Current rule:** Frontmatter hero/background, avatar, qualification, category, and blog thumbnail images require `img_alt`, credit, and license when the image exists; `'hidden'` is the explicit decorative/attribution opt-out. The About avatar uses `img_alt` with `avatar_credit`/`avatar_license`; qualification images use unprefixed `img_*` fields. `<Figure>` requires `img_alt` but credit/license remain optional. A bare Markdown image only warns and bypasses the figure/attribution treatment; prefer `<Figure>` or the query syntax. Keep `remarkExtractImageParams` ahead of Astro's asset pipeline so query parameters do not become part of the image URL.
- **Sources:** [`content.config.ts`](../../theme/src/freelance-persona/content.config.ts), [`Figure.astro`](../../theme/src/freelance-persona/components/Figure.astro), [`figureParser.ts`](../../theme/src/freelance-persona/utils/figureParser.ts), [`rehypeFigures.ts`](../../theme/src/freelance-persona/plugins/rehypeFigures.ts), [rich figures](../features/rich-figures.md).

### Attribution data shapes are not interchangeable

- **Problem:** A value can validate in content and still render incorrectly. Section/category credits are `{ name, url?, icon? } | 'hidden'`; blog credits also allow a plain string, but `ImageAttribution` reads `.name`. Blog custom licenses use `{ name, url }`, while the shared renderer expects `{ license, url }`.
- **Current rule:** Preserve or normalize these unions at the rendering boundary; do not collapse them during schema refactors. Keep object-form credits/custom licenses when passing data to `ImageAttribution`. `FilteredPostsSection` sets `disableLinks` because its whole card is wrapped in an anchor—retaining that flag prevents nested interactive content.
- **Sources:** [`content.config.ts`](../../theme/src/freelance-persona/content.config.ts), [`ImageAttribution.astro`](../../theme/src/freelance-persona/components/ui/ImageAttribution.astro), [`licenseUtils.ts`](../../theme/src/freelance-persona/utils/licenseUtils.ts), [`FilteredPostsSection.astro`](../../theme/src/freelance-persona/components/sections/FilteredPostsSection.astro).

### Content dates and collection wiring are shared contracts

- **Problem:** Visual dates drift if components switch locale/options independently. Theme schema updates appear ignored when a consumer defines a shadow collection instead of re-exporting the theme's collections.
- **Current rule:** Keep visual dates on `en-GB` with two-digit day, short month, and numeric year (`01 Jan 2026`). Keep `theme/starter/src/content.config.ts` as the exact re-export of `astro-freelance-persona_theme/content.config`; schema authority stays in the theme. If validation looks stale, check the resolved package and this re-export before considering a destructive playground reset.
- **Sources:** [`content.config.ts`](../../theme/src/freelance-persona/content.config.ts), [starter `content.config.ts`](../../theme/starter/src/content.config.ts), [`FilteredPostsSection.astro`](../../theme/src/freelance-persona/components/sections/FilteredPostsSection.astro), [starter contract](../../theme/starter/CONTEXT.md).

## Reveal and interaction behavior

### IntersectionObserver ratio thresholds can hide tall content forever

- **Problem:** A ratio threshold measures the fraction of the target that is visible. An element taller than `1 / threshold` viewports may never reach that fraction while its top is on screen, leaving long articles blank.
- **Current rule:** The reveal engine uses `threshold: 0`. The configured `scroll_animations.threshold` is translated into a bottom `rootMargin` inset, clamped to `0…0.5`, so the "ignore slivers" intent is independent of target height. An explicit `root_margin` wins, except for the literal default sentinel `0px 0px -50px 0px`, which is treated as unset. Initial-fold elements use a separate no-inset observer so bottom-anchored mobile content is not trapped in the excluded zone. CSS defaults to visible, the safety timeout removes `js-loading`, and both `<noscript>` and test mode force reveals visible.
- **Test corollary:** Settle the scroll reveal before hovering, then settle the hover transition before capturing a comparison. Otherwise the two transforms race and produce small load-dependent ghost diffs.
- **Sources:** [`BaseLayout.astro`](../../theme/src/freelance-persona/layouts/BaseLayout.astro), [`base.css`](../../theme/src/freelance-persona/styles/base.css), [`hover.spec.ts`](../../theme/starter/testing/tests/hover.spec.ts), [MDN: `intersectionRatio`](https://developer.mozilla.org/en-US/docs/Web/API/IntersectionObserverEntry/intersectionRatio).

### The mobile nav toggle only opens the popover

- **Problem:** `.nav-toggle` has `command="show-popover"`; clicking it again cannot close the drawer.
- **Current rule:** Close through `.nav-close`, the backdrop, or Escape. The popover uses `popover="auto"`, so native light dismiss is part of the contract. Do not add a duplicate JavaScript toggle merely to make the opener behave like a closer.
- **Sources:** [`Navigation.astro`](../../theme/src/freelance-persona/components/Navigation.astro), [`_mobile-nav.css`](../../theme/src/freelance-persona/styles/_mobile-nav.css), [MDN: Popover API](https://developer.mozilla.org/en-US/docs/Web/API/Popover_API).

### The desktop theme dropdown's backdrop intercepts pointer automation

- **Problem:** Opening the checkbox-driven theme menu displays a full-viewport `.theme-menu-backdrop` below the menu but above page content. A forced coordinate click can still hit that layer even when the target looks visible.
- **Current rule:** Treat this as a hit-testing issue before debugging theme state. State-machine tests may dispatch the label click directly; user-experience checks should use real pointer input after confirming the menu layer. Mobile uses an accordion and disables this backdrop.
- **Sources:** [`_theme-dropdown.css`](../../theme/src/freelance-persona/styles/_theme-dropdown.css), [`_NavLinks.astro`](../../theme/src/freelance-persona/components/ui/_NavLinks.astro), [`theme.spec.ts`](../../theme/starter/testing/tests/theme.spec.ts).

### Icon glyph selection rules are not a reason to remove focus rings

- **Problem:** Icon fonts and inline SVGs can show a text caret or selection highlight. The legacy snippet also removed `outline` from interactive controls, which is not an accessibility-safe rule.
- **Current rule:** Keep `user-select: none` and `caret-color: transparent` on icon glyphs; `pointer-events: none` on decorative children is optional. Never copy the legacy `outline: none` guidance onto a focusable control without a visible replacement focus indicator.
- **Sources:** [`base.css`](../../theme/src/freelance-persona/styles/base.css), [`_mobile-nav.css`](../../theme/src/freelance-persona/styles/_mobile-nav.css).

## Expressive Code

### Copy-button internals assume the native box

- **Problem:** Resizing the button or icon layer breaks Expressive Code's mask geometry and copied-state feedback. Overriding opacity also breaks EC's hover-reveal behavior.
- **Current rule:** Leave the native `2.5rem` layout box and internals intact. The theme's visual de-emphasis is `transform: scale(0.55)` with `transform-origin: top right`, scoped to `@media (hover: none)` only. Do not apply it to hover-capable desktop layouts, where EC uses a narrower hover-revealed button and the fluid root can shrink it further. Recheck touch and desktop behavior after EC updates.
- **Sources:** [`_code-blocks.css`](../../theme/src/freelance-persona/styles/_code-blocks.css), [`integration.ts`](../../theme/src/freelance-persona/integration.ts).

### EC theme selectors and layer placement are deliberately constrained

- **Problem:** EC's `themeCssSelector` accepts plain selectors, not `@media`; it wraps the selector internally. EC also switches on the OS media query, which can override a user-forced light theme on a dark OS.
- **Current rule:** Return plain `:has(.theme-state-dark:checked)` from the integration—do not prepend `:root` or `&`. Keep `_code-blocks.css` unlayered and retain the documented `:root:root` specificity compensation. The OS-dark/forced-light reset is custom compatibility code with a maintenance cost; remove it only when EC's theme switching follows the page chooser natively.
- **Sources:** [`integration.ts`](../../theme/src/freelance-persona/integration.ts), [`main.css`](../../theme/src/freelance-persona/styles/main.css), [`_code-blocks.css`](../../theme/src/freelance-persona/styles/_code-blocks.css).

## Monorepo, package resolution, and dependency drift

### Workspace aliases serve different boundaries

- **Problem:** Treating every `tsconfig.json` as identical breaks root tooling, consumer asset imports, and symlinked monorepo resolution. The legacy requirement that all configs contain `@/*` is not current.
- **Current rule:** Root aliases are `@theme/*` and `@starter/*`; the theme and starter each own their own mappings. The starter keeps `@/*` and `@content/*` for consumer source/content, plus relative-first `@freelance-persona/*` and package-subpath fallbacks ending at `node_modules/astro-freelance-persona_theme/…`. The integration separately aliases the consumer config to a virtual module and resolves theme utilities/components from the package source. Use aliases at cross-package/consumer boundaries; ordinary sibling relative imports remain normal.
- **Sources:** [root `tsconfig.json`](../../tsconfig.json), [theme `tsconfig.json`](../../theme/tsconfig.json), [starter `tsconfig.json`](../../theme/starter/tsconfig.json), [`integration.ts`](../../theme/src/freelance-persona/integration.ts), [`virtualConfig.ts`](../../theme/src/freelance-persona/plugins/virtualConfig.ts).

### Generated workspace state is not source, and setup is destructive

- **Problem:** Running installs/builds/servers inside `theme/` or `theme/starter/` creates package-local artifacts that can be copied into the playground. Resetting the playground as a first response to schema/type errors can destroy user work and kill active ports.
- **Current rule:** Make durable edits in canonical source and run repository commands from the root. Never install, build, dev, or preview inside the two package directories. Do not rerun `bun run playground:setup` without explicit approval; it recreates `playground/` and kills ports 4321/4322.
- **Sources:** [AGENTS.md](../../AGENTS.md), [CONTEXT.md](../../CONTEXT.md), [theme contract](../../theme/CONTEXT.md), [starter contract](../../theme/starter/CONTEXT.md).

### A green theme build does not prove the consumer resolved the new package

- **Problem:** An install can replace a local link with a copied store package, a lockfile can retain an old range, and a downstream site can carry copied templates with removed utility classes. Theme changes then appear missing even though the canonical demo is green.
- **Current rule:** Verify the resolved package path and version before debugging "unchanged" behavior. `theme/starter/` is now a root workspace; the legacy claim that it is not a workspace is superseded. Keep its theme dependency range aligned with `theme/package.json` and refresh the lockfile through the normal dependency workflow—do not blindly purge package directories. Downstream sites receive published releases/tags or an explicitly approved local link; their custom content and installs remain outside this repository. After breaking template changes, compare copied downstream pages with the starter while preserving user content.
- **Sources:** [root `package.json`](../../package.json), [theme `package.json`](../../theme/package.json), [starter `package.json`](../../theme/starter/package.json), [`bun.lock`](../../bun.lock), [CONTEXT.md: downstream boundary](../../CONTEXT.md#external-and-downstream-boundary).

### `astro-icon` drift can fake visual regressions

- **Problem:** `astro-icon` 1.2.x moved SVG sprite `viewBox` emission to `<symbol>`, so icon output can differ visually from 1.1.x baselines even when theme markup is unchanged.
- **Current rule:** Check the resolved version before re-recording icon-related visuals. The current snapshot shows the drift to watch: root declares `^1.2.0` and the lock resolves `1.2.0`, while theme and starter still declare `^1.1.5`. Ranges are not proof of the installed version. Pin comparison workspaces to the repository lock/resolution rather than allowing a fresh install to choose a different icon emitter.
- **Sources:** [root `package.json`](../../package.json), [theme `package.json`](../../theme/package.json), [starter `package.json`](../../theme/starter/package.json), [`bun.lock`](../../bun.lock).

### Playwright version drift can outrun the intentionally shared browser cache

- **Problem:** The repository intentionally prefers a host/user-wide Playwright browser cache over per-theme or per-site browser dependencies. After an install or lock refresh, the project's resolved Playwright can require a revision absent from that shared cache. The failure is `Executable doesn't exist`; the config's preflight only checks that the cache directory is non-empty, not that the required revision exists.
- **Current rule:** Keep the shared-cache model. Check the resolved `@playwright/test`/`playwright` version and run the version-matched project install `bun run playwright:install`, which uses the playground's project-resolved CLI. Starter test scripts also self-provision. Do not vendor browsers into the theme or starter. Avoid unscoped `bunx playwright install`, which may resolve another version and provision the wrong browser set.
- **Sources:** [root `package.json`](../../package.json), [starter `package.json`](../../theme/starter/package.json), [`playwright.config.ts`](../../theme/starter/playwright.config.ts), [`bun.lock`](../../bun.lock).

### Chromium normalizes flex alignment computed values

- **Problem:** Chromium's flow-alignment serialization can report `flow-start` for a declared `justify-content: flex-start` (and `flow-end` for `flex-end`), while Firefox may report the physical keyword. Exact-string `toHaveCSS('justify-content', 'flex-start')` assertions then fail even though the layout is equivalent.
- **Current rule:** Assert semantic equivalents (`flex-start | flow-start | start`, `flex-end | flow-end | end`) or inspect geometry. Do not pin one browser engine's computed-value serialization in cross-browser tests.
- **Sources:** [`hero-config.spec.ts`](../../theme/starter/testing/tests/hero-config.spec.ts), [WPT flow-start/end serialization](https://github.com/web-platform-tests/wpt/blob/master/css/css-align/flow-start-and-end-serialization.html), [MDN: `justify-content`](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/Properties/justify-content).

### Declared peer support is not the same as repository validation

- **Problem:** The package peers on Astro `^6.0.0 || ^7.0.0`, while repository validation overrides Astro to the 7.4 line. Using a newer Astro-only API can silently narrow support. UnoCSS, its Astro integration, and Wind4 can also change reset/layer output if their versions drift apart.
- **Current rule:** Check `theme/package.json` before using version-specific integration APIs, and do not describe Astro 6 as tested merely because it is a peer. Keep the UnoCSS package trio aligned. Dependency updates affecting Astro, Uno/Wind4, Lightning CSS, Expressive Code, Sharp, or MathJax are explicitly visual-test watchpoints in Renovate.
- **Sources:** [theme `package.json`](../../theme/package.json), [root `package.json`](../../package.json), [`renovate.json`](../../renovate.json).

## Build output and hosting

### Post-process the final Astro output, not an intermediate pass

- **Problem:** Astro 7 can invoke Vite build hooks for `dist/.prerender` and the final `dist`. Files written during the intermediate pass can be dropped by the merge. A compressor can also log success while writing uncompressed bytes under a compressed extension.
- **Current rule:** The theme does not precompress assets; prefer host/CDN dynamic compression when available. If a host requires static `.br`/`.zst` files, post-process only the final configured output directory and verify both presence and decodability. `mathjaxFontsPlugin.ts` is the in-repo pattern: it compares the hook's `dir` with the resolved final `outDir` and skips intermediate passes. For `vite-plugin-compression` 0.5 specifically, `algorithm` is used as a Node `zlib` function name (`gzip`, `brotliCompress`, or `zstdCompress` where the runtime provides it), not `'brotli'`/`'zstd'`; unchanged compressed size is a red flag. Revalidate external plugin behavior when its version changes.
- **Sources:** [`mathjaxFontsPlugin.ts`](../../theme/src/freelance-persona/plugins/mathjaxFontsPlugin.ts), [`integration.ts`](../../theme/src/freelance-persona/integration.ts), [vite-plugin-compression 0.5 source](https://github.com/vbenjs/vite-plugin-compression/blob/v0.5.0/packages/core/src/index.ts), [SECURITY.md: host responsibilities](../../SECURITY.md#your-hosts-part).

### Published-package font resolution must survive hoisting

- **Problem:** A hard-coded `theme/node_modules/mathjax-full/…` path works in the workspace but fails when a consumer install hoists the dependency. The build then emits font URLs without shipping the files, causing fallback fonts and clipped math metrics.
- **Current rule:** Resolve dependency data through Node's normal resolution walk from the theme module (`createRequire(import.meta.url)`), not from an assumed physical package layout. Keep the final-output guard and the base-aware, no-double-slash `fontURL` together; fixing only one side still produces missing or misaddressed fonts.
- **Sources:** [`mathjaxFontsPlugin.ts`](../../theme/src/freelance-persona/plugins/mathjaxFontsPlugin.ts), [`integration.ts`](../../theme/src/freelance-persona/integration.ts), [math and chemistry](../features/math-and-chemistry.md).

### Static output cannot emit host-only security headers

- **Problem:** The theme ships a CSP meta tag, but headers such as HSTS, `frame-ancestors`, and reporting directives cannot be emitted by a static build.
- **Current rule:** Treat [SECURITY.md](../../SECURITY.md) as the canonical trust model and host checklist. Do not duplicate its policy here or assume a green static build verifies response headers. Raw author HTML is trusted but remains subject to CSP; adding external scripts, styles, images, or captcha widgets requires deliberate `cspExtra` entries and a security review.
- **Sources:** [SECURITY.md](../../SECURITY.md), [`integration.ts`](../../theme/src/freelance-persona/integration.ts).

### Astro source files carry their own SPDX headers

- **Problem:** Astro treats `.astro.license` sidecars as unsupported source files.
- **Current rule:** Put SPDX comments directly in the `.astro` frontmatter. Package-metadata sidecars such as `package.json.license` are a separate concern.
- **Sources:** [`BaseLayout.astro`](../../theme/src/freelance-persona/layouts/BaseLayout.astro), [`BlogPost.astro`](../../theme/src/freelance-persona/pages/posts/BlogPost.astro).

## Legacy corrections at a glance

| Legacy claim | Current authority |
|---|---|
| `theme/starter/` is not a workspace package | Root `package.json` includes both `theme` and `theme/starter`. |
| Every `tsconfig.json` must define `@/*`; relative imports are always wrong | Root uses `@theme/*`/`@starter/*`; package configs have distinct aliases, and local relative imports are normal. |
| All content images require credit and license | Frontmatter image requirements are conditional; `<Figure>` requires `img_alt`, while attribution is optional. |
| CSP always blocks style attributes when hashes exist | The integration explicitly allows style attributes through `style-src-attr`. |
| Object-form CSP style resources are unsupported | Supported on Astro ≥7.1; retain compatibility care for the Astro 6 peer range. |
| Expressive Code copy buttons use `scale(0.5)` everywhere | Current visual scale is `0.55` under `@media (hover: none)` only. |
| Tests must run from inside `theme/starter/` | Root scripts are the repository workflow; package-local execution is not canonical. |
| A named downstream site needs a manual symlink ritual | Downstream sites are outside this repo; verify the resolved package generically instead. |
