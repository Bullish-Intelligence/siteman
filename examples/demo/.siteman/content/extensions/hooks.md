---
title: "Hooks"
description: "Hook stages, the variables a hook receives, and extension state."
weight: 20
---

## Hook stages

The scripts run the hooks of all extensions for one stage, in extension-name
order.

| Stage | Runs | On failure |
| --- | --- | --- |
| `init` | At the end of `siteman-init`, with the site complete. | `siteman-init` exits 1. |
| `pre-build` | In `siteman-build`, `siteman-serve`, and `siteman-check`, after theme sync and before Hugo. `siteman-check` runs it after its content lint. `siteman-serve` runs it once, before the server starts. | The command stops with exit 1. Hugo does not run. Later hooks do not run. |
| `post-build` | In `siteman-build` and `siteman-check`, after Hugo. | `siteman-build` exits 1. `siteman-check` sets exit 1 and skips the `check` hooks. |
| `check` | In `siteman-check`, after the link check. | `siteman-check` exits 1. Every `check` hook runs, so one run shows all problems. |
| `clean` | At the start of `siteman-clean`, before the removal. | The removal still happens. `siteman-clean` exits 1. Every `clean` hook runs. |

## Variables

A hook runs in the site root. It is an executable that exits 0 on success.
siteman exports these variables to it:

| Variable | Value |
| --- | --- |
| `SITEMAN_ROOT` | The siteman module directory (the same as for every script). |
| `SITEMAN_SITE_ROOT` | The site root. |
| `SITEMAN_PUBLISH_DIR` | The publish directory, absolute, as Hugo resolves `publishDir` from the merged config. |
| `SITEMAN_STAGE` | The stage name. |
| `SITEMAN_EXT_DIR` | The state directory of the extension: `.siteman/ext/<name>/`. siteman creates it. |
| `SITEMAN_EXT_NAME` | The extension name. |

`SITEMAN_EXTENSIONS_DIR` and the `siteman-*` commands are also available. A
hook can call `siteman-hugo`, `siteman-root`, and `siteman-publish-dir`. Use
them. Do not re-implement the root and `publishDir` logic.

## Extension state

`.siteman/ext/<name>/` is the state directory of an extension. Keep caches,
markers, and generated data there. `siteman-init` adds `/.siteman/ext/` to
`.gitignore`. `siteman-clean` deletes the whole `.siteman/ext/` directory, so
state must be rebuildable.
