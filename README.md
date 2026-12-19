# siteman

[![CI](https://github.com/Bullish-Design/siteman/actions/workflows/ci.yml/badge.svg)](https://github.com/Bullish-Design/siteman/actions/workflows/ci.yml)

An opinionated static site generator delivered as a **devenv module**. Import it
into any [devenv.sh](https://devenv.sh) repo and you get a pinned Hugo
(extended), a set of `siteman-*` scripts, and a hidden `.siteman/` directory that
holds the site content, assets, configuration, dependencies, and build output.
Only devenv integration, ignore rules, and deployment workflows stay outside
`.siteman/`.

> Files are the source of truth. Scripts are the only thing that is imperative.

The design notes live in [`.scratch/projects/`](.scratch/projects/). They are
planning notes, not reference documentation. They can lag behind the code. This
README is the reference.

## Requirements

- [devenv](https://devenv.sh) 2.x, with Nix. This repo is tested with devenv 2.4.0.
- The extended build of Hugo, version 0.158 or newer. The consumer's `nixpkgs`
  lock sets the Hugo version, not siteman. The default theme reads
  `.Site.Language.Locale`, which older versions lack. `siteman-build`,
  `siteman-serve`, and `siteman-check` read `min_version` from the theme file
  `module/templates/theme/siteman-default/theme.toml`. They stop with a clear
  message when Hugo is older or is not extended. There is no upper limit.
  siteman is tested with Hugo 0.162.1.
- Network access on the first fetch of a theme module. A themeless site and a
  vendored site build offline.

## License

License: TBD

## Live example

See siteman in use: <https://bullish-design.github.io/siteman/>.

The site is `examples/demo`. It uses the siteman-default docs layout, a home hero,
and cards. The workflow `.github/workflows/pages.yml` deploys it to GitHub Pages on every push
to `main` that changes the module or the demo.

## Usage (in a consuming repo)

`devenv.yaml`:

```yaml
inputs:
  nixpkgs:
    url: github:cachix/devenv-nixpkgs/rolling
  siteman:
    url: github:Bullish-Intelligence/siteman?ref=refs/tags/v0.4.1
    flake: false
imports:
  - siteman/module
```

Then:

```bash
devenv shell        # pinned Hugo + siteman-* on PATH
siteman-init        # scaffold .siteman/, .siteman/content/, .gitignore
siteman-serve       # live-reload dev server
# ...edit .siteman/content/ and .siteman/hugo.toml...
siteman-build       # produce ./.siteman/public
siteman-check       # lint markdown + check for broken links
```

## Scripts

| Script          | Purpose                                                       |
| --------------- | ------------------------------------------------------------ |
| `siteman-init`  | Scaffold a new site (config, theme, starter content, `.gitignore`). A new site gets the docs layout. `--force` refreshes `hugo.toml`. `--deploy=github-pages` writes the workflow and configures GitHub Pages. |
| `siteman-new`   | New content from an archetype: `siteman-new posts/my-title`. |
| `siteman-serve` | Live-reload dev server.                                      |
| `siteman-build` | Production build into `.siteman/public/`.                             |
| `siteman-sync`  | Fetch theme modules declared in config (auto-run by serve/build). |
| `siteman-clean` | Remove `.siteman/public/`, `.siteman/resources/`, `.siteman/.cache/`, `.siteman/ext/`, and `.siteman/.hugo_build.lock`. |
| `siteman-check` | Build, lint content, check links, and validate deploy config. |
| `siteman-hugo`  | Run Hugo the siteman way. All arguments pass through to `hugo`. |
| `siteman-root`  | Print the site root. |
| `siteman-publish-dir` | Print the publish directory, as an absolute path. |

Every command accepts `--help` (or `-h`), also outside a site. `siteman-init`,
`siteman-new`, `siteman-sync`, `siteman-clean`, `siteman-check`,
`siteman-root`, and `siteman-publish-dir` reject an unknown flag with exit code
2. `siteman-build`, `siteman-serve`, and `siteman-hugo` pass their flags to
Hugo, so Hugo judges them. `siteman-hugo` prints its usage only when `--help`
or `-h` is its sole argument.

## Exit codes

siteman follows the mancore contract (`mancore.exits`) and uses no other code.

| Code | Meaning | siteman |
|---|---|---|
| `0` | clean | The command did its work. |
| `1` | finding | `siteman-check` reports a problem in the site: a lint error, a broken link, a bad deploy workflow, or a failing `check`, `pre-build`, or `post-build` hook. |
| `2` | fault | The command cannot do its work. This covers a wrong invocation (an unknown flag), a missing site or tool (outside a site, Hugo missing or too old), a config Hugo cannot read, a failed build or theme sync, a failed GitHub setup, and a failing hook outside `siteman-check`. |

`siteman-hugo`, `siteman-new`, and `siteman-serve` return the exit code of Hugo.

## What `siteman-init` creates

`siteman-init` writes a site that shows the docs layout. No param editing is needed.
It creates:

- `.siteman/hugo.toml`. It sets `[params.siteman] layout = "docs"` and
  `[markup.tableOfContents]` (levels 2 and 3). The colour tables and the hero are
  commented examples. Remove the leading `# ` to use them.
- `.siteman/themes/siteman-default/`, a copy of the fallback theme.
- `.siteman/archetypes/default.md`. It has `title`, `description`, `weight`, and
  `date`. Run `siteman-new docs/my-page` to use it.
- Starter content: a home page with the `cards` shortcode (`content/_index.md`), a
  `docs` section with three pages, and one post (`content/posts/hello-world.md`).
  Each page has a `description`, and each docs page has a `weight`. The sidebar
  shows the docs pages and the post.
- The lint configs and `.gitignore` entries.

`siteman-init` writes the starter content only when `.siteman/` does not exist yet.
`siteman-init --force` refreshes `hugo.toml` and restores missing theme and config
files. It never adds or restores a content page.

For a plain blog layout, set `layout = "simple"` or delete the `[params.siteman]`
table. A site with no `[params.siteman]` table renders the simple layout: the
theme default stays `"simple"`.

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
- Color tokens in `assets/css/siteman-tokens.css`. Site params and a file
  override can change them. See "Change the colours".
- A docs layout, with a sidebar and a table of contents. A site from
  `siteman-init` has it on. The theme default is the simple layout. See "Docs
  layout".
- An optional home page hero. See "Home hero".
- The shortcodes `cards` and `card`. See "Cards".

The theme turns each feature on by a param. The `hugo.toml` of a new site sets
the docs layout. A site that sets no `[params.siteman]` renders the simple
layout, as before. All URLs in the theme work with a `baseURL` that has a subpath.

### Change the colours

The stylesheet reads its colours from tokens. Each token is a CSS custom
property. The tokens live in `assets/css/siteman-tokens.css`. The file has the
light values, and a dark block under `prefers-color-scheme`.

| Token | Use |
| --- | --- |
| `--bg` | Page background. |
| `--fg` | Body text. |
| `--muted` | Secondary text, such as dates and captions. |
| `--accent` | Links and highlights. |
| `--border` | Lines and rules. |
| `--code-bg` | Background of code blocks and inline code. |
| `--tag-bg` | Background of tag chips. |
| `--accent-contrast` | Text on an `--accent` background, such as a primary button. |
| `--surface` | Background of panels, such as the sidebar and cards. |
| `--code-comment` | Code comments. |
| `--code-keyword` | Code keywords. |
| `--code-string` | Code strings. |
| `--code-function` | Code function names. |
| `--code-number` | Code numbers. |

To change a color, set a param in `.siteman/hugo.toml`. Use the `light` table
and the `dark` table:

```toml
[params.siteman.colors.light]
  accent = "#126b66"

[params.siteman.colors.dark]
  accent = "#70d4c5"
```

The allowed keys are `bg`, `fg`, `muted`, `accent`, `border`, `code_bg`,
`tag_bg`, `accent_contrast`, `surface`, `code_comment`, `code_keyword`,
`code_string`, `code_function`, and `code_number`. The theme ignores unknown
keys. It emits one `<style>` block after its stylesheets and before the
`siteman/head-extra.html` slot. A key that you leave out keeps its default.
A `light` value applies only when the browser does not ask for dark mode. Set
the `dark` table to change the dark scheme.

To replace all the tokens, shadow the token file. Copy
`.siteman/themes/siteman-default/assets/css/siteman-tokens.css` to
`.siteman/assets/css/siteman-tokens.css` and edit the copy. A site file wins
over the theme file. To add a layer on top of the tokens, fill the
`siteman/head-extra.html` slot with a link to your own CSS (see "Template
slots").

The token file is new. A site that holds an older copy of the theme has no
`siteman-tokens.css`, and the color params have no effect. Update the shipped
theme first. See "Updating the shipped theme".

### Docs layout

Set `layout = "docs"` to get a documentation site. The `hugo.toml` of a new site
sets it. The theme default is `"simple"`, so a site with no param renders the simple layout.

```toml
[params.siteman]
  layout = "docs"

[markup.tableOfContents]
  startLevel = 2
  endLevel = 3
```

The docs layout has:

- A wide page.
- A left sidebar. It lists the sections ordered by `weight`, then a group of the
  root pages.
- An article header with an eyebrow and the page description.
- A right "on this page" table of contents. On a narrow screen it is a
  collapsible block.
- Anchor links on headings.

The site must set `[markup.tableOfContents]` as shown. The table of contents
reads the heading levels from it. A page with no headings shows no table of
contents. A site with only a `posts` section shows the posts in the sidebar and
has no root group.

| Param | Default | Meaning |
| --- | --- | --- |
| `layout` | `"simple"` | `"simple"` or `"docs"`. |
| `root_title` | `"Pages"` | Title of the group of root pages in the sidebar. |
| `sidebar_home` | `"Home"` | Label of the home link in the sidebar. |
| `docs_label` | `"Documentation"` | Eyebrow text above the article title. |
| `anchors` | on in the docs layout, off otherwise | `true` adds anchor links to headings. |

All params sit under `[params.siteman]`. Pages order by `weight`, so give each
page and section a `weight` in its front matter.

### Home hero

Add a hero block to the home page with `[params.siteman.hero]`:

```toml
[params.siteman.hero]
  eyebrow = "Static sites"
  title   = "My project"
  lede    = "One sentence that says what the project does."

  [[params.siteman.hero.actions]]
    text  = "Get started"
    href  = "quickstart/"
    style = "primary"

  [[params.siteman.hero.actions]]
    text  = "Source"
    href  = "https://github.com/example/project"
    style = "secondary"
```

`title` defaults to the site title. `style` is `"primary"` or `"secondary"`.
A site with no hero table has no hero.

### Cards

The shortcodes `cards` and `card` build a grid of linked cards. A `card` takes
the params `title` and `href`. Its body is Markdown.

```
{{< cards >}}
{{< card title="Quickstart" href="quickstart/" >}}
Set up the tool.
{{< /card >}}
{{< /cards >}}
```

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
  (`theme = ["siteman-default"]`) uses no modules and creates no `.siteman/go.mod`.
- **Vendoring for offline, reproducible builds.** Run `siteman-hugo mod vendor` to
  snapshot every declared theme into `.siteman/_vendor/`. Commit that directory
  with `.siteman/go.mod` and `.siteman/go.sum`. Siteman builds from the snapshot — `siteman-sync` detects `.siteman/_vendor/` and skips the network entirely, so
  serve/build stay offline and deterministic. Refresh deliberately by re-running
  `siteman-hugo mod vendor` (just like bumping a lockfile).
- `examples/themed/.siteman/test-themes.sh` builds the same site against several themes
  (PaperMod, hugo-coder, Syna, terminal) and asserts both that each builds with
  `siteman-default` coexisting and that a `.siteman/layouts/` override beats the
  active theme. The example ships a committed `.siteman/_vendor/`, so it runs **offline by
  default**; delete `.siteman/_vendor/` to exercise the live-fetch path instead:

  ```bash
  cd examples/themed && devenv shell -- bash .siteman/test-themes.sh
  ```
- Syna's pinned upstream revision predates current Hugo APIs. The theme matrix
  uses project-level compatibility overrides for its removed `getJSON` and Sass
  APIs, a removed analytics partial, and taxonomy pages without section files.
  The matrix keeps its fixtures in `examples/themed/.siteman/syna-compat/` and
  adapts three pinned Syna templates at runtime. Siteman does not install these
  overrides in other consumer projects.

## Extensions

siteman is a general Hugo base. An extension adds behavior to a site without a
fork. An extension is a named entry in the devenv option
`siteman.extensions`. A site with no extension behaves exactly as without this
feature: the scripts export no extension variable and run no hook.

The site files stay the source of truth. An extension adds hooks, Hugo config,
theme components, and `.gitignore` lines. It does not own the site config.

### Declare an extension

```nix
{ pkgs, ... }:
{
  siteman.extensions.docs = {
    hooks.pre-build = ''
      my-stager --out .siteman/content/generated
    '';
    hooks.check = pkgs.my-privacy-check;      # a package: siteman runs its main program
    themes.docs-theme = ./.siteman/docs-theme;              # theme name = path
    hugoConfig.params.docs_mode = true;       # an attribute set, or TOML text
    gitignore = [ "/.siteman/content/generated/" ];
  };
}
```

| Option | Type | Meaning |
| --- | --- | --- |
| `<name>` | attribute name | Letters, digits, `.`, `_`, and `-` only. Extensions run in name order. |
| `hooks.<stage>` | string, package, or null | One hook per stage. A string is a Bash script. A package must have a main program. Stages: `init`, `pre-build`, `post-build`, `check`, `clean`. |
| `themes` | attribute set of paths | Theme name to a Hugo theme component (a directory with `layouts/`, `assets/`, ...). |
| `hugoConfig` | TOML text, attribute set, or null | Extra Hugo config. |
| `gitignore` | list of strings | Extra `.gitignore` lines. |

The module renders all extensions into one store directory. It exports the path
as `SITEMAN_EXTENSIONS_DIR` to every `siteman-*` script:

```
$SITEMAN_EXTENSIONS_DIR/
├── hooks.d/<name>/<stage>     # one executable per declared hook
├── hugo.d/<name>.toml
├── themes.d/<name>/<theme>/
└── gitignore.d/<name>
```

The scripts read this layout. The layout is the interface between the module
and the scripts.

### Hook stages

`siteman_run_hooks <stage>` in `module/lib/common.sh` runs the hooks of all
extensions for one stage, in extension-name order.

| Stage | Runs | On failure |
| --- | --- | --- |
| `init` | At the end of `siteman-init`, with the site complete. | `siteman-init` exits 2. |
| `pre-build` | In `siteman-build`, `siteman-serve`, and `siteman-check`, after theme sync and before Hugo. `siteman-check` runs it after its content lint. `siteman-serve` runs it once, before the server starts. | `siteman-build` and `siteman-serve` stop with exit 2. `siteman-check` stops with exit 1. Hugo does not run. Later hooks do not run. |
| `post-build` | In `siteman-build` and `siteman-check`, after Hugo. | `siteman-build` exits 2. `siteman-check` sets exit 1 and skips the `check` hooks. |
| `check` | In `siteman-check`, after the link check. | `siteman-check` exits 1. Every `check` hook runs, so one run shows all problems. |
| `clean` | At the start of `siteman-clean`, before the removal. | The removal still happens. `siteman-clean` exits 2. Every `clean` hook runs. |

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

### Extension state

`.siteman/ext/<name>/` is the state directory of an extension. Keep caches,
markers, and generated data there. `siteman-init` adds `/.siteman/ext/` to
`.gitignore`. `siteman-clean` deletes the whole `.siteman/ext/` directory, so
state must be rebuildable.

### Config layering

`siteman_hugo` (and so `siteman-hugo`, `siteman-build`, ...) passes one
`--config` value to Hugo: a comma list. The extension files come first, in
extension-name order. `.siteman/hugo.toml` comes last:

```
--config /nix/store/...-alpha.toml,/nix/store/...-beta.toml,/path/to/repo/.siteman/hugo.toml
```

Hugo merges a comma list in order, and a later file wins. Maps merge key by
key. A scalar or a list in a later file replaces the earlier value. So:

1. `.siteman/hugo.toml` (the site) wins over every extension.
2. A later extension (by name) wins over an earlier one.
3. A key that only an extension sets stays in effect.

### Themes

`siteman-init` copies each extension theme into `.siteman/themes/<theme>/`.
It never overwrites a file, so your edits survive. When `siteman-init` writes
`.siteman/hugo.toml` (a new site, or `--force`), it puts the extension theme
names before `siteman-default` in the theme list:

```toml
theme = ["docs-theme", "siteman-default"]
```

This is the only time siteman edits the theme list. After that, the file is
yours, and a theme that is not in the list has no effect. Add a theme of a new
extension to an existing site by hand: copy it from
`$SITEMAN_EXTENSIONS_DIR/themes.d/<name>/` and list it. `siteman-build`,
`siteman-serve`, and `siteman-check` warn when an extension theme is missing
from `.siteman/themes/` or from the list.

### Template slots

`siteman-default` has two empty partials. The names are stable:

| Partial | Where | Use |
| --- | --- | --- |
| `siteman/head-extra.html` | At the end of `<head>` (the end of `siteman/head.html`). | Meta tags, links, scripts. |
| `siteman/body-end.html` | Before `</body>` (in `_default/baseof.html`). | Scripts, widgets. |

Each partial gets the page context (`.`). To fill a slot, ship a file with the
same path in a theme that comes before `siteman-default`: an extension theme, or
`.siteman/layouts/partials/siteman/<name>.html` in the site. Build every URL
with `relURL` or `RelPermalink`, so a `baseURL` with a subpath works. Only one
file wins for a name. When two extension themes fill the same slot, the first
theme in the list wins, and `.siteman/layouts/` wins over both. A real theme
shows the slots only if its own templates call these partials. A theme can
call them: Hugo falls back to the empty `siteman-default` partial.

### Hugo version

The extension contract needs Hugo extended 0.158 or newer. See
"Requirements".

## Layout of a consuming repo

```
my-site/
├── devenv.yaml           # imports siteman
└── .siteman/             # the whole site (hidden)
    ├── content/          # authored Markdown
    ├── static/           # files copied to the output
    ├── assets/           # Hugo assets
    ├── public/           # build output (gitignored)
    ├── config/           # optional Hugo configuration directory
    ├── go.mod            # remote theme modules, when used
    ├── go.sum            # remote theme checksums, when used
    ├── _vendor/          # optional committed theme snapshot
    ├── hugo.toml          # the config you edit
    ├── layouts/           # your project overrides (empty by default)
    ├── themes/
    │   └── siteman-default/  # shipped fallback theme
    ├── archetypes/
    ├── ext/               # extension state, one directory per extension (gitignored)
    ├── styles/            # vale styles/vocabulary (empty by default)
    ├── htmltest.yml       # siteman-check: broken-link config
    ├── markdownlint.yaml  # siteman-check: markdown-lint config
    └── vale.ini           # siteman-check: prose-lint config
```

Track `.siteman/` source files, configuration, and dependency pins. Ignore only
build output, caches, and extension state. All relative Hugo paths resolve from
`.siteman/`. For example, `publishDir = "out/site"` writes to
`.siteman/out/site/`. Extension hooks still run from the repository root.

The hidden layout is the only supported layout. Existing sites must move their
content, assets, static files, config directory, module pins, and vendored themes
under `.siteman/`. Set Hugo directory paths relative to `.siteman/`.

## Checking the site

`siteman-check` builds the site and validates it in one go:

```bash
siteman-check
```

It runs three content checks and, when a deploy workflow exists, validates that
workflow too. It runs every check, reports all problems, and then exits 1
if any check found a problem. It exits 2 when it cannot run, for example when the
site does not build:

- **Markdown lint** of `.siteman/content/` via
  [`markdownlint-cli2`](https://github.com/DavidAnson/markdownlint-cli2)
  (config: `.siteman/markdownlint.yaml`).
- **Prose lint** of `.siteman/content/` via [`vale`](https://vale.sh)
  (config: `.siteman/vale.ini`). Uses vale's built-in style, so it runs fully
  offline — no `vale sync`. Add packages (proselint, write-good, …) and styles
  under `.siteman/styles/` to enable richer rules.
- **Broken links** in the rendered `.siteman/public/` via
  [`htmltest`](https://github.com/wjdp/htmltest) (config: `.siteman/htmltest.yml`).
  Internal links only by default; set `CheckExternal: true` to also validate
  external URLs.
- **Deploy workflow** checks with `actionlint`, confirms its artifact path and
  required workflow settings, and warns if `devenv.lock` is not tracked.
  These checks run offline. Deployment setup configures the hosted Pages settings.

All three config files are scaffolded by `siteman-init` and are yours to edit
(they are never overwritten). Run it in your dev loop or in CI to catch dead
links, formatting drift, and prose slips.

## Deploying to GitHub Pages

Set the consuming repo's `origin` remote to GitHub. Authenticate the GitHub
command-line interface (CLI) with `gh auth login`. Then run:

```bash
siteman-init --deploy=github-pages
```

The command writes `.github/workflows/siteman-deploy-github-pages.yml`, enables
Pages, and selects GitHub Actions as its build source. It resolves the repository
from `origin`, even when `GH_REPO` names another repository. Repeated setup keeps
configured Pages unchanged. Switching an existing Pages site preserves its custom
domain and HTTPS settings.

Your account must have permission to manage Pages settings. A classic token needs
`repo` scope. A fine-grained token needs Pages write and Administration write
permissions. Setup reports access errors and keeps the workflow for retry.
Fix access, then run the command again.

GitHub Pages must be available for the repository's visibility and account plan.
Private repositories need a supported paid plan. Setup reports plan restrictions;
it does not change repository visibility or billing.

Commit and push the workflow and `devenv.lock`. The workflow uses the standard
GitHub Actions token. It gets the correct base URL from GitHub, including project
paths and custom domains. No additional repository secret is required.

Do not add `CNAME` or `.nojekyll` files. Set a custom domain in GitHub Pages and
configure DNS with your provider. The workflow uploads hidden files, including
`.siteman/static/.well-known/`.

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
ci-themed            # theme-matrix integration (offline from vendored .siteman/_vendor/)

# End-to-end test against the example consumer:
cd examples/demo
devenv shell -- siteman-init --force
devenv shell -- siteman-build      # expect ./.siteman/public/index.html
```

`ci` runs the working-tree module straight against `examples/demo`. It uses no
devenv nesting, so it has no `--refresh-eval-cache` lag. It runs these steps in
order:

1. `fmt-check` (shfmt) and `lint` (shellcheck) over every shell script.
2. An offline siteman-default docs build of `examples/demo`. The step asserts that
   the build has the docs layout, the hero, the cards, the sidebar, and heading anchors.
3. `siteman-check` on that build.
4. `tests/test-deploy.sh`.
5. `actionlint` over `.github/workflows/*.yml`.
6. The command tests: `test-check.sh`, `test-init-new.sh`, `test-publishdir.sh`,
   `test-deploy-checks.sh`, `test-cli.sh`, `test-extensions.sh`, `test-layout.sh`,
   and `test-theme.sh`.

### Test scripts

All scripts in `tests/` run offline. They scaffold scratch sites in a temp
directory and set `GOPROXY=off`. The scripts `test-check.sh`, `test-init-new.sh`,
`test-publishdir.sh`, `test-deploy-checks.sh`, `test-cli.sh`, and
`test-extensions.sh` source `tests/helpers.sh`, which holds the shared setup and assertions.

| Script                  | What it covers                                                  |
| ----------------------- | --------------------------------------------------------------- |
| `test-deploy.sh`        | Deploy scaffolding and the build checks (list below).           |
| `test-check.sh`         | `siteman-check`: a clean site passes, each kind of problem fails. |
| `test-init-new.sh`      | `siteman-init` (idempotence, `--force`, `.gitignore`, nested sites) and `siteman-new`. |
| `test-publishdir.sh`    | A custom `publishDir` in build, check, and clean.               |
| `test-deploy-checks.sh` | Each broken deploy-workflow rule fails `siteman-check`.         |
| `test-cli.sh`           | `--help`, unknown flags, and the side effects of `siteman_sync`. |
| `test-layout.sh`        | Hidden source directories, application isolation, assets, and preview updates. |
| `test-extensions.sh`    | The extension contract: hooks, config layering, theme slots, state, helper commands, and the Hugo version check. |
| `test-theme.sh`         | The `siteman-default` features: color tokens and params, docs layout, home hero, and cards. |

`tests/smoke-consumer.sh` is not part of `ci`. It imports `module/` into a
second devenv project, as a consumer does, and runs the real devenv wrappers.
It declares one extension, so it also proves that the devenv options render. It
needs the pinned nixpkgs in the Nix store and takes tens of seconds. Run it
by hand before a release:

```bash
devenv shell -- bash tests/smoke-consumer.sh
```

`tests/test-deploy.sh` checks that:

- `siteman-init --deploy=github-pages` writes a marked, writable, valid workflow.
- Deployment setup enables Pages and selects GitHub Actions through authenticated CLI access.
- Repeated setup preserves configured Pages. Access and service errors fail setup.
- Setup resolves `origin` explicitly and preserves the workflow when setup fails.
- A second run does nothing.
- Drift keeps your workflow and writes a `.siteman-new` sidecar.
- `--force` restores the template.
- Removing the marker hands ownership to you.
- An unsupported target fails without writing files.
- A deploy-only init leaves the site config unchanged.
- The workflow artifact path matches `publishDir`.
- A Pages project subpath appears in the built sitemap.
- Hidden static files reach `.siteman/public/`.
- `siteman-check` accepts a valid workflow and rejects a mismatched `publishDir`.

`ci-themed` runs `examples/themed/.siteman/test-themes.sh` in a nested devenv shell. It
builds against PaperMod, hugo-coder, Syna, and terminal. It uses the committed
`.siteman/_vendor/` snapshot by default (see "Notes on themes" above). `ci` leaves it out
because it nests a second devenv.

GitHub Actions runs the same gates: [`.github/workflows/ci.yml`](.github/workflows/ci.yml)
runs `devenv test` (the offline `ci`) on every push to `main` and every PR — the
required check — while [`.github/workflows/themed.yml`](.github/workflows/themed.yml)
runs the theme matrix on a weekly schedule and manual dispatch. That scheduled
job **drops `.siteman/_vendor/` and fetches the themes live**, so it still catches the day
an upstream theme changes and breaks siteman, without ever blocking a merge.

> **Editing the module locally?** `examples/demo` imports `../../module`, which
> devenv copies into the Nix store and caches. After changing anything under
> `module/`, pass `--refresh-eval-cache` (e.g.
> `devenv shell --refresh-eval-cache -- siteman-build`) so the demo picks up the
> edit. Real consumers don't hit this — they re-pin via `devenv update`.
