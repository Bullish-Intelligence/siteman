#!/usr/bin/env bash
# Command-line behavior: --help, unknown flags, siteman_sync side effects.
set -euo pipefail

# shellcheck source=helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

log="$scratch/out.log"
empty="$scratch/not-a-site"
mkdir -p "$empty"

# --- --help and -h work in every command, even outside a site -------------
for cmd in init new serve build sync clean check hugo root publish-dir; do
  for flag in --help -h; do
    run_logged "$log" "$empty" "$cmd" "$flag"
    expect_rc 0 "$log" "siteman-$cmd $flag"
    expect_log "$log" "usage: siteman-$cmd" "siteman-$cmd $flag"
  done
done
pass "every command prints usage for --help and -h and exits 0"

# --- unknown flags are rejected where the command does not pass them on ---
site="$scratch/site"
new_site "$site"
for cmd in init new sync clean check; do
  run_logged "$log" "$site" "$cmd" --bogus
  expect_rc 3 "$log" "siteman-$cmd --bogus"
  expect_log "$log" "usage: siteman-$cmd" "siteman-$cmd --bogus"
done
for cmd in sync clean check; do
  run_logged "$log" "$site" "$cmd" extra
  expect_rc 3 "$log" "siteman-$cmd extra"
done
pass "init, new, sync, clean, and check reject unknown arguments with exit 3"

# build and serve pass their flags to hugo, so hugo judges them.
run_logged "$log" "$site" build --bogus-hugo-flag
[ "$rc" -ne 0 ] || fail "build accepted a flag hugo does not know"
expect_log "$log" "bogus-hugo-flag" "build --bogus-hugo-flag"
pass "build passes unknown flags to hugo, which rejects them"

# --- siteman_sync leaves the caller's directory alone ---------------------
mkdir -p "$site/content/posts"
cwd_after="$(
  cd "$site/content/posts"
  # shellcheck source=../module/lib/common.sh
  source "$SITEMAN_ROOT/lib/common.sh"
  siteman_sync
  pwd
)"
[ "$cwd_after" = "$site/content/posts" ] || fail "siteman_sync changed the directory to $cwd_after"
pass "siteman_sync does not change the caller's directory"

# --- a failed sync is an error, even when the caller turned off set -e ----
remote="$scratch/remote"
new_site "$remote"
sed -i 's|^theme = .*|theme = ["github.com/example/no-such-theme", "siteman-default"]|' "$remote/.siteman/hugo.toml"
rc=0
(
  cd "$remote"
  # shellcheck source=../module/lib/common.sh
  source "$SITEMAN_ROOT/lib/common.sh"
  set +e
  siteman_sync
) >"$log" 2>&1 || rc=$?
[ "$rc" -ne 0 ] || fail "siteman_sync hid a module failure"
pass "siteman_sync returns non-zero when module resolution fails"

# --- a stale _vendor/ snapshot triggers a warning, not a network fetch ----
rm -f "$remote/go.mod" "$remote/go.sum"
mkdir -p "$remote/_vendor"
printf '# github.com/example/other-theme v1.0.0\n' >"$remote/_vendor/modules.txt"
run_logged "$log" "$remote" sync
expect_rc 0 "$log" "sync with a vendored snapshot"
expect_log "$log" "github.com/example/no-such-theme" "stale _vendor warning"
expect_log "$log" "hugo mod vendor" "stale _vendor warning"
[ ! -e "$remote/go.mod" ] || fail "sync fetched modules although _vendor/ exists"
printf '# github.com/example/no-such-theme v1.0.0\n' >"$remote/_vendor/modules.txt"
run_logged "$log" "$remote" sync
expect_rc 0 "$log" "sync with a current snapshot"
if grep -q 'warning' "$log"; then
  cat "$log" >&2
  fail "sync warned although _vendor/ lists the theme"
fi
pass "a theme missing from _vendor/ warns; a listed theme does not"

echo "ALL CLI CASES PASSED"
