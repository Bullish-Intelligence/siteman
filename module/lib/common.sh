#!/usr/bin/env bash
# Shared helpers sourced by every siteman-* script.
#
# Exit codes: 0 clean, 1 finding, 2 fault (usage, config, environment). Library
# functions return 2 for a fault. Only siteman_run_hooks returns 1.
#
# Contract:
#   - SITEMAN_ROOT is exported by the devenv module and points at the shipped
#     module directory (containing scripts/, lib/, templates/).
#   - The "site root" is the consuming repo's root: the nearest ancestor of the
#     current directory that contains a .siteman/ folder.
#   - All Hugo invocations run inside .siteman/. Hooks run from the site root.
set -euo pipefail

SITEMAN_CONFIG=".siteman/hugo.toml"

# Print the site root (nearest ancestor containing .siteman/), or fail.
siteman_find_root() {
  local dir="$PWD"
  while [ "$dir" != "/" ]; do
    if [ -d "$dir/.siteman" ]; then
      printf '%s\n' "$dir"
      return 0
    fi
    dir="$(dirname "$dir")"
  done
  echo "siteman: not inside a siteman site (no .siteman/ found). Run 'siteman-init'." >&2
  return 2
}

# Print the Hugo --config value: the generated extension files first, then the
# site config last. Hugo merges a comma list in order and a later file wins, so
# the site config wins every conflict. Extension files sort by extension name.
# A site with no extensions gets the site config alone.
siteman_config_list() {
  local list="" f root
  root="$(siteman_find_root)" || return 2
  if [ -n "${SITEMAN_EXTENSIONS_DIR:-}" ] && [ -d "$SITEMAN_EXTENSIONS_DIR/hugo.d" ]; then
    for f in "$SITEMAN_EXTENSIONS_DIR"/hugo.d/*.toml; do
      [ -e "$f" ] || continue
      list="$list$f,"
    done
  fi
  printf '%s%s\n' "$list" "$root/$SITEMAN_CONFIG"
}

# Run Hugo inside .siteman/ with the merged config and an absolute cache path.
siteman_hugo() {
  local root config
  root="$(siteman_find_root)" || return 2
  config="$(siteman_config_list)"
  (cd "$root/.siteman" && HUGO_CACHEDIR="$root/.siteman/.cache" hugo --config "$config" "$@")
}

# Print the publish directory exactly as Hugo reports it (relative to
# .siteman/, or absolute). Honors `publishDir` from .siteman/hugo.toml. Fails when
# Hugo cannot read the config.
siteman_publish_dir() {
  local json dir
  json="$(siteman_hugo config --format json 2>/dev/null)" || return 2
  dir="$(printf '%s\n' "$json" |
    sed -nE 's/^[[:space:]]*"publishdir":[[:space:]]*"([^"]*)",?$/\1/p' |
    head -n 1)"
  [ -n "$dir" ] || return 2
  printf '%s\n' "$dir"
}

# Print an absolute path with "." and ".." segments and extra slashes removed.
# Pure text: it does not touch the filesystem or follow symlinks.
siteman_normalize_path() {
  local part out="" IFS=/
  local -a parts=() stack=()
  read -r -a parts <<<"$1"
  for part in "${parts[@]}"; do
    case "$part" in
      "" | .) ;;
      ..) [ "${#stack[@]}" -eq 0 ] || unset 'stack[${#stack[@]}-1]' ;;
      *) stack+=("$part") ;;
    esac
  done
  for part in "${stack[@]}"; do
    out="$out/$part"
  done
  printf '%s\n' "${out:-/}"
}

# Print the publish directory as a normalized absolute path.
siteman_publish_path() {
  local root dir
  root="$(siteman_find_root)" || return 2
  dir="$(siteman_publish_dir)" || return 2
  case "$dir" in
    /*) ;;
    *) dir="$root/.siteman/$dir" ;;
  esac
  siteman_normalize_path "$dir"
}

# Copy every file under $1 into $2, skipping files that already exist. Unlike
# `cp -rn`, this reports real copy errors: with `set -e`, a failed copy stops
# the script.
siteman_copy_missing() {
  local src="$1" dst="$2" rel
  while IFS= read -r -d '' rel; do
    mkdir -p "$dst/$(dirname "$rel")"
    if [ ! -e "$dst/$rel" ]; then
      cp "$src/$rel" "$dst/$rel"
    fi
  done < <(cd "$src" && find . -type f -print0)
}

# A stale `_vendor/` snapshot makes siteman_sync skip module work (see
# below). Hugo then fails on a theme the snapshot lacks, so warn when a remote
# module path in the config is missing from _vendor/modules.txt.
siteman_warn_stale_vendor() {
  local mod
  [ -f "_vendor/modules.txt" ] || return 0
  while IFS= read -r mod; do
    mod="${mod//\"/}"
    if ! grep -qF -- "$mod" "_vendor/modules.txt"; then
      echo "siteman: warning: '$mod' is in the config but not in _vendor/; run 'siteman-hugo mod vendor' to refresh the snapshot" >&2
    fi
  done < <(grep -v '^[[:space:]]*#' "hugo.toml" 2>/dev/null |
    grep -Eo '"[a-z0-9-]+(\.[a-z0-9-]+)+/[^"]+"' || true)
}

# Resolve theme modules if the site declares any. Idempotent; safe to call as a
# preflight before serve/build. No-op unless a *remote* (domain-qualified) theme
# or import is declared. Runs in a subshell so the caller's directory is never
# changed, and stops on its own errors even when the caller disabled `set -e`.
siteman_sync() {
  local root
  root="$(siteman_find_root)" || return 2
  (
    cd "$root/.siteman" || exit 2

    # Vendored themes win: if the site committed a `_vendor/` snapshot (via
    # `siteman-hugo mod vendor`), Hugo builds straight from it. Skip the network fetch
    # entirely so serve/build stay fully offline and deterministic. Refresh the
    # snapshot deliberately with `siteman-hugo mod vendor` when you want newer themes.
    # The snapshot does not track config edits, so a new theme needs a refresh;
    # siteman only warns about that, it does not re-vendor.
    if [ -d "_vendor" ]; then
      siteman_warn_stale_vendor
      exit 0
    fi

    # Only a remote theme needs Go modules. The shipped fallback theme is
    # `theme = ["siteman-default"]` — a bare, local themesDir name with no dot or
    # slash, so it never triggers module work. A domain-qualified path
    # (github.com/owner/repo, in a `theme` array entry or a `[[module.imports]]`
    # path) does. We look for a quoted "<host>.<tld>/<…>" token, which matches
    # those module paths but not local names, titles, or the scheme-prefixed
    # baseURL ("https://…" — the quote is followed by the scheme, not a bare host).
    # Comment lines are stripped first so the commented example in the shipped
    # template (a real github.com/... path) doesn't trigger a spurious sync.
    if ! grep -v '^[[:space:]]*#' "hugo.toml" 2>/dev/null |
      grep -Eq '"[a-z0-9-]+(\.[a-z0-9-]+)+/[^"]+"'; then
      exit 0
    fi

    if [ ! -f "go.mod" ]; then
      modpath="$(git config --get remote.origin.url 2>/dev/null |
        sed -E 's#(\.git)?$##; s#.*[:/]([^/]+/[^/]+)$#github.com/\1#')"
      [ -n "$modpath" ] || modpath="example.com/site"
      siteman_hugo mod init "$modpath" || exit 2
    fi

    # `mod tidy` reconciles go.mod/go.sum with the imports declared in the config
    # (adding new themes, dropping removed ones) and downloads them. Avoid
    # `mod get ./...`, whose package arg makes Hugo forward our --config flag to
    # the underlying `go get` and error out.
    siteman_hugo mod tidy || exit 2
  )
}

# --- Hugo version ------------------------------------------------------------

# Fail unless Hugo is extended and at least the min_version of the shipped theme.
# The theme file is the one place that holds the number.
siteman_require_hugo() {
  local theme_file min out ver lowest
  theme_file="$SITEMAN_ROOT/templates/theme/siteman-default/theme.toml"
  min="$(sed -nE 's/^min_version[[:space:]]*=[[:space:]]*"([0-9.]+)".*/\1/p' "$theme_file" 2>/dev/null | head -n 1)"
  if ! out="$(hugo version 2>/dev/null)"; then
    echo "siteman: cannot run 'hugo version'. Install Hugo (extended) ${min:-0.158.0} or newer." >&2
    return 2
  fi
  case "$out" in
    *extended*) ;;
    *)
      echo "siteman: Hugo is not the extended build ($out). Install Hugo extended." >&2
      return 2
      ;;
  esac
  [ -n "$min" ] || return 0
  ver="$(printf '%s\n' "$out" | sed -nE 's/^hugo v([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' | head -n 1)"
  if [ -z "$ver" ]; then
    echo "siteman: cannot read the Hugo version from '$out'." >&2
    return 2
  fi
  lowest="$(printf '%s\n%s\n' "$min" "$ver" | sort -V | head -n 1)"
  if [ "$lowest" != "$min" ]; then
    echo "siteman: Hugo $ver is too old. siteman needs Hugo $min or newer (extended)." >&2
    return 2
  fi
}

