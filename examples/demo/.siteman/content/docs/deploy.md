---
title: "Deploy to GitHub Pages"
fragment: content
weight: 30
description: "Generate a GitHub Pages workflow with siteman-init and publish your site."
summary: "Create the GitHub Pages workflow and publish the site from your repository."
---

## Generate the workflow

Run this command in your site:

```bash
siteman-init --deploy=github-pages
```

It writes `.github/workflows/siteman-deploy-github-pages.yml`. Commit that file.

## Turn on GitHub Pages

In your repository, open **Settings**, then **Pages**. Under **Build and
deployment**, set **Source** to **GitHub Actions**.

## What the workflow does

On each push to `main`, and on manual dispatch, the workflow:

1. Checks out the repository.
2. Installs Nix and devenv.
3. Runs `actions/configure-pages` to get the correct base URL.
4. Runs `siteman-build --baseURL` with that URL.
5. Uploads `.siteman/public/` as the Pages artifact, hidden files included.
6. Deploys the artifact with `actions/deploy-pages`.

The base URL comes from GitHub. A project page at `/siteman/` and a custom domain
both work without a config change.

## Keep it up to date

The first line of the workflow is a `siteman-managed` marker. When you run the
command again, siteman acts like this:

- If the file matches the template, it reports that the file is current.
- If the file differs, it keeps your file and writes the template to a
  `.siteman-new` file next to it.
- If you add `--force`, it restores the template.
- If you remove the marker, siteman leaves the file alone for good.

## Notes

- Commit `devenv.lock`, so the runner uses the same tool versions as you.
- Do not add `CNAME` or `.nojekyll` files. Set a custom domain in the GitHub Pages
  settings.
- `siteman-check` validates the workflow with `actionlint`.

This site uses the same workflow, adapted to build the `examples/demo` folder.
