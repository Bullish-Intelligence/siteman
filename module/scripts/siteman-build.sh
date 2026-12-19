#!/usr/bin/env bash
# Production build into the publish directory. Extra args pass through to `hugo`.
set -euo pipefail
# shellcheck source=../lib/common.sh
source "$SITEMAN_ROOT/lib/common.sh"

usage() {
  cat <<'USAGE'
usage: siteman-build [HUGO_FLAGS...]

Build the site for production (--gc --minify) into the publish directory
(publishDir in .siteman/hugo.toml, ".siteman/public" by default). Any extra flags
pass through to hugo, e.g. siteman-build --baseURL https://example.com/.

The build runs the pre-build hooks of the site extensions before Hugo and the
post-build hooks after it. A failing hook stops the build with exit code 2.
USAGE
}

case "${1:-}" in
  -h | --help)
    usage
    exit 0
    ;;
esac

siteman_preflight
siteman_sync
if ! siteman_run_hooks pre-build; then
  echo "siteman: pre-build hook failed; build stopped" >&2
  exit 2
fi
siteman_hugo --gc --minify "$@" || exit 2
if ! siteman_run_hooks post-build; then
  echo "siteman: post-build hook failed" >&2
  exit 2
fi

root="$(siteman_find_root)"
if pub="$(siteman_publish_path)"; then
  case "$pub" in
    "$root"/*) pub="./${pub#"$root"/}" ;;
  esac
  echo "siteman: built into $pub"
else
  echo "siteman: built."
fi
