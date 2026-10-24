# siteman

[![CI](https://github.com/Bullish-Design/siteman/actions/workflows/ci.yml/badge.svg)](https://github.com/Bullish-Design/siteman/actions/workflows/ci.yml)

An opinionated static site generator delivered as a **devenv module**. Import it
into any [devenv.sh](https://devenv.sh) repo and you get a pinned Hugo
(extended), a set of `siteman-*` scripts, and a hidden `.siteman/` directory that
holds all the Hugo machinery — so your repo stays clean and is configured
entirely through files.

> Files are the source of truth. Scripts are the only thing that is imperative.

The design notes live in [`.scratch/projects/`](.scratch/projects/). They are
planning notes, not reference documentation. They can lag behind the code. This
README is the reference.

## Requirements

- [devenv](https://devenv.sh) 2.x, with Nix. This repo is tested with devenv 2.4.0.
- A Hugo version of 0.158 or newer. The consumer's `nixpkgs` lock sets the Hugo
  version, not siteman. Use 0.158 or newer: the default theme reads
  `.Site.Language.Locale`, which older versions lack.
- Network access on the first fetch of a theme module. A themeless site and a
  vendored site build offline.

## License

License: TBD

## Live example

See siteman in use: <https://bullish-design.github.io/siteman/>.

The site is `examples/demo`. It uses Syna to show a real theme in use. The
workflow `.github/workflows/pages.yml` deploys it to GitHub Pages on every push
to `main` that changes the module or the demo.

## Usage (in a consuming repo)

`devenv.yaml`:

```yaml
inputs:
  nixpkgs:
    url: github:cachix/devenv-nixpkgs/rolling
  siteman:
    url: github:bullish-design/siteman
    flake: false
imports:
  - siteman/module
```

Then:

```bash
devenv shell        # pinned Hugo + siteman-* on PATH
siteman-init        # scaffold .siteman/, content/, .gitignore
siteman-serve       # live-reload dev server
# ...edit content/ and .siteman/hugo.toml...
siteman-build       # produce ./public
siteman-check       # lint markdown + check for broken links
```

## Scripts

| Script          | Purpose                                                       |
| --------------- | ------------------------------------------------------------ |
| `siteman-init`  | Scaffold a new site (config, theme, content, `.gitignore`). `--force` refreshes `hugo.toml`. `--deploy=github-pages` writes the deploy workflow. |
| `siteman-new`   | New content from an archetype: `siteman-new posts/my-title`. |
| `siteman-serve` | Live-reload dev server.                                      |
| `siteman-build` | Production build into `public/`.                             |
| `siteman-sync`  | Fetch theme modules declared in config (auto-run by serve/build). |
| `siteman-clean` | Remove `public/`, `.siteman/resources/`, `.siteman/.cache/`, and `.hugo_build.lock`. |
| `siteman-check` | Build, lint content, check links, and validate deploy config. |

Every command accepts `--help` (or `-h`), also outside a site. `siteman-init`,
`siteman-new`, `siteman-sync`, `siteman-clean`, and `siteman-check` reject an
unknown flag with exit code 3. `siteman-build` and `siteman-serve` pass their
flags to Hugo, so Hugo judges them.

## Choosing a theme

A fresh site already renders, using siteman's shipped fallback theme. The config
selects it via Hugo's ordered `theme` array:

```toml
theme = ["siteman-default"]
```

To adopt a real theme, list it **before** `siteman-default` so it wins but still
falls back to siteman's defaults for anything it doesn't provide:

```toml
theme = ["github.com/theme-author/theme-name", "siteman-default"]
```

That's the only edit — the next `siteman-serve` / `siteman-build` fetches the
theme for you (no theme commands to type). **You do not clear `.siteman/layouts/`
anymore.**

### What siteman-default provides

The fallback theme is a complete, small theme. It has:

- A header with the site title and a main navigation. The navigation uses
  `[[menus.main]]` entries when you define them. Otherwise it lists the
  top-level sections.
- Tag lists on posts, and pages for tags and other taxonomy terms.
- A `404.html` page.
- Meta tags in the page head: description, canonical URL, and Open Graph
  (`og:`) tags.
- A light and a dark color scheme. The browser setting selects the scheme.

All URLs in the theme work with a `baseURL` that has a subpath.

### Updating the shipped theme

`siteman-init` copies `siteman-default` into `.siteman/themes/siteman-default/`.
It copies only files that are missing, so it never overwrites your edits.
Re-running `siteman-init` therefore does **not** bring theme updates into an
existing site. `--force` does not change this. It refreshes only `hugo.toml`.

To get a newer `siteman-default`, delete the theme directory, then run init
again:

```bash
rm -r .siteman/themes/siteman-default
siteman-init --force
```

Copy your own edits out of the directory first. To keep them, put them in
`.siteman/layouts/` instead.

### Layout precedence

Three layers coexist, highest priority first:

1. **`.siteman/layouts/`** — your project overrides (empty until you add a file;
   anything here always wins).
2. **Your theme** — whatever you listed before `siteman-default`.
3. **`siteman-default`** — siteman's built-in fallback, filling any template your
   theme doesn't provide.

So a themed site still gets siteman's defaults for templates the theme omits, and
you can override anything by dropping a file in `.siteman/layouts/`.

> **Why `siteman-default` ships no `index.html`/`home.html`:** Hugo resolves a
> more-specific template (e.g. `index.html`) from *any* active theme before a
> less-specific one (e.g. `list.html`) from a higher-priority theme — template
> specificity is checked before `theme`-array order. A dedicated home template in
> the fallback would therefore shadow a real theme's home page. siteman-default
> renders the home page through its generic `list.html` instead, so a real
> theme's own home page always wins.

Notes on themes:

- Themes are fetched as Hugo modules via the Go proxy (`GOPROXY=…,direct`), so
  even themes without semver tags resolve as pseudo-versions. Network access is
  required the first time a theme is fetched. A themeless site
  (`theme = ["siteman-default"]`) uses no modules and creates no `go.mod`.
- **Vendoring for offline, reproducible builds.** Run `hugo mod vendor` (Hugo is
  invoked from the site root) to snapshot every declared theme into `_vendor/`.
  Commit `_vendor/` alongside `go.mod`/`go.sum` and siteman builds straight from
  it — `siteman-sync` detects `_vendor/` and skips the network entirely, so
  serve/build stay offline and deterministic. Refresh deliberately by re-running
  `hugo mod vendor` (just like bumping a lockfile).
- `examples/themed/test-themes.sh` builds the same site against several themes
  (PaperMod, hugo-coder, Syna, terminal) and asserts both that each builds with
  `siteman-default` coexisting and that a `.siteman/layouts/` override beats the
  active theme. The example ships a committed `_vendor/`, so it runs **offline by
  default**; delete `_vendor/` to exercise the live-fetch path instead:

  ```bash
  cd examples/themed && devenv shell -- bash test-themes.sh
  ```
- Syna's pinned upstream revision predates current Hugo APIs. The live demo and
  theme matrix use project-level compatibility overrides for its removed
  `getJSON` and Sass APIs, a removed analytics partial, and taxonomy pages
  without section files. The demo keeps its overrides in
  `examples/demo/syna-compat/`. The matrix keeps its fixtures in
  `examples/themed/syna-compat/` and adapts three pinned Syna templates at
  runtime. Siteman does not install these overrides in other consumer projects.

## Layout of a consuming repo

```
my-site/
├── devenv.yaml         # imports siteman
├── content/            # your posts (visible)
├── static/  assets/    # created empty by siteman-init (visible)
├── public/             # build output (gitignored)
└── .siteman/             # all Hugo machinery (hidden)
    ├── hugo.toml          # the config you edit
    ├── layouts/           # your project overrides (empty by default)
    ├── themes/
    │   └── siteman-default/  # shipped fallback theme
    ├── archetypes/
    ├── styles/            # vale styles/vocabulary (empty by default)
    ├── htmltest.yml       # siteman-check: broken-link config
    ├── markdownlint.yaml  # siteman-check: markdown-lint config
    └── vale.ini           # siteman-check: prose-lint config
```

## Checking the site

`siteman-check` builds the site and validates it in one go:

```bash
siteman-check
```

It runs three content checks and, when a deploy workflow exists, validates that
workflow too. It runs every check, reports all problems, and then exits non-zero
if any check failed:

- **Markdown lint** of `content/` via
  [`markdownlint-cli2`](https://github.com/DavidAnson/markdownlint-cli2)
  (config: `.siteman/markdownlint.yaml`).
- **Prose lint** of `content/` via [`vale`](https://vale.sh)
  (config: `.siteman/vale.ini`). Uses vale's built-in style, so it runs fully
  offline — no `vale sync`. Add packages (proselint, write-good, …) and styles
  under `.siteman/styles/` to enable richer rules.
- **Broken links** in the rendered `public/` via
  [`htmltest`](https://github.com/wjdp/htmltest) (config: `.siteman/htmltest.yml`).
  Internal links only by default; set `CheckExternal: true` to also validate
  external URLs.
- **Deploy workflow** checks with `actionlint`, confirms its artifact path and
  GitHub Pages settings, and warns if `devenv.lock` is not tracked.

All three config files are scaffolded by `siteman-init` and are yours to edit
(they are never overwritten). Run it in your dev loop or in CI to catch dead
links, formatting drift, and prose slips.

## Deploying to GitHub Pages

In a consuming repo, run:

```bash
siteman-init --deploy=github-pages
```

Commit `.github/workflows/siteman-deploy-github-pages.yml` and set **Settings →
Pages → Build and deployment → Source** to **GitHub Actions**. The workflow gets
the correct base URL from GitHub, including project-page paths and custom
domains. Track `devenv.lock` so the runner uses the pinned toolchain.

Do not add `CNAME` or `.nojekyll` files. Set a custom domain in GitHub Pages and
configure DNS with your provider. The workflow uploads hidden files, including
`static/.well-known/`.

The workflow has a `siteman-managed` marker on its first line. Keep the marker
to let `siteman-init` detect updates. If the workflow has drifted, init keeps
your version and writes the current template to a `.siteman-new` sidecar. Run
`siteman-init --deploy=github-pages --force` to restore the template. To take
full ownership, remove the marker; siteman will then leave the file alone.

## Developing siteman

The repo root is a dev shell; the importable module is `./module`.

```bash
devenv shell
lint                 # shellcheck the scripts
fmt                  # shfmt the scripts (fmt-check to verify without writing)

# Full local CI — the gate to run before pushing:
ci                   # the offline suite (see below)
devenv test          # same suite via devenv's test hook (the gate)
ci-themed            # theme-matrix integration (offline from vendored _vendor/)

# End-to-end test against the example consumer:
cd examples/demo
devenv shell -- siteman-init
devenv shell -- siteman-build      # expect ./public/index.html
```

`ci` runs the working-tree module straight against `examples/demo`. It uses no
devenv nesting, so it has no `--refresh-eval-cache` lag. It runs these steps in
order:

1. `fmt-check` (shfmt) and `lint` (shellcheck) over every shell script.
2. An offline Syna build of `examples/demo` from the vendored theme snapshot.
3. `siteman-check` on that build.
4. `tests/test-deploy.sh`.
5. `actionlint` over `.github/workflows/*.yml`.
6. The command tests: `test-check.sh`, `test-init-new.sh`, `test-publishdir.sh`,
   `test-deploy-checks.sh`, and `test-cli.sh`.

### Test scripts

All scripts in `tests/` run offline. They scaffold scratch sites in a temp
directory and set `GOPROXY=off`. The scripts `test-check.sh`, `test-init-new.sh`,
`test-publishdir.sh`, `test-deploy-checks.sh`, and `test-cli.sh` source
`tests/helpers.sh`, which holds the shared setup and assertions.

| Script                  | What it covers                                                  |
| ----------------------- | --------------------------------------------------------------- |
| `test-deploy.sh`        | Deploy scaffolding and the build checks (list below).           |
| `test-check.sh`         | `siteman-check`: a clean site passes, each kind of problem fails. |
| `test-init-new.sh`      | `siteman-init` (idempotence, `--force`, `.gitignore`, nested sites) and `siteman-new`. |
| `test-publishdir.sh`    | A custom `publishDir` in build, check, and clean.               |
| `test-deploy-checks.sh` | Each broken deploy-workflow rule fails `siteman-check`.         |
| `test-cli.sh`           | `--help`, unknown flags, and the side effects of `siteman_sync`. |

`tests/smoke-consumer.sh` is not part of `ci`. It imports `module/` into a
second devenv project, as a consumer does, and runs the real devenv wrappers.
It needs the pinned nixpkgs in the Nix store and takes tens of seconds. Run it
by hand before a release:

```bash
devenv shell -- bash tests/smoke-consumer.sh
```

`tests/test-deploy.sh` checks that:

- `siteman-init --deploy=github-pages` writes a marked, writable, valid workflow.
- A second run does nothing.
- Drift keeps your workflow and writes a `.siteman-new` sidecar.
- `--force` restores the template.
- Removing the marker hands ownership to you.
- An unsupported target fails without writing files.
- A deploy-only init leaves the site config unchanged.
- The workflow artifact path matches `publishDir`.
- A Pages project subpath appears in the built sitemap.
- Hidden static files reach `public/`.
- `siteman-check` accepts a valid workflow and rejects a mismatched `publishDir`.

`ci-themed` runs `examples/themed/test-themes.sh` in a nested devenv shell. It
builds against PaperMod, hugo-coder, Syna, and terminal. It uses the committed
`_vendor/` snapshot by default (see "Notes on themes" above). `ci` leaves it out
because it nests a second devenv.

GitHub Actions runs the same gates: [`.github/workflows/ci.yml`](.github/workflows/ci.yml)
runs `devenv test` (the offline `ci`) on every push to `main` and every PR — the
required check — while [`.github/workflows/themed.yml`](.github/workflows/themed.yml)
runs the theme matrix on a weekly schedule and manual dispatch. That scheduled
job **drops `_vendor/` and fetches the themes live**, so it still catches the day
an upstream theme changes and breaks siteman, without ever blocking a merge.

> **Editing the module locally?** `examples/demo` imports `../../module`, which
> devenv copies into the Nix store and caches. After changing anything under
> `module/`, pass `--refresh-eval-cache` (e.g.
> `devenv shell --refresh-eval-cache -- siteman-build`) so the demo picks up the
> edit. Real consumers don't hit this — they re-pin via `devenv update`.
