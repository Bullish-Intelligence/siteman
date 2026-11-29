---
title: "siteman"
description: "siteman is a devenv module that builds a Hugo site from plain files."
---

siteman is a **devenv module**. Import it into a devenv repo. You get a pinned
Hugo, a set of `siteman-*` commands, and a hidden `.siteman/` directory that
holds the whole site, including content, assets, config, and build output.

This site is the live example. siteman builds it with the `siteman-default`
theme and its docs layout. A workflow in the siteman repository deploys it to
GitHub Pages.

## Start with a task

{{< cards >}}
{{< card title="Run your first build" href="getting-started/quickstart/" >}}
Import the module, create a site, and preview your first page.
{{< /card >}}
{{< card title="Deploy to GitHub Pages" href="guides/deploy/" >}}
Generate the workflow and publish the site from your repository.
{{< /card >}}
{{< card title="Choose and tune a theme" href="guides/theming/" >}}
Change the colours, turn on the docs layout, and add a home hero.
{{< /card >}}
{{< card title="Look up a command" href="reference/commands/" >}}
Find the options and the checks of every siteman command.
{{< /card >}}
{{< card title="Extend a site" href="extensions/" >}}
Add hooks, Hugo config, and theme components without a fork.
{{< /card >}}
{{< /cards >}}
