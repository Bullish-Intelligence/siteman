---
title: "Config, themes, and slots"
description: "How extensions layer Hugo config, add themes, and fill template slots."
weight: 30
---

## Config layering

`siteman-hugo`, `siteman-build`, and the other commands pass one `--config`
value to Hugo: a comma list. The extension files come first, in extension-name
order. `.siteman/hugo.toml` comes last:

```text
--config /nix/store/...-alpha.toml,/nix/store/...-beta.toml,/path/to/repo/.siteman/hugo.toml
```

Hugo merges a comma list in order, and a later file wins. Maps merge key by
key. A scalar or a list in a later file replaces the earlier value. So:

1. `.siteman/hugo.toml` (the site) wins over every extension.
2. A later extension (by name) wins over an earlier one.
3. A key that only an extension sets stays in effect.

## Themes

`siteman-init` copies each extension theme into `.siteman/themes/<theme>/`.
It never overwrites a file, so your edits survive. When `siteman-init` writes
`.siteman/hugo.toml` (a new site, or `--force`), it puts the extension theme
names before `siteman-default` in the theme list:

```toml
theme = ["docs-theme", "siteman-default"]
```

This is the only time siteman edits the theme list. After that, the file is
yours, and a theme that is not in the list has no effect. To add the theme of a
new extension to an existing site, copy it from
`$SITEMAN_EXTENSIONS_DIR/themes.d/<name>/` and list it. `siteman-build`,
`siteman-serve`, and `siteman-check` warn when an extension theme is missing
from `.siteman/themes/` or from the list.

## Template slots

`siteman-default` has two empty partials. The names are stable:

| Partial | Where | Use |
| --- | --- | --- |
| `siteman/head-extra.html` | At the end of `<head>` (the end of `siteman/head.html`). | Meta tags, links, scripts. |
| `siteman/body-end.html` | Before `</body>` (in `_default/baseof.html`). | Scripts, widgets. |

Each partial gets the page context (`.`). To fill a slot, ship a file with the
same path in a theme that comes before `siteman-default`: an extension theme, or
`.siteman/layouts/partials/siteman/<name>.html` in the site. Build every URL
with `relURL` or `RelPermalink`, so a `baseURL` with a subpath works. Only one
file wins for a name. When two extension themes fill the same slot, the first
theme in the list wins, and `.siteman/layouts/` wins over both. A real theme
shows the slots only if its own templates call these partials. A theme can
call them: Hugo falls back to the empty `siteman-default` partial.
