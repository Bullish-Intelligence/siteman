---
title: "Why siteman"
date: 2026-10-01
draft: false
tags: ["intro", "devenv"]
description: "Why siteman keeps the Hugo setup out of your repository."
summary: "siteman moves Hugo setup into a devenv module and keeps site content in your repository."
---

A Hugo site needs a lot of setup: a config, a theme, a pinned Hugo version, and
a few helper scripts. That setup clutters a repository.

siteman moves it into a devenv module. You import the module and get:

- a pinned Hugo (extended), plus `go`, `git`, `htmltest`, `markdownlint-cli2`,
  `vale`, and `actionlint`;
- the `siteman-*` commands;
- a hidden `.siteman/` folder for the Hugo setup.

Keep the whole site in `.siteman/`. Track its source files and configuration.

Files are the source of truth. Only the scripts do things. Read the
[quickstart]({{< relref "getting-started/quickstart.md" >}}) to try it.
