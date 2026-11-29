---
title: "Getting started"
description: "Preview the site, write a page, and build the site."
weight: 1
---

## Preview the site

Run `siteman-serve`. The command starts a local server and reloads the page when you edit a file.

## Add a page

Run `siteman-new docs/my-page`. The command creates `.siteman/content/docs/my-page.md`
from the archetype. Set `draft: false` and a `weight` in the front matter.

## Build the site

Run `siteman-build`. The command writes the site to `.siteman/public/`.
Run `siteman-check` to lint the content and test the links.
