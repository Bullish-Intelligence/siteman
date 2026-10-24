#!/usr/bin/env bash
# Validate that siteman builds the same site against multiple Hugo themes,
# selected declaratively via .siteman/hugo.toml. Run inside the devenv shell:
#
#   cd examples/themed && devenv shell -- bash test-themes.sh
#
# Two modes, auto-detected by the presence of a committed `_vendor/` snapshot:
#   - VENDORED (default here): themes are committed under `_vendor/`, so the
#     matrix builds fully offline and deterministically. Fast — no network.
#   - NETWORK: with no `_vendor/`, themes are fetched live as Hugo modules
#     (pseudo-versions). Used by the scheduled CI job to catch upstream drift.
#     Refresh the snapshot deliberately with `hugo mod vendor`.
#
# Unlike phase 1, this no longer clears the default layouts: siteman's shipped
# `siteman-default` theme coexists with the user's theme (the array
# `theme = ["<theme>", "siteman-default"]` lets the theme win while
# siteman-default fills any template it omits), and a file in .siteman/layouts/
# still overrides whatever theme is active. Both properties are asserted below.
set -uo pipefail

THEMES=(
  "github.com/adityatelange/hugo-PaperMod"
  "github.com/luizdepra/hugo-coder"
  "github.com/okkur/syna"
  "github.com/panr/hugo-theme-terminal"
)

OVERRIDE_MARKER="SITEMAN-PROJECT-OVERRIDE-WINS"

here="$(cd "$(dirname "$0")" && pwd)"
cd "$here" || exit 1

# Vendored mode: a committed `_vendor/` snapshot makes the build offline, and
# go.mod/go.sum/_vendor are the committed pin — never delete them. Force
# GOPROXY=off so any gap in the snapshot fails loudly instead of silently
# reaching the network.
VENDORED=0
if [ -d _vendor ]; then
  VENDORED=1
  export GOPROXY=off
  echo "mode: VENDORED (offline, building from _vendor/)"
else
  echo "mode: NETWORK (fetching themes live)"
fi

# Network mode resolves each theme from scratch. Preserve any committed Go pin
# and restore it when the matrix exits, including when a build fails.
NETWORK_BACKUP=""
if [ "$VENDORED" -eq 0 ]; then
  NETWORK_BACKUP="$(mktemp -d)"
  [ ! -f go.mod ] || cp go.mod "$NETWORK_BACKUP/go.mod"
  [ ! -f go.sum ] || cp go.sum "$NETWORK_BACKUP/go.sum"
fi

# shellcheck disable=SC2329 # Called through the EXIT trap.
restore_network_pins() {
  [ "$VENDORED" -eq 0 ] || return 0
  rm -f go.mod go.sum
  [ ! -f "$NETWORK_BACKUP/go.mod" ] || cp "$NETWORK_BACKUP/go.mod" go.mod
  [ ! -f "$NETWORK_BACKUP/go.sum" ] || cp "$NETWORK_BACKUP/go.sum" go.sum
  rm -rf "$NETWORK_BACKUP"
}
trap restore_network_pins EXIT

# Go's module cache is written read-only; make it removable before cleanup.
nuke() {
  chmod -R u+w .siteman/.cache 2>/dev/null || true
  rm -rf .siteman/.cache public
  [ "$VENDORED" -eq 1 ] || rm -rf go.mod go.sum
}

