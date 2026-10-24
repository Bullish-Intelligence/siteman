# AGENTS.md — project instructions

> This is the repository's canonical instruction file. `CLAUDE.md` is a symlink
> to it so agent tools read the same instructions.

## What this project is

siteman is a devenv module, written in Bash. A consumer repo imports `module/`
and gets a pinned Hugo and the `siteman-*` commands: `init`, `new`, `serve`,
`build`, `sync`, `clean`, and `check`. Site authors use it to build a static
site from plain files. siteman is not a site, not a Python app, and not a Hugo
theme. It ships one fallback theme, `siteman-default`.

## Working here

```bash
devenv shell                 # enter the pinned environment
lint                         # shellcheck every script
fmt                          # shfmt the scripts in place
fmt-check                    # shfmt check, no writes
ci                           # full offline suite
ci-themed                    # theme matrix (offline, vendored themes)
devenv test                  # the gate: runs ci
```

`devenv test` must pass before you open a pull request. `ci` runs `fmt-check`,
`lint`, an offline Syna build of `examples/demo` with `siteman-check`,
`tests/test-deploy.sh`, `actionlint` on the workflows, and the command tests
(`test-check.sh`, `test-init-new.sh`, `test-publishdir.sh`,
`test-deploy-checks.sh`, `test-cli.sh`).

`tests/smoke-consumer.sh` is not part of `ci`. It nests a second devenv. Run it
by hand before a release: `devenv shell -- bash tests/smoke-consumer.sh`.

Gotcha: `examples/demo` and `examples/themed` import `../../module`. Devenv
caches that copy. After you edit `module/`, add `--refresh-eval-cache` to
`devenv shell`, for example
`devenv shell --refresh-eval-cache -- siteman-build`. The `ci` script
runs the working-tree module directly, so it does not need the flag.

## Where things live

- `module/` — the product. It holds `devenv.nix`, `scripts/`, `lib/`, and
  `templates/`.
- `examples/demo/` — a minimal consumer and the live example site. `ci` builds
  it. `pages.yml` deploys it to GitHub Pages.
- `examples/themed/` — the theme matrix, with vendored themes for offline runs.
- `tests/` — the offline test scripts (`test-*.sh`), the shared `helpers.sh`,
  and the manual `smoke-consumer.sh`.
- `.github/workflows/` — `ci.yml` runs `devenv test`. `themed.yml` runs the
  theme matrix on a schedule. `pages.yml` deploys `examples/demo` to GitHub
  Pages.
- `.scratch/` — planning notes. They are not reference documentation.
