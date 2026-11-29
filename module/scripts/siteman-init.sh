#!/usr/bin/env bash
# Scaffold a new siteman site in the current directory. Cold-start command.
set -euo pipefail
# shellcheck source=../lib/common.sh
source "$SITEMAN_ROOT/lib/common.sh"
# shellcheck source=../lib/deploy.sh
source "$SITEMAN_ROOT/lib/deploy.sh"

root="$PWD"
force=0
deploy_target=""

usage() {
  cat <<'USAGE'
usage: siteman-init [--force] [--deploy=github-pages | --deploy github-pages]

Scaffold a siteman site in the current directory.

Extensions of the devenv module add their themes, .gitignore lines, and init
hooks. A new theme list names the extension themes before siteman-default.

  --force          Refresh an existing site's config. Also allows a new site
                   inside a directory that already belongs to a parent site.
  --deploy TARGET  Write the workflow and configure Pages through authenticated
                   GitHub CLI access. Supported: github-pages.
  -h, --help       Show this text.
USAGE
}

usage_error() {
  usage >&2
  exit 3
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
    --force)
      force=1
      ;;
    --deploy=*)
      deploy_target="${1#--deploy=}"
      [ -n "$deploy_target" ] || usage_error
      ;;
    --deploy)
      shift
      [ "$#" -gt 0 ] || usage_error
      deploy_target="$1"
      ;;
    *)
      echo "siteman-init: unknown argument '$1'" >&2
      usage_error
      ;;
  esac
  shift
done

if [ -n "$deploy_target" ] && [ "$deploy_target" != "github-pages" ]; then
  echo "siteman: unsupported deploy target '$deploy_target' (supported: github-pages)" >&2
  exit 3
fi

# Refuse to start a nested site inside a directory that already belongs to a
# site. Without this guard, init in a subdirectory would silently create a second
# .siteman/ there. --force is the explicit opt-in. A .siteman/ in $PWD itself is
# handled below (re-init).
if [ ! -d "$root/.siteman" ] && [ "$force" -ne 1 ]; then
  if parent_site="$(cd .. && siteman_find_root 2>/dev/null)"; then
    echo "siteman: $parent_site is already a siteman site." >&2
    echo "  Run siteman-init there, or pass --force to create a nested site here." >&2
    exit 1
  fi
fi

if [ -n "$deploy_target" ]; then
  siteman_deploy_scaffold "$root" "$force"
  siteman_deploy_configure_pages "$root"
  exit 0
fi

if [ -d "$root/.siteman" ] && [ "$force" -ne 1 ]; then
  echo "siteman: .siteman/ already exists (use --force to refresh config)." >&2
  exit 1
fi

# Starter content only belongs in a fresh scaffold. A site that already has a
# .siteman/ directory keeps its own content, also on --force.
fresh_site=1
[ ! -d "$root/.siteman" ] || fresh_site=0

mkdir -p \
  "$root/.siteman/layouts" \
  "$root/.siteman/archetypes" \
  "$root/.siteman/themes" \
  "$root/.siteman/styles" \
  "$root/.siteman/content/posts" \
  "$root/.siteman/static" \
  "$root/.siteman/assets"

# Site config: refresh only on --force so author edits are never clobbered.
# Extension themes join the theme list here, before siteman-default. This is the
# only time siteman edits the list. After that, the file is yours.
if [ ! -f "$root/.siteman/hugo.toml" ] || [ "$force" -eq 1 ]; then
  ext_themes=""
  while IFS= read -r theme_name; do
    if [ -n "$theme_name" ]; then
      ext_themes="$ext_themes\"$theme_name\", "
    fi
  done < <(siteman_ext_theme_names)
  if [ -n "$ext_themes" ]; then
    sed "s|^theme = \[\"siteman-default\"\]|theme = [$ext_themes\"siteman-default\"]|" \
      "$SITEMAN_ROOT/templates/hugo.toml" >"$root/.siteman/hugo.toml"
  else
    cp "$SITEMAN_ROOT/templates/hugo.toml" "$root/.siteman/hugo.toml"
  fi
fi

# siteman-check config (links + markdown + prose lint). User-editable like
# hugo.toml, so copy only when missing — never clobber edits, even on --force.
for cfg in htmltest.yml markdownlint.yaml vale.ini; do
  [ -f "$root/.siteman/$cfg" ] || cp "$SITEMAN_ROOT/templates/$cfg" "$root/.siteman/$cfg"
done

# Shipped fallback theme: renders the whole site out of the box and falls back
# behind any theme the user adds. Copy without overwriting so edits survive a
# re-init. .siteman/layouts/ stays EMPTY — it is for project overrides only, and
# a theme (incl. siteman-default) now supplies the actual layouts.
# siteman_copy_missing skips existing files but still reports real copy errors.
siteman_copy_missing "$SITEMAN_ROOT/templates/theme/siteman-default" "$root/.siteman/themes/siteman-default"
siteman_copy_missing "$SITEMAN_ROOT/templates/archetypes" "$root/.siteman/archetypes"
siteman_ext_copy_themes "$root"

# Starter content: a home page with cards, a docs section, and an example post.
# Copy it only when .siteman/ did not exist before this run. A re-run with
# --force never brings back a page that the author deleted or never had.
if [ "$fresh_site" -eq 1 ]; then
  siteman_copy_missing "$SITEMAN_ROOT/templates/content" "$root/.siteman/content"
fi

# Files copied from the Nix store inherit its read-only permissions; make the
# scaffolded files writable so they can be edited and overridden.
chmod -R u+w "$root/.siteman"

# Append .gitignore entries that aren't already present.
touch "$root/.gitignore"
while IFS= read -r line; do
  [ -z "$line" ] && continue
  grep -qxF "$line" "$root/.gitignore" || printf '%s\n' "$line" >>"$root/.gitignore"
done < <(
  cat "$SITEMAN_ROOT/templates/gitignore.snippet"
  siteman_ext_gitignore_lines
)

# Extension init hooks run last, with the site complete.
if ! siteman_run_hooks init; then
  echo "siteman: init hook failed" >&2
  exit 1
fi

echo "siteman: initialized."
echo "  - edit .siteman/hugo.toml to configure the site (it turns on the docs layout)"
echo "  - edit the starter pages in .siteman/content/"
echo "  - add a page with: siteman-new docs/my-page"
echo "  - preview with:    siteman-serve"