apply_syna_compat() {
  local syna_theme
  if [ -d _vendor/github.com/okkur/syna ]; then
    syna_theme="_vendor/github.com/okkur/syna"
  else
    syna_theme="$(find .siteman/.cache/modules/filecache/modules/pkg/mod/github.com/okkur \
      -maxdepth 1 -type d -name 'syna@*' -print -quit 2>/dev/null)"
  fi
  if [ -z "$syna_theme" ]; then
    echo "  FAIL — could not locate the pinned Syna module for compatibility overrides"
    return 1
  fi

  # The repositories partial is maintained in this example. Copy and adapt
  # Syna's other templates that use APIs removed by current Hugo.
  if ! grep -q 'resources\.ToCSS' "$syna_theme/layouts/partials/head.html"; then
    echo "  FAIL — Syna's head template changed; review its Hugo compatibility"
    return 1
  fi
  if ! grep -q '{{- if .CurrentSection -}}' "$syna_theme/layouts/_default/list.html"; then
    echo "  FAIL — Syna's list template changed; review its section-file guard"
    return 1
  fi
  if ! grep -q 'CurrentSection\.File\.Dir' \
    "$syna_theme/layouts/partials/helpers/fragments.html"; then
    echo "  FAIL — Syna's fragment helper changed; review its section path handling"
    return 1
  fi
  if ! grep -q '"includePaths" (slice "node_modules" "styles")' \
    "$syna_theme/layouts/partials/head.html"; then
    echo "  FAIL — Syna's Sass include paths changed; review its RFS dependency"
    return 1
  fi

  mkdir -p .siteman/layouts/partials/helpers .siteman/layouts/_default
  sed -e 's/resources\.ToCSS/css.Sass/g' \
    -e 's/"includePaths" (slice "node_modules" "styles")/"includePaths" (slice "node_modules" "styles" "syna-compat\/assets")/' \
    "$syna_theme/layouts/partials/head.html" \
    >.siteman/layouts/partials/head.html
  sed 's/{{- if .CurrentSection -}}/{{- if and .CurrentSection .CurrentSection.File -}}/' \
    "$syna_theme/layouts/_default/list.html" \
    >.siteman/layouts/_default/list.html
  sed 's/CurrentSection\.File\.Dir/File.Dir/' \
    "$syna_theme/layouts/partials/helpers/fragments.html" \
    >.siteman/layouts/partials/helpers/fragments.html
  echo "  using compatibility overrides for Syna's Hugo APIs, Sass dependency, and taxonomy pages"
}

# Fresh scaffold. siteman-default supplies the base layouts and the user's theme
# overrides it, so there is nothing to clear — .siteman/layouts/ is for project
# overrides only.
siteman-init --force >/dev/null
base_config="$(cat .siteman/hugo.toml)"

# Project-level override: a self-contained home page carrying a unique marker.
# It must win over whatever theme is active (project layoutDir is the highest
# precedence). Written at both home template names so it beats a theme whether
# that theme renders its home via home.html, index.html, or the generic
# list.html. This is the override dir (project layer), not the theme defaults —
# clearing stale entries here is hygiene, not the old layout-clearing hack.
rm -rf .siteman/layouts
mkdir -p .siteman/layouts
override="<!DOCTYPE html><html><body>${OVERRIDE_MARKER} {{ .Site.Title }}</body></html>"
printf '%s\n' "$override" >.siteman/layouts/index.html
printf '%s\n' "$override" >.siteman/layouts/home.html

fail=0
for theme in "${THEMES[@]}"; do
  echo "===== theme: $theme ====="
  nuke
  rm -f .siteman/layouts/partials/fragments/repositories_github.html
  rm -f .siteman/layouts/partials/head.html .siteman/layouts/_default/list.html
  if [ "$theme" = "github.com/okkur/syna" ]; then
    # Syna has several removed Hugo APIs; use the example's project-level
    # compatibility partials while testing it against the current Hugo release.
    cp -R syna-compat/layouts/. .siteman/layouts/
  fi
  # User's theme first (wins where it provides a template), siteman-default last
  # (fills any gap). A single config-line edit selects the theme.
  printf '%s\n' "$base_config" |
    sed -E "s#^theme = .*#theme = [\"$theme\", \"siteman-default\"]#" \
      >.siteman/hugo.toml

  if ! siteman-sync; then
    echo "  FAIL — sync error"
    fail=1
    continue
  fi
  if [ "$theme" = "github.com/okkur/syna" ] && ! apply_syna_compat; then
    fail=1
    continue
  fi
  if siteman-build; then
    pages="$(find public -name '*.html' 2>/dev/null | wc -l | tr -d ' ')"
    if [ ! -s public/index.html ] || [ "${pages:-0}" -le 0 ]; then
      echo "  FAIL — no usable output"
      fail=1
      continue
    fi
    if grep -q "$OVERRIDE_MARKER" public/index.html; then
      echo "  PASS — built $pages html pages; .siteman/layouts/ override beat the theme"
    else
      echo "  FAIL — project override did not beat the active theme"
      fail=1
    fi
  else
    echo "  FAIL — sync/build error"
    fail=1
  fi
done

# Leave a clean base config and remove the override fixtures.
printf '%s\n' "$base_config" >.siteman/hugo.toml
rm -rf .siteman/layouts
nuke >/dev/null 2>&1 || true

[ "$fail" -eq 0 ] && echo "ALL THEMES OK" || echo "SOME THEMES FAILED"
exit "$fail"
