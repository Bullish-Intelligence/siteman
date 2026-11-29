#!/usr/bin/env bash
# Check hidden site paths, application isolation, and preview file watching.
set -euo pipefail

# shellcheck source=helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

site="$scratch/site"
log="$scratch/layout.log"
new_site "$site"
for dir in content static assets; do
  [ -d "$site/.siteman/$dir" ] || fail "init did not create .siteman/$dir/"
  [ ! -e "$site/$dir" ] || fail "init created $dir/ at the repository root"
done
pass "init keeps all site directories inside .siteman/"

# Application directories must not become site input.
mkdir -p "$site/content" "$site/static" "$site/assets" "$site/config/_default"
printf 'not valid Hugo config = [\n' >"$site/config/_default/hugo.toml"
printf '#### Invalid heading jump\n' >"$site/content/application.md"
printf 'application file\n' >"$site/static/application.txt"
printf 'application asset\n' >"$site/assets/application.css"
printf 'site file\n' >"$site/.siteman/static/probe.txt"
printf 'body { color: red; }\n' >"$site/.siteman/assets/probe.css"
mkdir -p "$site/.siteman/layouts/partials/siteman"
cat >"$site/.siteman/layouts/partials/siteman/head-extra.html" <<'HTML'
{{ with resources.Get "probe.css" | minify }}
<link rel="stylesheet" href="{{ .RelPermalink }}">
{{ end }}
HTML
write_post "$site" probe '## Preview

First preview marker.'
run_logged "$log" "$site" check
expect_rc 0 "$log" "hidden site check"
[ -f "$site/.siteman/public/probe.txt" ] || fail "build missed the hidden static directory"
[ -f "$site/.siteman/public/probe.min.css" ] || fail "build missed the hidden asset directory"
[ ! -e "$site/.siteman/public/application.txt" ] || fail "build copied application static files"
[ ! -e "$site/.siteman/public/application" ] || fail "build rendered application content"
for path in public resources tmp .hugo_build.lock go.mod go.sum _vendor; do
  [ ! -e "$site/$path" ] || fail "site commands wrote $path at the repository root"
done
[ -d "$site/.siteman/.cache/htmltest" ] || fail "link check did not keep its output hidden"
pass "check uses hidden sources, assets, output, and caches"

# A hidden parent directory must not prevent Hugo from watching content changes.
page="$site/.siteman/public/posts/probe/index.html"
rm "$page"
(
  cd "$site"
  exec timeout 15 bash "$SITEMAN_ROOT/scripts/siteman-serve.sh" \
    --port 0 --disableLiveReload --disableFastRender
) >"$log" 2>&1 &
server_pid=$!
trap 'kill "$server_pid" 2>/dev/null || true; wait "$server_pid" 2>/dev/null || true; rm -rf "$scratch"' EXIT

wait_for_marker() {
  local marker="$1" attempt
  for ((attempt = 0; attempt < 80; attempt++)); do
    if [ -f "$page" ] && grep -qF "$marker" "$page"; then
      return 0
    fi
    kill -0 "$server_pid" 2>/dev/null || break
    sleep 0.1
  done
  cat "$log" >&2
  fail "preview did not render '$marker'"
}

wait_for_marker 'First preview marker.'
write_post "$site" probe '## Preview

Second preview marker.'
wait_for_marker 'Second preview marker.'
kill "$server_pid"
wait "$server_pid" 2>/dev/null || true
trap 'rm -rf "$scratch"' EXIT
pass "preview watches changes inside .siteman/content/"

run_logged "$log" "$site" clean
expect_rc 0 "$log" "hidden site clean"
[ ! -e "$site/.siteman/public" ] || fail "clean left hidden output"
[ -f "$site/content/application.md" ] || fail "clean removed application content"
[ -f "$site/.siteman/content/posts/probe.md" ] || fail "clean removed site content"
pass "clean keeps application files and site sources"

echo "ALL LAYOUT CASES PASSED"
