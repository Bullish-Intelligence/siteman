---
title: "Theming"
description: "The siteman-default theme: colours, docs layout, home hero, cards, and how to use another theme."
summary: "Tune the built-in theme, or add a Hugo theme to your site."
weight: 20
---

## The fallback theme

A new site works with no theme setup. `siteman-init` copies the
`siteman-default` theme to `.siteman/themes/` and selects it:

```toml
theme = ["siteman-default"]
```

The theme has:

- A header with the site title and a main menu.
- Tag lists on posts, and pages for tags and other taxonomy terms.
- A footer and a 404 page.
- Meta tags in the page head: description, canonical URL, and Open Graph tags.
- A light and a dark colour scheme. The browser setting selects the scheme.
- Colour tokens that site params can change.
- An optional docs layout, an optional home hero, and the `cards` shortcode.

It uses no scripts and loads nothing from other sites. Every new feature is
opt-in. A site that sets no feature param renders as before. All URLs in the
theme work with a `baseURL` that has a subpath.

Set these values to adjust it:

- `[params] description` is the default meta description.
- `[params] footer` is the footer text, in Markdown.
- `[[menus.main]]` entries make the header menu. Without them, the menu lists
  the top-level sections.

This site is the example. It uses the docs layout, a brand palette, a hero, and
cards. Its settings are in `.siteman/config/_default/hugo.toml` in the siteman
repository.

## Change the colours

The stylesheet reads its colours from tokens. Each token is a CSS custom
property. The tokens live in `assets/css/siteman-tokens.css` in the theme. The
file has the light values, and a dark block under `prefers-color-scheme`.

| Token | Use |
| --- | --- |
| `--bg` | Page background. |
| `--fg` | Body text. |
| `--muted` | Secondary text, such as dates and captions. |
| `--accent` | Links and highlights. |
| `--border` | Lines and rules. |
| `--code-bg` | Background of code blocks and inline code. |
| `--tag-bg` | Background of tag chips. |
| `--accent-contrast` | Text on an `--accent` background, such as a primary button. |
| `--surface` | Background of panels, such as the sidebar and cards. |
| `--code-comment` | Code comments. |
| `--code-keyword` | Code keywords. |
| `--code-string` | Code strings. |
| `--code-function` | Code function names. |
| `--code-number` | Code numbers. |

To change a colour, set a param in `.siteman/hugo.toml`. Use the `light` table
and the `dark` table:

```toml
[params.siteman.colors.light]
  accent = "#b8420f"

[params.siteman.colors.dark]
  accent = "#ff9a6b"
```

The allowed keys are `bg`, `fg`, `muted`, `accent`, `border`, `code_bg`,
`tag_bg`, `accent_contrast`, `surface`, `code_comment`, `code_keyword`,
`code_string`, `code_function`, and `code_number`. The theme ignores unknown
keys. It emits one `<style>` block after its stylesheets and before the
`siteman/head-extra.html` slot. A key that you leave out keeps its default.
A `light` value applies only when the browser does not ask for dark mode. Set
the `dark` table to change the dark scheme. Pick an accent with enough contrast
against the background in both schemes.

To replace all the tokens, shadow the token file. Copy
`.siteman/themes/siteman-default/assets/css/siteman-tokens.css` to
`.siteman/assets/css/siteman-tokens.css` and edit the copy. A site file wins
over the theme file.

The token file is new since v0.2.2. A site that holds an older copy of
the theme has no `siteman-tokens.css`, and the colour params have no effect.
Update the shipped theme first. See [Update the shipped theme](#update-the-shipped-theme).

## Docs layout

Set `layout = "docs"` to get a documentation site. The default is `"simple"`.

```toml
[params.siteman]
  layout = "docs"

[markup.tableOfContents]
  startLevel = 2
  endLevel = 3
```

The docs layout has:

- A wide page.
- A left sidebar. It lists the sections ordered by `weight`, then a group of the
  root pages.
- An article header with an eyebrow and the page description.
- A right "on this page" table of contents. On a narrow screen it is a
  collapsible block.
- Anchor links on headings.

The site must set `[markup.tableOfContents]` as shown. The table of contents
reads the heading levels from it.

| Param | Default | Meaning |
| --- | --- | --- |
| `layout` | `"simple"` | `"simple"` or `"docs"`. |
| `root_title` | `"Pages"` | Title of the group of root pages in the sidebar. |
| `sidebar_home` | `"Home"` | Label of the home link in the sidebar. |
| `docs_label` | `"Documentation"` | Eyebrow text above the article title. |
| `anchors` | on in the docs layout, off otherwise | `true` adds anchor links to headings. |

All params sit under `[params.siteman]`. Pages order by `weight`, so give each
page and section a `weight` in its front matter.

## Home hero

Add a hero block to the home page with `[params.siteman.hero]`:

```toml
[params.siteman.hero]
  eyebrow = "Static sites"
  title   = "My project"
  lede    = "One sentence that says what the project does."

  [[params.siteman.hero.actions]]
    text  = "Get started"
    href  = "quickstart/"
    style = "primary"

  [[params.siteman.hero.actions]]
    text  = "Source"
    href  = "https://github.com/example/project"
    style = "secondary"
```

`title` defaults to the site title. `style` is `"primary"` or `"secondary"`.
A site with no hero table has no hero.

## Cards

The shortcodes `cards` and `card` build a grid of linked cards. A `card` takes
the params `title` and `href`. Its body is Markdown.

```text
{{</* cards */>}}
{{</* card title="Quickstart" href="quickstart/" */>}}
Set up the tool.
{{</* /card */>}}
{{</* /cards */>}}
```

## Use a real theme

List the theme before `siteman-default`:

```toml
theme = ["github.com/theme-author/theme-name", "siteman-default"]
```

The next `siteman-serve` or `siteman-build` fetches the theme. The default theme
still fills any template that your theme does not have. Hugo fetches themes as
modules through the Go proxy. The first fetch needs network access.

## Layout order

Three layers work together. The first one wins:

1. `.siteman/layouts/` holds your project overrides.
2. Your theme.
3. `siteman-default`.

To change one template, copy it into `.siteman/layouts/` and edit the copy.

## Update the shipped theme

`siteman-init` copies `siteman-default` into `.siteman/themes/siteman-default/`.
It copies only files that are missing, so it never overwrites your edits. A new
run of `siteman-init` does not bring theme updates into an existing site.
`--force` does not change this. It refreshes only `hugo.toml`.

To get a newer `siteman-default`, copy your own edits out of the directory.
Then delete the theme directory and run init again:

```bash
rm -r .siteman/themes/siteman-default
siteman-init --force
```

To keep edits across updates, put them in `.siteman/layouts/` instead.

## Work offline

Run `siteman-hugo mod vendor` to copy the themes into `.siteman/_vendor/`.
Commit that folder. siteman then builds without network access. A site that
uses only `siteman-default` needs no modules and no `go.mod`.

## Tested themes

The repository has a test that builds one site with PaperMod, hugo-coder, Syna,
and terminal. It also checks that a file in `.siteman/layouts/` beats each theme.
