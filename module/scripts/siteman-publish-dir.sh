#!/usr/bin/env bash
# Print the publish directory as an absolute path.
set -euo pipefail
# shellcheck source=../lib/common.sh
source "$SITEMAN_ROOT/lib/common.sh"

usage() {
  cat <<'USAGE'
usage: siteman-publish-dir

Print the publish directory as an absolute path, as Hugo resolves publishDir
from the site config and the extension config. Exit 1 when Hugo cannot read
the config.
USAGE
}

case "${1:-}" in
  "") ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    echo "siteman-publish-dir: unexpected argument '$1'" >&2
    usage >&2
    exit 3
    ;;
esac

siteman_publish_path