# --- Extensions ----------------------------------------------------------------
#
# A devenv extension (options.siteman.extensions) renders into a store directory
# that SITEMAN_EXTENSIONS_DIR names:
#   hooks.d/<name>/<stage>      executable hook for one stage
#   hugo.d/<name>.toml          extra Hugo config
#   themes.d/<name>/<theme>/    Hugo theme components
#   gitignore.d/<name>          extra .gitignore lines
# A site without extensions has no such variable, and every function here
# does nothing.

# Print the names of the extension theme components, one per line, in the order
# of the theme list: by extension name, then by theme name.
siteman_ext_theme_names() {
  local d
  [ -n "${SITEMAN_EXTENSIONS_DIR:-}" ] || return 0
  for d in "$SITEMAN_EXTENSIONS_DIR"/themes.d/*/*/; do
    [ -d "$d" ] || continue
    basename "$d"
  done
}

# Copy the extension themes into $1/.siteman/themes. Never overwrite a file.
siteman_ext_copy_themes() {
  local root="$1" d
  [ -n "${SITEMAN_EXTENSIONS_DIR:-}" ] || return 0
  for d in "$SITEMAN_EXTENSIONS_DIR"/themes.d/*/*/; do
    [ -d "$d" ] || continue
    siteman_copy_missing "${d%/}" "$root/.siteman/themes/$(basename "$d")"
  done
}

