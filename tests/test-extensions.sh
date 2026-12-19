#!/usr/bin/env bash
# The extension contract: hooks, config layering, theme slots, state, helper commands,
# and the Hugo version check. A hand-made extension directory stands in for the
# directory that the devenv module renders (SITEMAN_EXTENSIONS_DIR).
set -euo pipefail

# shellcheck source=helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

log="$scratch/out.log"
ext="$scratch/ext"
export ORDER_LOG="$scratch/order.log"

# stages <log>: print "extension|stage" for each hook call in the order log.
stages() {
  cut -d'|' -f1,2 "$ORDER_LOG" | tr '\n' ' '
}

# mk_hook <extension> <stage>: write a hook that logs its environment, checks the
# publish directory after the build, and fails when FAIL_AT is "<extension>:<stage>".
mk_hook() {
  mkdir -p "$ext/hooks.d/$1"
  cat >"$ext/hooks.d/$1/$2" <<'HOOK'
#!/usr/bin/env bash
set -eu
printf '%s|%s|%s|%s|%s|%s|%s\n' "$SITEMAN_EXT_NAME" "$SITEMAN_STAGE" "$SITEMAN_ROOT" \
  "$SITEMAN_SITE_ROOT" "$SITEMAN_PUBLISH_DIR" "$SITEMAN_EXT_DIR" "$PWD" >>"$ORDER_LOG"
printf '%s\n' "$SITEMAN_STAGE" >>"$SITEMAN_EXT_DIR/$SITEMAN_STAGE.marker"
case "$SITEMAN_STAGE" in
  post-build | check) [ -f "$SITEMAN_PUBLISH_DIR/index.html" ] || exit 9 ;;
  clean) printf 'state:%s\n' "$(ls "$SITEMAN_EXT_DIR" | tr '\n' ' ')" >>"$ORDER_LOG.clean" ;;
esac
[ "${FAIL_AT:-}" != "$SITEMAN_EXT_NAME:$SITEMAN_STAGE" ] || exit 7
HOOK
  chmod +x "$ext/hooks.d/$1/$2"
}

# --- a site with no extension behaves as before -----------------------------
unset SITEMAN_EXTENSIONS_DIR
plain="$scratch/plain"
new_site "$plain"
grep -qxF 'theme = ["siteman-default"]' "$plain/.siteman/hugo.toml" || fail "plain init changed the theme list"
grep -qxF '/.siteman/ext/' "$plain/.gitignore" || fail "gitignore lacks /.siteman/ext/"
run_logged "$log" "$plain" build
expect_rc 0 "$log" "plain build"
[ ! -e "$plain/.siteman/ext" ] || fail "a site without extensions got .siteman/ext/"
if grep -q 'ext-marker' "$plain/.siteman/public/index.html"; then fail "the empty slots wrote output"; fi
pass "a site without extensions builds as before and the slots stay empty"

# --- helper commands --------------------------------------------------------
mkdir -p "$plain/.siteman/content/posts/deep"
[ "$(cd "$plain/.siteman/content/posts/deep" && siteman root)" = "$plain" ] || fail "siteman-root printed a wrong root"
[ "$(in_site "$plain" publish-dir)" = "$plain/.siteman/public" ] || fail "siteman-publish-dir printed a wrong path"
in_site "$plain" hugo config --format json | grep -q '"publishdir": "public"' || fail "siteman-hugo did not pass its arguments"
run_logged "$log" "$scratch" root
expect_rc 2 "$log" "siteman-root outside a site"
for cmd in hugo root publish-dir; do
  run_logged "$log" "$scratch" "$cmd" --help
  expect_rc 0 "$log" "siteman-$cmd --help"
  expect_log "$log" "usage: siteman-$cmd" "siteman-$cmd --help"
done
run_logged "$log" "$plain" root extra
expect_rc 2 "$log" "siteman-root extra"
pass "siteman-root, siteman-publish-dir, and siteman-hugo work"

# --- the extension directory ------------------------------------------------
mkdir -p "$ext/hugo.d" "$ext/gitignore.d" "$ext/themes.d/alpha/ext-theme/layouts/partials/siteman"
for stage in init pre-build post-build check clean; do mk_hook alpha "$stage"; done
for stage in pre-build post-build check clean; do mk_hook beta "$stage"; done
cat >"$ext/hugo.d/alpha.toml" <<'TOML'
[params]
  ext_param = "from-alpha"
  shared = "alpha"
  only_alpha = "yes"
TOML
cat >"$ext/hugo.d/beta.toml" <<'TOML'
[params]
  shared = "beta"
