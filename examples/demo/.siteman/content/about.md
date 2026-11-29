---
title: "About siteman"
description: "Why siteman keeps a Hugo site's setup small and its content in plain files."
weight: 10
---

## Keep the whole site in one directory

siteman adds a pinned Hugo and site commands to a devenv project. Your content
stays in your repository.

Import siteman into a devenv project. It provides a pinned Hugo version and
commands to create pages, preview the site, build it, and check its links.

The Hugo setup lives in a hidden `.siteman/` directory. Track its content and
configuration in your repository.

## What you get

The module handles the repeated setup around a Hugo site.

- **Pinned Hugo.** Build against the Hugo version that the module manages.
- **Plain files.** Write Markdown and keep your site's configuration in your
  repository.
- **Site commands.** Create pages, preview, build, sync themes, clean, and
  check.

## Try it in your project

Read the [quickstart]({{< relref "getting-started/quickstart.md" >}}) to set up
a site. Explore the [commands]({{< relref "reference/commands.md" >}}) to see
what each one does. The source is on
[GitHub](https://github.com/Bullish-Design/siteman).
