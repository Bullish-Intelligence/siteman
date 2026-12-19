# Changelog

## v0.4.1 — 2026-12-18

- Exit 2 for a fault. Before, these cases exited 1: outside a site, Hugo missing, too old, or not extended, a config that Hugo cannot read, a failed theme sync, a failed build, a failed GitHub Pages setup, `siteman-init` on an existing site, and a failing hook outside `siteman-check`.
- Keep exit 1 for a finding: a lint error, a broken link, a bad deploy workflow, or a failing `check`, `pre-build`, or `post-build` hook in `siteman-check`.
- `siteman-check` exits 2 when the site does not build or when it cannot read `publishDir`.
- Update the tests, the README exit table, and `AGENTS.md`.

## v0.4.0 — 2026-12-18

- Change the usage exit code from 3 to 2. `siteman-init`, `siteman-new`, `siteman-sync`, `siteman-clean`, `siteman-check`, `siteman-root`, and `siteman-publish-dir` now exit 2 on an unknown flag or a missing argument. Exit 3 no longer exists.
- Follow the mancore exit contract (`mancore.exits`): `0` clean, `1` finding, `2` fault. siteman does not import mancore.
- Ignore `.devman/*` in Git, except `.devman/project.toml`.

## v0.3.0 — 2026-11-29

- Add color tokens to `siteman-default` in `assets/css/siteman-tokens.css`. It has light values and a dark block.
- Add the site params `[params.siteman.colors.light]` and `[params.siteman.colors.dark]`. The theme emits one `<style>` block for them, before the `siteman/head-extra.html` slot.
- Let a site shadow the token file with `.siteman/assets/css/siteman-tokens.css`.
- Add an opt-in docs layout: `params.siteman.layout = "docs"`. It has a sidebar, an article header, a table of contents, and heading anchors.
- Add the params `root_title`, `sidebar_home`, `docs_label`, and `anchors`.
- Add an opt-in home hero: `[params.siteman.hero]`.
- Add the shortcodes `cards` and `card`.
- Add `tests/test-theme.sh`. It tests the theme features offline.
- Turn the docs layout on in the `hugo.toml` that `siteman-init` writes: `[params.siteman] layout = "docs"` and `[markup.tableOfContents]` with levels 2 and 3. The colour tables and the hero stay as commented examples.
- Make `siteman-init` write starter content that shows the new theme: a home page with cards, a `docs` section with three pages, and the example post. The pages have `weight` and `description`.
- Write the starter content only when `.siteman/` does not exist. `siteman-init --force` never adds or restores a content page.
- Add `weight` and `description` to the `siteman-new` archetype.
- Hide the empty "On this page" list in the docs layout on a page with no headings.
- Move the demo site from Syna to `siteman-default`. It shows the docs layout, the hero, and the cards. The page `docs/theming/` is now `guides/theming/`.
- Change `ci` to build the demo with `siteman-default` and to assert the docs layout, hero, cards, sidebar, and anchors. It no longer links the vendored Syna snapshot.

The theme default stays `"simple"`. A site that sets no `[params.siteman]` renders as before.

### Upgrade from v0.2.2

The new template applies to NEW sites only. An existing site keeps its own
`.siteman/hugo.toml` and content, and `siteman-init --force` adds no content. To
get the docs layout, add `[params.siteman] layout = "docs"` and
`[markup.tableOfContents]` (`startLevel = 2`, `endLevel = 3`) to your
`hugo.toml`. Running `siteman-init --force` replaces `hugo.toml` with the new
template: copy your own settings out first.

An existing site holds its own copy of `siteman-default`. `siteman-init` does not
update that copy. To get the new features, run the update steps in the README
section "Updating the shipped theme". Copy your local theme edits out of the
directory first.

The old `:root` color block in `siteman-default.css` moved to
`siteman-tokens.css`. A site that edited the old copy keeps working.

## v0.2.2 — 2026-11-29

- Release to test the GitHub Pages deploy workflow. This release has no code changes.

## v0.2.1 — 2026-11-29

- Automatically enable GitHub Pages during `siteman-init --deploy=github-pages`.
- Select GitHub Actions as the Pages build source. Preserve custom domains and HTTPS settings.
- Include the GitHub CLI in consumer environments. Report setup errors with retry instructions.
- Test Pages setup offline with simulated GitHub responses.
- Explain GitHub plan restrictions when Pages setup fails for a private repository.

## v0.2.0 — 2026-11-29

- Breaking: keep each consumer site inside `.siteman/`, including content,
  assets, Hugo configuration, theme modules, and build output.
- Run Hugo inside `.siteman/`. Relative Hugo paths now resolve from that directory.
- Lint `.siteman/content/` and deploy `.siteman/public/` by default.
- Move the examples and vendored theme snapshot to the hidden layout.
- Keep theme dependency pins separate from application Go modules.
- Test hidden assets, application isolation, and preview file updates.

### Upgrade from v0.1.0

Move site content, assets, static files, optional Hugo configuration, module pins,
and vendored themes into `.siteman/`. Set Hugo directory paths relative to that
folder. The default `publishDir = "public"` now writes to `.siteman/public/`.
Update deployment artifact paths to match. Extension hooks still run from the
repository root. The previous layout has no compatibility mode.

## v0.1.0 — 2026-11-17

First release.

- Siteman is a devenv module that gives a consumer repository a pinned Hugo and the `siteman-*` commands.
- The commands are `init`, `new`, `serve`, `build`, `sync`, `clean`, and `check`.
- The module has an extension contract: hooks, config layering, and theme slots.
- Consumers can now pin Siteman by tag.
