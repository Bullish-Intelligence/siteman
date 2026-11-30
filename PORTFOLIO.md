A static site should not add build tools and theme setup to your repository. siteman is a devenv module. You import it and get a pinned Hugo, a set of `siteman-*` commands, and one hidden `.siteman/` folder that holds the whole site. You write Markdown, and siteman builds it.

## Highlights

- `siteman-init` creates a working site with a docs layout, a sidebar, a table of contents, and starter pages, so the first build needs no setup.
- The fallback theme `siteman-default` has light and dark colour schemes, a home hero, and cards, and you change its colours with a few settings.
- `siteman-check` builds the site, lints the content, checks links, and validates the deploy config before you publish.
- `siteman-init --deploy=github-pages` writes the workflow and configures GitHub Pages.
- Extensions add hooks, Hugo config, and theme parts without a fork, and a site with no extension behaves as before.

## Who it is for

siteman suits developers who already use devenv and want a documentation site or a small blog that lives with their code. The live site is the example: siteman builds it.
