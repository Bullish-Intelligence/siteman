---
title: "Check the site"
description: "Lint the content, build the site, and find broken links with siteman-check."
weight: 30
---

`siteman-check` builds the site and validates it in one run:

```bash
siteman-check
```

It runs every check, reports all problems, and then exits with a non-zero
status when any check failed.

## The checks

- **Markdown lint** of `.siteman/content/` with
  [`markdownlint-cli2`](https://github.com/DavidAnson/markdownlint-cli2). The
  config is `.siteman/markdownlint.yaml`.
- **Prose lint** of `.siteman/content/` with [`vale`](https://vale.sh). The
  config is `.siteman/vale.ini`. It uses the built-in style of vale, so it runs
  offline and needs no `vale sync`. To enable richer rules, add packages and
  styles under `.siteman/styles/`.
- **Broken links** in the rendered `.siteman/public/` with
  [`htmltest`](https://github.com/wjdp/htmltest). The config is
  `.siteman/htmltest.yml`. It checks internal links only. Set
  `CheckExternal: true` to check external URLs too.
- **Deploy workflow** checks with `actionlint`. They confirm the artifact path
  and the required workflow settings, and warn when `devenv.lock` is not
  tracked. These checks run offline.

## The config files

`siteman-init` creates the three config files. They are yours to edit. siteman
never overwrites them. Run `siteman-check` in your dev loop or in CI to catch
dead links, format drift, and prose slips.
