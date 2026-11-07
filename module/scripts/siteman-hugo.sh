#!/usr/bin/env bash
# Run Hugo the siteman way. All arguments pass through to `hugo`.
set -euo pipefail
# shellcheck source=../lib/common.sh
source "$SITEMAN_ROOT/lib/common.sh"

usage() {
  cat <<'USAGE'
usage: siteman-hugo [HUGO_ARGS...]

Run Hugo from the site root with the siteman config. The command adds the
extension config files and .siteman/hugo.toml (the site config wins), and sets
the Hugo cache directory. It passes all arguments to hugo, for example
siteman-hugo config --format json. The command does not run hooks or sync themes.
Only a sole -h or --help prints this text.
USAGE
}

if [ "$#" -eq 1 ]; then
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
  esac
fi

siteman_hugo "$@"