TOML
printf '/alpha-output/\n' >"$ext/gitignore.d/alpha"
cat >"$ext/themes.d/alpha/ext-theme/layouts/partials/siteman/head-extra.html" <<'HTML'
<meta name="ext-marker" content="{{ "ext-marker" | relURL }}">
<meta name="ext-param" content="{{ site.Params.ext_param }}">
<meta name="ext-shared" content="{{ site.Params.shared }}">
HTML
cat >"$ext/themes.d/alpha/ext-theme/layouts/partials/siteman/body-end.html" <<'HTML'
<div id="body-end-marker"></div>
HTML
export SITEMAN_EXTENSIONS_DIR="$ext"

site="$scratch/site"
: >"$ORDER_LOG"
new_site "$site"
grep -qxF 'theme = ["ext-theme", "siteman-default"]' "$site/.siteman/hugo.toml" || fail "init did not list the extension theme"
[ -f "$site/.siteman/themes/ext-theme/layouts/partials/siteman/head-extra.html" ] || fail "init did not copy the extension theme"
grep -qxF '/alpha-output/' "$site/.gitignore" || fail "init did not add the extension gitignore lines"
grep -qxF '/.siteman/ext/' "$site/.gitignore" || fail "init did not add /.siteman/ext/"
[ "$(stages)" = "alpha|init " ] || fail "init hooks ran as: $(stages)"
pass "init copies the theme, lists it, adds gitignore lines, and runs the init hook"

# The hook gets the documented environment and runs in the site root.
want="alpha|init|$SITEMAN_ROOT|$site|$site/.siteman/public|$site/.siteman/ext/alpha|$site"
[ "$(head -n 1 "$ORDER_LOG")" = "$want" ] || fail "hook environment: $(head -n 1 "$ORDER_LOG") (wanted $want)"
pass "a hook gets SITEMAN_ROOT, SITEMAN_SITE_ROOT, SITEMAN_PUBLISH_DIR, SITEMAN_EXT_DIR, and runs in the site root"

# Edits to a copied theme survive a second init.
printf 'edited\n' >"$site/.siteman/themes/ext-theme/layouts/partials/siteman/body-end.html"
in_site "$site" init --force >/dev/null
grep -qx 'edited' "$site/.siteman/themes/ext-theme/layouts/partials/siteman/body-end.html" || fail "init overwrote an extension theme file"
printf '<div id="body-end-marker"></div>\n' >"$site/.siteman/themes/ext-theme/layouts/partials/siteman/body-end.html"
pass "init never overwrites an extension theme file"

# --- build: order, slots with a subpath baseURL, config layering ------------
: >"$ORDER_LOG"
run_logged "$log" "$site" build --baseURL https://example.com/sub/
expect_rc 0 "$log" "build with extensions"
[ "$(stages)" = "alpha|pre-build beta|pre-build alpha|post-build beta|post-build " ] || fail "build hooks ran as: $(stages)"
html="$site/.siteman/public/index.html"
grep -q 'name=ext-marker content="/sub/ext-marker"' "$html" || fail "head-extra lacks the relURL marker"
grep -q 'id=body-end-marker' "$html" || fail "body-end marker is missing"
grep -q 'name=ext-param content="from-alpha"' "$html" || fail "the extension param is missing"
grep -q 'name=ext-shared content="beta"' "$html" || fail "a later extension did not win over an earlier one"
pass "build runs pre-build then post-build hooks in order, fills both slots, and merges the extension config"

# The site config wins over every extension.
printf '\n[params]\n  shared = "user"\n' >>"$site/.siteman/hugo.toml"
run_logged "$log" "$site" build --baseURL https://example.com/sub/
expect_rc 0 "$log" "build with a user param"
grep -q 'name=ext-shared content="user"' "$html" || fail "the site config did not win"
grep -q 'name=ext-param content="from-alpha"' "$html" || fail "the site config dropped a different extension param"
pass "the site config wins over the extension config and keeps the other extension keys"

# --- check: clean run, then a failing check hook ----------------------------
: >"$ORDER_LOG"
run_logged "$log" "$site" check
expect_rc 0 "$log" "check with extensions"
want="alpha|pre-build beta|pre-build alpha|post-build beta|post-build alpha|check beta|check "
[ "$(stages)" = "$want" ] || fail "check hooks ran as: $(stages)"
pass "check runs pre-build, post-build, and check hooks in order"

: >"$ORDER_LOG"
FAIL_AT=alpha:check run_logged "$log" "$site" check
expect_rc 1 "$log" "check with a failing check hook"
expect_log "$log" "extension 'alpha' failed at stage 'check' (exit 7)" "failing check hook"
expect_log "$log" "checks FAILED" "failing check hook"
[ "$(stages)" = "$want" ] || fail "a failing check hook stopped the other hooks: $(stages)"
pass "a failing check hook makes siteman-check exit 1 and the other check hooks still run"

