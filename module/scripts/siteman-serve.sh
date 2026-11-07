#!/usr/bin/env bash
# Start the live-reload dev server. Extra args pass through to `hugo server`.
set -euo pipefail
# shellcheck source=../lib/common.sh
source "$SITEMAN_ROOT/lib/common.sh"

usage() {
  cat <<'USAGE'
usage: siteman-serve [HUGO_SERVER_FLAGS...]

Start the live-reload dev server with drafts and future posts shown. Any extra
flags pass through to `hugo server`, e.g. siteman-serve --port 1314.

The pre-build hooks of the site extensions run once, before the server starts.
They do not run again when a file changes.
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
  echo "siteman: pre-build hook failed; server not started" >&2
  exit 1
fi
siteman_hugo server --buildDrafts --buildFuture "$@"
