# Magazine Blog Post Layout

Posts default to a single-column article. Setting `layout_style: "magazine"` in the post frontmatter flips the article body into a two-column reading layout on viewports ≥768px (phones and small tablets stay single-column).

> **Renamed:** this option used to be called `science`; the value spells `magazine` now.

```md
---
title: "My paper-like favourite post"
date: 2026-11-06
layout_style: "magazine"
---
```

## Column behaviour

- **Body text** runs in two columns with a hairline column rule (`column-count: 2` at ≥768px).
- **Block elements** — headings `h3`, blockquotes, tables, embedded code blocks (`pre`) — span both columns so they never split awkwardly mid-element.
- **Centered figures** (Figures with inline `margin: 1.5rem auto`) also span both columns and are capped at `max-width: 60%` of the article.
- **Full-width banner figures** (`<Figure width="full">`) always span both columns (`column-span: all`).
- **Floated figures** flow inline with their column text like everything else.

Write longer, denser posts (multi-section explainers, paper-style notes) with this; short posts read better in the default single column.