: >"$ORDER_LOG"
FAIL_AT=beta:post-build run_logged "$log" "$site" check
expect_rc 1 "$log" "check with a failing post-build hook"
expect_log "$log" "skipping extension check hooks" "failing post-build hook in check"
pass "a failing post-build hook fails siteman-check and skips the check hooks"

# --- a failing hook stops the build -----------------------------------------
# Outside siteman-check a failing hook is a fault: exit 2. In siteman-check it is
# a finding: exit 1.
rm -rf "$site/.siteman/public"
: >"$ORDER_LOG"
FAIL_AT=alpha:pre-build run_logged "$log" "$site" build
expect_rc 2 "$log" "build with a failing pre-build hook"
expect_log "$log" "extension 'alpha' failed at stage 'pre-build' (exit 7)" "failing pre-build hook"
expect_log "$log" "pre-build hook failed; build stopped" "failing pre-build hook"
[ "$(stages)" = "alpha|pre-build " ] || fail "later hooks ran after a failing pre-build hook: $(stages)"
[ ! -e "$site/.siteman/public/index.html" ] || fail "Hugo ran after a failing pre-build hook"
FAIL_AT=beta:pre-build run_logged "$log" "$site" check
expect_rc 1 "$log" "check with a failing pre-build hook"
expect_log "$log" "build failed" "check with a failing pre-build hook"
FAIL_AT=alpha:post-build run_logged "$log" "$site" build
expect_rc 2 "$log" "build with a failing post-build hook"
pass "a failing pre-build hook stops the build; a failing post-build hook fails it"

# --- serve runs the pre-build hooks once ------------------------------------
: >"$ORDER_LOG"
FAIL_AT=alpha:pre-build run_logged "$log" "$site" serve
expect_rc 2 "$log" "serve with a failing pre-build hook"
expect_log "$log" "server not started" "serve with a failing pre-build hook"
rc=0
timeout 8 bash -c "cd '$site' && bash '$SITEMAN_ROOT/scripts/siteman-serve.sh' --port 0 --disableLiveReload" >"$log" 2>&1 || rc=$?
[ "$rc" -eq 124 ] || {
  cat "$log" >&2
  fail "serve did not keep running (exit $rc)"
}
[ "$(stages)" = "alpha|pre-build alpha|pre-build beta|pre-build " ] || fail "serve hooks ran as: $(stages)"
pass "serve runs the pre-build hooks before it starts and stops on a failure"

# --- clean removes the extension state --------------------------------------
[ -f "$site/.siteman/ext/alpha/init.marker" ] || fail "no extension state to clean"
: >"$ORDER_LOG"
FAIL_AT=beta:clean run_logged "$log" "$site" clean
expect_rc 2 "$log" "clean with a failing clean hook"
[ ! -e "$site/.siteman/ext" ] || fail "clean left .siteman/ext/ after a failing clean hook"
[ ! -e "$site/.siteman/public" ] || fail "clean left public/ after a failing clean hook"
[ "$(stages)" = "alpha|clean beta|clean " ] || fail "clean hooks ran as: $(stages)"
grep -q 'init.marker' "$ORDER_LOG.clean" || fail "a clean hook did not see the extension state"
run_logged "$log" "$site" clean
expect_rc 0 "$log" "clean"
[ -f "$site/.siteman/hugo.toml" ] || fail "clean removed the config"
pass "clean runs the clean hooks first, removes .siteman/ext/, and reports a failing hook"

# --- the Hugo version check -------------------------------------------------
stub="$scratch/stub"
mkdir -p "$stub"
printf '#!/usr/bin/env bash\necho "hugo v0.100.0+extended linux/amd64"\n' >"$stub/hugo"
chmod +x "$stub/hugo"
for cmd in build check serve; do
  PATH="$stub:$PATH" run_logged "$log" "$site" "$cmd"
  expect_rc 2 "$log" "$cmd with an old Hugo"
  expect_log "$log" "Hugo 0.100.0 is too old" "$cmd with an old Hugo"
  expect_log "$log" "0.158.0 or newer" "$cmd with an old Hugo"
done
printf '#!/usr/bin/env bash\necho "hugo v0.170.0 linux/amd64"\n' >"$stub/hugo"
PATH="$stub:$PATH" run_logged "$log" "$site" build
expect_rc 2 "$log" "build with a non-extended Hugo"
expect_log "$log" "not the extended build" "build with a non-extended Hugo"
printf '#!/usr/bin/env bash\necho "hugo v0.158.0+extended linux/amd64"\nexit 0\n' >"$stub/hugo"
(
  # shellcheck source=../module/lib/common.sh
  source "$SITEMAN_ROOT/lib/common.sh"
  PATH="$stub:$PATH" siteman_require_hugo
) || fail "the minimum version was refused"
pass "build, check, and serve refuse an old or non-extended Hugo; the minimum version passes"

echo "ALL EXTENSION CASES PASSED"