# Print the extra .gitignore lines of all extensions.
siteman_ext_gitignore_lines() {
  local f
  [ -n "${SITEMAN_EXTENSIONS_DIR:-}" ] || return 0
  for f in "$SITEMAN_EXTENSIONS_DIR"/gitignore.d/*; do
    [ -f "$f" ] || continue
    cat "$f"
    printf '\n'
  done
}

# Warn when an extension theme is missing from the site. The check is advisory.
siteman_ext_preflight() {
  local root name
  [ -n "${SITEMAN_EXTENSIONS_DIR:-}" ] || return 0
  root="$(siteman_find_root)" || return 2
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    if [ ! -d "$root/.siteman/themes/$name" ]; then
      echo "siteman: warning: extension theme '$name' is not in .siteman/themes/; run 'siteman-init --force' to copy it" >&2
    elif ! grep -v '^[[:space:]]*#' "$root/$SITEMAN_CONFIG" | grep -qF "\"$name\""; then
      echo "siteman: warning: extension theme '$name' is not in the theme list of $SITEMAN_CONFIG" >&2
    fi
  done < <(siteman_ext_theme_names)
}

# Check the toolchain before work: Hugo version, then extension themes.
siteman_preflight() {
  siteman_require_hugo || return 2
  siteman_ext_preflight
}

# Run the hook of every extension for one stage: init, pre-build, post-build,
# check, or clean. Hooks run in extension-name order, in the site root, with:
#   SITEMAN_ROOT          the siteman module directory
#   SITEMAN_SITE_ROOT     the site root
#   SITEMAN_PUBLISH_DIR   the publish directory, absolute, as Hugo resolves it
#   SITEMAN_STAGE         the stage name
#   SITEMAN_EXT_DIR       the state directory of the extension (.siteman/ext/<name>)
#   SITEMAN_EXT_NAME      the extension name
# The stages "check" and "clean" run every hook and return 1 if any hook failed.
# The other stages stop at the first failing hook. Return 0 when no hook exists.
# Return 1 means "a hook failed". The caller decides the class: siteman-check
# reports it as a finding (exit 1); the other commands treat it as a fault (exit 2).
siteman_run_hooks() {
  local stage="$1" hooks_dir hook name root pub ext_dir hrc failed=0
  local -a hooks=()
  case "$stage" in
    init | pre-build | post-build | check | clean) ;;
    *)
      echo "siteman: unknown hook stage '$stage'" >&2
      return 2
      ;;
  esac
  [ -n "${SITEMAN_EXTENSIONS_DIR:-}" ] || return 0
  hooks_dir="$SITEMAN_EXTENSIONS_DIR/hooks.d"
  for hook in "$hooks_dir"/*/"$stage"; do
    [ -e "$hook" ] && hooks+=("$hook")
  done
  [ "${#hooks[@]}" -gt 0 ] || return 0

  root="$(siteman_find_root)" || return 2
  if ! pub="$(siteman_publish_path)"; then
    echo "siteman: could not read publishDir; assuming '.siteman/public'" >&2
    pub="$root/.siteman/public"
  fi

  for hook in "${hooks[@]}"; do
    name="$(basename "$(dirname "$hook")")"
    ext_dir="$root/.siteman/ext/$name"
    mkdir -p "$ext_dir"
    echo "siteman: [$stage] extension '$name'"
    hrc=0
    (
      export SITEMAN_SITE_ROOT="$root" SITEMAN_PUBLISH_DIR="$pub" SITEMAN_STAGE="$stage"
      export SITEMAN_EXT_DIR="$ext_dir" SITEMAN_EXT_NAME="$name"
      cd "$root" && exec "$hook"
    ) || hrc=$?
    if [ "$hrc" -ne 0 ]; then
      echo "siteman: extension '$name' failed at stage '$stage' (exit $hrc)" >&2
      failed=1
      case "$stage" in
        check | clean) ;;
        *) return 1 ;;
      esac
    fi
  done
  return "$failed"
}
