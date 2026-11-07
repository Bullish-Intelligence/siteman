#!/usr/bin/env bash
# Print the site root.
set -euo pipefail
# shellcheck source=../lib/common.sh
source "$SITEMAN_ROOT/lib/common.sh"

usage() {
  cat <<'USAGE'
usage: siteman-root

Print the absolute path of the site root: the nearest directory, from the
current one upward, that holds .siteman/. Exit 1 outside a site.
USAGE
}

case "${1:-}" in
  "") ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    echo "siteman-root: unexpected argument '$1'" >&2
    usage >&2
    exit 3
    ;;
esac

siteman_find_root
