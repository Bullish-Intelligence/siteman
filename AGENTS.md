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

`devenv test` prints the line "enterTest (no command)". This is normal. A check on 2026-11-07 proved that `devenv test` runs `ci`.

`devenv test` must pass before you open a pull request. `ci` runs `fmt-check`,
`lint`, an offline siteman-default docs build of `examples/demo` with `siteman-check`,
`tests/test-deploy.sh`, `actionlint` on the workflows, and the command tests
(`test-check.sh`, `test-init-new.sh`, `test-publishdir.sh`,
`test-deploy-checks.sh`, `test-cli.sh`, `test-extensions.sh`, `test-layout.sh`).

To add a test script, add its name to the `for t in ...` list in the `ci`
script in `devenv.nix`, and to the README.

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

## The extension contract

siteman is the general Hugo base. Other repos extend it with
`siteman.extensions`. The README section "Extensions" owns the contract. These
rules protect it:

- Keep it additive. A site with no extension must behave as before. Every
  extension code path must do nothing when `SITEMAN_EXTENSIONS_DIR` is unset.
- The names are stable. Do not rename or remove: the stages `init`, `pre-build`,
  `post-build`, `check`, `clean`; the variables `SITEMAN_ROOT`,
  `SITEMAN_SITE_ROOT`, `SITEMAN_PUBLISH_DIR`, `SITEMAN_STAGE`, `SITEMAN_EXT_DIR`,
  `SITEMAN_EXT_NAME`, `SITEMAN_EXTENSIONS_DIR`; the partials
  `siteman/head-extra.html` and `siteman/body-end.html`; the directory layout
  that `module/lib/extensions.nix` renders; the commands `siteman-hugo`,
  `siteman-root`, `siteman-publish-dir`.
- The site config wins. `siteman_config_list` must list `.siteman/hugo.toml`
  last.
- A module that has `options` must put its settings under `config`.
  `module/devenv.nix` does so.
- `tests/test-extensions.sh` tests the scripts with a hand-made extension
  directory. `tests/smoke-consumer.sh` tests the Nix rendering. Run the smoke
  test after a change to `module/devenv.nix` or `module/lib/extensions.nix`.

## Exit codes

siteman follows the mancore contract (`mancore.exits`): `0` clean, `1` finding, `2` fault, `130` interrupt. siteman
is Bash and does not import mancore. A script uses no other code. A usage error (an unknown flag, a missing
argument) exits 2.

A fault exits 2: outside a site, Hugo missing or too old, a config Hugo cannot read, a failed build or sync, a failed
GitHub setup, a failing hook outside `siteman-check`. A finding exits 1: only `siteman-check` reports one, including a
failing hook of the `pre-build`, `post-build`, or `check` stage. `siteman-hugo`, `siteman-new`, and `siteman-serve` return
the Hugo exit code. `module/lib/common.sh` functions return 2 for a fault; `siteman_run_hooks` returns 1 for "a hook
failed" and the caller picks the class.
