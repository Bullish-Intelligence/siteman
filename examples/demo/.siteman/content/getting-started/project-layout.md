---
title: "Project layout"
description: "Where each file of a siteman site lives, and what to track in Git."
weight: 20
---

All of a site lives in a hidden `.siteman/` directory at the repository root.
siteman finds the site root by looking for the nearest parent folder that
contains `.siteman/`.

## The files

```text
my-site/
├── devenv.yaml           # imports siteman
└── .siteman/             # the whole site (hidden)
    ├── content/          # authored Markdown
    ├── static/           # files copied to the output
    ├── assets/           # Hugo assets
    ├── public/           # build output (gitignored)
    ├── config/           # optional Hugo configuration directory
    ├── go.mod            # remote theme modules, when used
    ├── go.sum            # remote theme checksums, when used
    ├── _vendor/          # optional committed theme snapshot
    ├── hugo.toml         # the config you edit
    ├── layouts/          # your project overrides (empty by default)
    ├── themes/
    │   └── siteman-default/  # shipped fallback theme
    ├── archetypes/
    ├── ext/              # extension state, one directory per extension (gitignored)
    ├── styles/           # vale styles and vocabulary (empty by default)
    ├── htmltest.yml      # siteman-check: broken-link config
    ├── markdownlint.yaml # siteman-check: markdown-lint config
    └── vale.ini          # siteman-check: prose-lint config
```

## What to track

Track the `.siteman/` source files, the configuration, and the dependency pins.
Ignore only build output, caches, and extension state.

## Paths

All relative Hugo paths resolve from `.siteman/`. For example,
`publishDir = "out/site"` writes to `.siteman/out/site/`. Extension hooks still
run from the repository root.

The hidden layout is the only supported layout. An existing site must move its
content, assets, static files, config directory, module pins, and vendored
themes under `.siteman/`. Set the Hugo directory paths relative to `.siteman/`.
