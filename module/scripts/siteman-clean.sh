#!/usr/bin/env bash
# Remove build output and caches. Leaves config and content untouched.
set -euo pipefail
# shellcheck source=../lib/common.sh
source "$SITEMAN_ROOT/lib/common.sh"

usage() {
  cat <<'USAGE'
usage: siteman-clean

Remove the publish directory (publishDir in .siteman/hugo.toml, ".siteman/public" by
default), the Hugo resource cache, the module cache, and the extension state
(.siteman/ext/). Config and content stay. The clean hooks of the site extensions
run first, before anything is removed.
USAGE
}

case "${1:-}" in
  "") ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    echo "siteman-clean: unexpected argument '$1'" >&2
    usage >&2
    exit 3
    ;;
esac

root="$(siteman_find_root)"

# Clean hooks run first, so they can read the state they clean. A failing hook
# does not stop the removal. It makes the exit code 1.
hook_rc=0
siteman_run_hooks clean || hook_rc=1

# Resolve the real publish directory. If Hugo cannot read the config (for
# example, a broken theme), fall back to the default so clean still works.
if ! pub="$(siteman_publish_path)"; then
  echo "siteman: could not read publishDir; assuming '.siteman/public'" >&2
  pub="$root/.siteman/public"
fi

# Keep both the repository root and the hidden source directory.
# Remove output only when it is strictly inside the repository root.
publish_targets=()
case "$pub" in
  "$root/.siteman") echo "siteman: publishDir is the site source directory; not removing it" >&2 ;;
  "$root"/?*) publish_targets=("$pub") ;;
  *) echo "siteman: publishDir '$pub' is not inside the site root; not removing it" >&2 ;;
esac

# Go's module cache (.siteman/.cache) is written read-only; make it removable.
chmod -R u+w "$root/.siteman/.cache" 2>/dev/null || true
rm -rf "${publish_targets[@]}" "$root/.siteman/resources" "$root/.siteman/.cache" \
  "$root/.siteman/ext" "$root/.siteman/.hugo_build.lock"
echo "siteman: cleaned build output and caches."
exit "$hook_rc"
