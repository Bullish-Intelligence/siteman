---
title: "How this site is built"
date: 2026-10-10
draft: false
tags: ["meta", "github-pages"]
description: "How the siteman repository builds and deploys this example site."
summary: "The demo uses the same siteman commands and GitHub Pages workflow as a consumer site."
---

This site lives in `examples/demo` in the siteman repository. It uses siteman
like any other project does.

The folder has a `devenv.yaml` that imports the module. It has a `.siteman/content/`
folder with these pages. It also has a `.siteman/config/_default/hugo.toml` file with the
title, the menu, the docs layout, and the colours. Hugo merges that file over `.siteman/hugo.toml`, so
`siteman-init --force` does not remove the demo settings.

A GitHub Actions workflow builds the site on each push to `main`. It runs
`siteman-init`, then `siteman-check`, then `siteman-build` with the base URL from
GitHub. At last it deploys `.siteman/public/` to GitHub Pages.

Read how to [deploy your own site]({{< relref "guides/deploy.md" >}}).
