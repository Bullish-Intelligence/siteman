---
title: "Commands"
description: "Reference for every siteman command."
summary: "Use the siteman commands to create, preview, build, and check your site."
weight: 10
---

Run every command from inside the site. siteman finds the site root by looking
for the nearest parent folder that contains `.siteman/`.

| Command               | What it does                                                    |
| --------------------- | --------------------------------------------------------------- |
| `siteman-init`        | Create `.siteman/`, example content, and `.gitignore` entries.  |
| `siteman-new`         | Create a content file from an archetype.                        |
| `siteman-serve`       | Start the live-reload server.                                   |
| `siteman-build`       | Build the site into `.siteman/public/`.                         |
| `siteman-sync`        | Fetch the theme modules that the config lists.                  |
| `siteman-clean`       | Delete build output and caches.                                 |
| `siteman-check`       | Lint the content, build the site, and check links.              |
| `siteman-hugo`        | Run Hugo the siteman way. All arguments pass through to `hugo`. |
| `siteman-root`        | Print the site root.                                            |
| `siteman-publish-dir` | Print the publish directory, as an absolute path.               |

Every command accepts `--help` or `-h`, also outside a site.

## siteman-init

```bash
siteman-init [--force] [--deploy=github-pages]
```

Without options, `siteman-init` scaffolds a new site. It stops with an error
when `.siteman/` already exists.

- `--force` refreshes `.siteman/hugo.toml` from the template. It never
  overwrites the check configs, the theme, or your content.
- `--deploy=github-pages` writes the Pages workflow and does nothing else. See
  [Deploy to GitHub Pages]({{< relref "guides/deploy.md" >}}).

## siteman-new

```bash
siteman-new posts/my-title
```

Creates `.siteman/content/posts/my-title.md` from the default archetype. The command adds
the `.md` extension for you. The new page is a draft.

## siteman-serve

```bash
siteman-serve [hugo server options]
```

Runs `hugo server` with `--buildDrafts` and `--buildFuture`. Extra options pass
through to Hugo.

## siteman-build

```bash
siteman-build [hugo options]
```

Syncs themes, then runs `hugo --gc --minify` into `.siteman/public/`. Extra options pass
through to Hugo. For example, `siteman-build --baseURL https://example.com/`
sets the base URL for one build.

## siteman-sync

```bash
siteman-sync
```

Fetches the theme modules that `.siteman/hugo.toml` lists. It does nothing for
the built-in theme. It also does nothing when the site has a `.siteman/_vendor/` folder.
`siteman-serve` and `siteman-build` run it for you.

## siteman-clean

```bash
siteman-clean
```

Deletes `.siteman/public/`, `.siteman/resources/`, `.siteman/.cache/`,
`.siteman/ext/`, and `.siteman/.hugo_build.lock`. It keeps your config and
content.

## siteman-check

```bash
siteman-check
```

Runs these checks, and reports every problem before it exits:

1. `markdownlint-cli2` on `.siteman/content/`.
2. `vale` on `.siteman/content/`.
3. A full build into `.siteman/public/`.
4. `htmltest` on `.siteman/public/`, for internal links.
5. The deploy workflow checks, when a siteman deploy workflow exists.

The command exits with a non-zero status when any check fails. See
[Check the site]({{< relref "guides/check-the-site.md" >}}).

## Other commands

- `siteman-hugo` runs Hugo with the site config. It passes all arguments to
  `hugo`.
- `siteman-root` prints the site root.
- `siteman-publish-dir` prints the publish directory as an absolute path.
