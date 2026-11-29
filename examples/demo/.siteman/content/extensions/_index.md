---
title: "Extensions"
description: "Add hooks, Hugo config, and theme components to a site without a fork."
weight: 40
---

siteman is a general Hugo base. An extension adds behaviour to a site without a
fork. An extension is a named entry in the devenv option `siteman.extensions`.

A site with no extension behaves exactly as without this feature. The scripts
export no extension variable and run no hook.

The site files stay the source of truth. An extension adds hooks, Hugo config,
theme components, and `.gitignore` lines. It does not own the site config.

- [Declare an extension]({{< relref "extensions/declare.md" >}}) shows the
  options.
- [Hooks]({{< relref "extensions/hooks.md" >}}) lists the stages and variables.
- [Config, themes, and slots]({{< relref "extensions/config-and-themes.md" >}})
  explains how an extension changes the site.

The extension contract needs Hugo extended 0.158 or newer.
