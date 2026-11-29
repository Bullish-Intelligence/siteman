#!/usr/bin/env bash
# A custom publishDir: build, check, and clean must all follow it.
set -euo pipefail

# shellcheck source=helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

log="$scratch/out.log"
site="$scratch/site"
new_site "$site"

# The default output stays inside .siteman/.
run_logged "$log" "$site" build
expect_rc 0 "$log" "default build"
expect_log "$log" "built into ./.siteman/public" "default build"
[ -f "$site/.siteman/public/index.html" ] || fail "default build did not write public/index.html"
run_logged "$log" "$site" clean
expect_rc 0 "$log" "default clean"
[ ! -e "$site/.siteman/public" ] || fail "default clean left public/"
pass "the default publishDir stays inside .siteman/"

# Switch to a nested custom directory.
sed -i 's|^publishDir.*|publishDir = "out/site"|' "$site/.siteman/hugo.toml"

run_logged "$log" "$site" build
expect_rc 0 "$log" "custom build"
expect_log "$log" "built into ./.siteman/out/site" "custom build"
[ -f "$site/.siteman/out/site/index.html" ] || fail "build did not write out/site/index.html"
[ ! -e "$site/.siteman/public" ] || fail "build still wrote public/"
pass "build writes to the custom publishDir and reports it"

# check must test out/site, not public/: plant a broken link only there.
run_logged "$log" "$site" check
expect_rc 0 "$log" "custom check"
expect_log "$log" "out/site" "custom check"
write_post "$site" bad '## Bad

A [broken link](/missing/) here.'
run_logged "$log" "$site" check
expect_rc 1 "$log" "custom check with a broken link"
expect_log "$log" "target does not exist" "custom check with a broken link"
[ ! -e "$site/.siteman/public" ] || fail "check created public/"
rm "$site/.siteman/content/posts/bad.md"
pass "check tests the custom publishDir and finds broken links in it"

# An absolute publishDir inside the site works too.
sed -i "s|^publishDir.*|publishDir = \"$site/abs-out\"|" "$site/.siteman/hugo.toml"
run_logged "$log" "$site" check
expect_rc 0 "$log" "absolute publishDir check"
[ -f "$site/abs-out/index.html" ] || fail "absolute publishDir was not built"
pass "check and build accept an absolute publishDir"
rm -rf "$site/abs-out"
sed -i 's|^publishDir.*|publishDir = "out/site"|' "$site/.siteman/hugo.toml"

# clean removes the custom directory and leaves content and config alone.
run_logged "$log" "$site" build
mkdir -p "$site/.siteman/public" "$site/.siteman/out/keep"
printf 'x\n' >"$site/.siteman/public/stale.txt"
printf 'x\n' >"$site/.siteman/out/keep/file.txt"
run_logged "$log" "$site" clean
expect_rc 0 "$log" "custom clean"
[ ! -e "$site/.siteman/out/site" ] || fail "clean left the custom publishDir"
[ -f "$site/.siteman/out/keep/file.txt" ] || fail "clean removed a sibling of the publishDir"
[ -f "$site/.siteman/public/stale.txt" ] || fail "clean removed public/ although publishDir points elsewhere"
[ -f "$site/.siteman/content/posts/hello-world.md" ] || fail "clean removed content"
[ -f "$site/.siteman/hugo.toml" ] || fail "clean removed config"
pass "clean removes only the custom publishDir"

# clean must not remove a publishDir outside the site root.
outside="$scratch/outside-out"
mkdir -p "$outside"
printf 'x\n' >"$outside/file.txt"
sed -i "s|^publishDir.*|publishDir = \"$outside\"|" "$site/.siteman/hugo.toml"
run_logged "$log" "$site" clean
expect_rc 0 "$log" "clean with an outside publishDir"
expect_log "$log" "not inside the site root" "clean with an outside publishDir"
[ -f "$outside/file.txt" ] || fail "clean removed a directory outside the site root"
pass "clean refuses to remove a publishDir outside the site root"

# Clean must keep the hidden source directory and the repository root.
sed -i 's|^publishDir.*|publishDir = "."|' "$site/.siteman/hugo.toml"
run_logged "$log" "$site" clean
expect_log "$log" "site source directory" "clean with publishDir ."
[ -f "$site/.siteman/content/posts/hello-world.md" ] || fail "clean removed the site root"
pass "clean never removes the hidden source directory"
sed -i 's|^publishDir.*|publishDir = ".."|' "$site/.siteman/hugo.toml"
run_logged "$log" "$site" clean
expect_rc 0 "$log" "clean with publishDir .."
expect_log "$log" "not inside the site root" "clean with publishDir .."
[ -f "$site/.siteman/content/posts/hello-world.md" ] || fail "clean removed the repository root"
pass "clean never removes the repository root"

echo "ALL PUBLISHDIR CASES PASSED"
