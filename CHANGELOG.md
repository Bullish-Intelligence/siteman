# Changelog

## Unreleased

- Breaking: keep each consumer site inside `.siteman/`, including content,
  assets, Hugo configuration, theme modules, and build output.
- Run Hugo inside `.siteman/`. Relative Hugo paths now resolve from that directory.
- Lint `.siteman/content/` and deploy `.siteman/public/` by default.
- Move the examples and vendored theme snapshot to the hidden layout.

## v0.1.0 — 2026-11-17

First release.

- Siteman is a devenv module that gives a consumer repository a pinned Hugo and the `siteman-*` commands.
- The commands are `init`, `new`, `serve`, `build`, `sync`, `clean`, and `check`.
- The module has an extension contract: hooks, config layering, and theme slots.
- Consumers can now pin Siteman by tag.
