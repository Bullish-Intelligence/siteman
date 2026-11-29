---
title: "Theming"
fragment: content
weight: 40
description: "The fallback theme, the live demo's Syna theme, and how to choose a theme."
summary: "Choose the built-in fallback theme or add a Hugo theme to your site."
---

## The fallback theme

A new site works with no theme setup. `siteman-init` copies the
`siteman-default` theme to `.siteman/themes/` and selects it:

```toml
theme = ["siteman-default"]
```

The theme has a small stylesheet with light and dark colors. It also has a
header with a main menu, tag links on posts, a footer, and a 404 page. It uses
no scripts and loads nothing from other sites.

Set these values to adjust it:

- `[params] description` is the default meta description.
- `[params] footer` is the footer text, in Markdown.
- `[[menus.main]]` entries make the header menu. Without them, the menu lists
  the top-level sections.

## Use a real theme

List the theme before `siteman-default`:

```toml
theme = ["github.com/theme-author/theme-name", "siteman-default"]
```

The next `siteman-serve` or `siteman-build` fetches the theme. The default theme
still fills any template that your theme does not have.

## Layout order

Three layers work together. The first one wins:

1. `.siteman/layouts/` holds your project overrides.
2. Your theme.
3. `siteman-default`.

To change one template, copy it into `.siteman/layouts/` and edit the copy.

## The live demo theme

This demo uses Syna, pinned in `.siteman/go.mod`. Syna predates current Hugo APIs, so
`.siteman/syna-compat/layouts/` provides the compatibility overrides for this site.
New sites still start with `siteman-default`.

Syna builds pages from fragments. Add `fragment: content` to a single page's
front matter. For the home page and each section, put a headless `index.md` and
its fragments in that section's `_index/` directory. The demo shows this in
`.siteman/content/_index/`, `.siteman/content/docs/_index/`, and `.siteman/content/posts/_index/`.

## Work offline

Run `siteman-hugo mod vendor` to copy the themes into `.siteman/_vendor/`. Commit that folder.
siteman then builds without network access.

## Tested themes

The repository has a test that builds one site with PaperMod, hugo-coder, Syna,
and terminal. It also checks that a file in `.siteman/layouts/` beats each theme.
