# Changelog

## Unreleased

- Add color tokens to `siteman-default` in `assets/css/siteman-tokens.css`. It has light values and a dark block.
- Add the site params `[params.siteman.colors.light]` and `[params.siteman.colors.dark]`. The theme emits one `<style>` block for them, before the `siteman/head-extra.html` slot.
- Let a site shadow the token file with `.siteman/assets/css/siteman-tokens.css`.
- Add an opt-in docs layout: `params.siteman.layout = "docs"`. It has a sidebar, an article header, a table of contents, and heading anchors.
- Add the params `root_title`, `sidebar_home`, `docs_label`, and `anchors`.
- Add an opt-in home hero: `[params.siteman.hero]`.
- Add the shortcodes `cards` and `card`.
- Add `tests/test-theme.sh`. It tests the theme features offline.
- Add a commented example of `[params.siteman]` to the `hugo.toml` that `siteman-init` writes.

All the new features are opt-in. A site that sets no new param renders as before.

### Upgrade from v0.2.2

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
