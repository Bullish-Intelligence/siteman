---
title: "Customizing the site"
description: "Change the layout, the colors, and the home page."
weight: 3
---

## The layout

Open `.siteman/hugo.toml`. The `[params.siteman]` table sets `layout = "docs"`.
Set `layout = "simple"` for a plain blog layout.

## The colors

Uncomment the `[params.siteman.colors.light]` and `[params.siteman.colors.dark]`
examples in `.siteman/hugo.toml`. Then change the values.

## The home page hero

Uncomment the `[params.siteman.hero]` example in `.siteman/hugo.toml`. The hero shows a title,
a short text, and buttons above the content of the home page.
