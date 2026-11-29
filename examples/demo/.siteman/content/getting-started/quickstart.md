---
title: "Quickstart"
description: "Add siteman to a devenv repo and run your first build."
summary: "Import the module, create a site, and preview your first Markdown page."
weight: 10
---

## Import the module

Add siteman to `devenv.yaml` in your repo:

```yaml
inputs:
  nixpkgs:
    url: github:cachix/devenv-nixpkgs/rolling
  siteman:
    url: github:Bullish-Intelligence/siteman?ref=refs/tags/v0.3.0
    flake: false
imports:
  - siteman/module
```

## Create the site

Enter the shell. It puts a pinned Hugo and the `siteman-*` commands on your
`PATH`.

```bash
devenv shell
siteman-init
```

`siteman-init` creates `.siteman/`, a `.siteman/content/posts/` folder with one example
post, and `.gitignore` entries for build output.

## Write and preview

Create a post, then start the live-reload server:

```bash
siteman-new posts/my-first-post
siteman-serve
```

New posts start as drafts. `siteman-serve` shows drafts and future-dated posts.
Set `draft: false` in the front matter to publish a post.

## Build and check

```bash
siteman-build
siteman-check
```

`siteman-build` writes the site to `.siteman/public/`. `siteman-check` lints the content,
builds the site, and checks the links.

## What the repo looks like

```text
my-site/
├── devenv.yaml
└── .siteman/
    ├── hugo.toml
    ├── content/
    ├── static/
    ├── assets/
    └── public/        (build output, ignored by Git)
```

Next, read the [project layout]({{< relref "project-layout.md" >}}) and the
[command reference]({{< relref "reference/commands.md" >}}).
