---
fragment: content
weight: 20
title: A small module around Hugo.
sidebar:
  title: The idea
  content: Keep Markdown and site configuration in your repository. Let the module manage the build setup.
---

Import siteman into a devenv project. It provides a pinned Hugo version and
commands to create pages, preview the site, build it, and check its links.

The Hugo setup lives in a hidden `.siteman/` directory. Your repository keeps
the content and configuration that you choose to commit.
