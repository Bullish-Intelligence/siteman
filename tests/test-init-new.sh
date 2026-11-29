#!/usr/bin/env bash
# siteman-init (idempotence, --force, .gitignore, nested sites) and siteman-new.
set -euo pipefail

# shellcheck source=helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

log="$scratch/out.log"

# --- init: fresh scaffold, then idempotence -------------------------------
site="$scratch/site"
new_site "$site"
for f in .siteman/hugo.toml .siteman/htmltest.yml .siteman/markdownlint.yaml \
  .siteman/vale.ini .siteman/archetypes/default.md \
  .siteman/themes/siteman-default/theme.toml .siteman/content/posts/hello-world.md .siteman/content/_index.md \
  .siteman/content/docs/_index.md .siteman/content/docs/getting-started.md .gitignore; do
  [ -f "$site/$f" ] || fail "init did not create $f"
done
[ -w "$site/.siteman/hugo.toml" ] || fail "scaffolded hugo.toml is not writable"
pass "init scaffolds the config, theme, archetype, and starter content"

# The template turns the docs layout on. Each starter page has a weight and a description.
grep -qE '^\[params\.siteman\]$' "$site/.siteman/hugo.toml" || fail "hugo.toml has no [params.siteman] table"
grep -qE '^[[:space:]]*layout = "docs"' "$site/.siteman/hugo.toml" || fail "hugo.toml does not set layout = docs"
grep -qE '^[[:space:]]*startLevel = 2$' "$site/.siteman/hugo.toml" || fail "hugo.toml has no startLevel"
grep -qE '^[[:space:]]*endLevel = 3$' "$site/.siteman/hugo.toml" || fail "hugo.toml has no endLevel"
grep -qxF 'theme = ["siteman-default"]' "$site/.siteman/hugo.toml" || fail "hugo.toml changed the theme line"
for f in docs/_index.md docs/getting-started.md docs/writing-content.md docs/customizing.md; do
  grep -q '^weight: ' "$site/.siteman/content/$f" || fail "starter page $f has no weight"
  grep -q '^description: ' "$site/.siteman/content/$f" || fail "starter page $f has no description"
done
grep -q 'cards >}}' "$site/.siteman/content/_index.md" || fail "starter home page has no cards"
run_logged "$log" "$site" build
expect_rc 0 "$log" "build of a fresh site"
grep -q '<body class=layout-docs>' "$site/.siteman/public/index.html" || fail "fresh site has no layout-docs body"
grep -q 'class=sidebar-section' "$site/.siteman/public/docs/getting-started/index.html" || fail "fresh site has an empty sidebar"
pass "a fresh site builds with the docs layout and a sidebar"

run_logged "$log" "$site" init
expect_rc 1 "$log" "second init"
expect_log "$log" "already exists" "second init"
pass "init without --force refuses to re-run in a site"

# --- init --force keeps author edits to config and content ----------------
printf '\n# my hugo edit\n' >>"$site/.siteman/hugo.toml"
printf '\n# my lint edit\n' >>"$site/.siteman/markdownlint.yaml"
printf '\nmy edit\n' >>"$site/.siteman/content/posts/hello-world.md"
printf '\nmy theme edit\n' >>"$site/.siteman/themes/siteman-default/theme.toml"
rm "$site/.siteman/archetypes/default.md"
cp "$site/.siteman/markdownlint.yaml" "$scratch/markdownlint.before"
cp "$site/.siteman/content/posts/hello-world.md" "$scratch/hello.before"
cp "$site/.siteman/themes/siteman-default/theme.toml" "$scratch/theme.before"
run_logged "$log" "$site" init --force
expect_rc 0 "$log" "init --force"
grep -q 'my hugo edit' "$site/.siteman/hugo.toml" && fail "--force did not refresh hugo.toml"
cmp -s "$site/.siteman/markdownlint.yaml" "$scratch/markdownlint.before" || fail "--force clobbered markdownlint.yaml"
cmp -s "$site/.siteman/content/posts/hello-world.md" "$scratch/hello.before" || fail "--force clobbered content"
cmp -s "$site/.siteman/themes/siteman-default/theme.toml" "$scratch/theme.before" || fail "--force clobbered the theme copy"
[ -f "$site/.siteman/archetypes/default.md" ] || fail "--force did not restore a missing archetype"
[ -f "$site/.siteman/content/docs/getting-started.md" ] || fail "init --force removed a starter page"
grep -q 'layout = "docs"' "$site/.siteman/hugo.toml" || fail "--force did not restore the template config"
pass "--force refreshes hugo.toml, restores missing files, keeps other edits"

# --- init --force never brings back starter content -----------------------
rm "$site/.siteman/content/docs/customizing.md"
rm -r "$site/.siteman/content/_index.md"
run_logged "$log" "$site" init --force
expect_rc 0 "$log" "second init --force"
[ ! -e "$site/.siteman/content/docs/customizing.md" ] || fail "--force restored a deleted starter page"
[ ! -e "$site/.siteman/content/_index.md" ] || fail "--force restored a deleted home page"
# A site that has its own content gets no starter pages on --force.
own="$scratch/own-site"
mkdir -p "$own/.siteman/content"
printf -- '---\ntitle: Mine\n---\n\nText.\n' >"$own/.siteman/content/mine.md"
run_logged "$log" "$own" init --force
expect_rc 0 "$log" "init --force in a site with content"
[ ! -e "$own/.siteman/content/docs" ] && [ ! -e "$own/.siteman/content/_index.md" ] && [ ! -e "$own/.siteman/content/posts/hello-world.md" ] ||
  fail "--force added starter content to an existing site"
pass "--force never adds or restores starter content"
in_site "$site" init --force >/dev/null

# --- init reports real copy errors (a read-only target dir) ---------------
if [ "$(id -u)" -ne 0 ]; then
  rm "$site/.siteman/archetypes/default.md"
  chmod a-w "$site/.siteman/archetypes"
  run_logged "$log" "$site" init --force
  chmod u+w "$site/.siteman/archetypes"
  [ "$rc" -ne 0 ] || fail "init --force hid a copy error"
  pass "init reports a real copy failure instead of ignoring it"
  in_site "$site" init --force >/dev/null
fi

# --- .gitignore: append once, keep user lines -----------------------------
gi="$scratch/gi-site"
mkdir -p "$gi"
printf 'node_modules/\n/.siteman/public/\n' >"$gi/.gitignore"
in_site "$gi" init >/dev/null
in_site "$gi" init --force >/dev/null
in_site "$gi" init --force >/dev/null
[ "$(grep -cxF '/.siteman/public/' "$gi/.gitignore")" -eq 1 ] || fail ".gitignore has a duplicate /public/"
[ "$(grep -cxF '# siteman' "$gi/.gitignore")" -eq 1 ] || fail ".gitignore has a duplicate header"
[ "$(grep -cxF '/.siteman/.cache/' "$gi/.gitignore")" -eq 1 ] || fail ".gitignore has a duplicate cache entry"
grep -qxF 'node_modules/' "$gi/.gitignore" || fail "init dropped a user .gitignore line"
pass ".gitignore entries are appended once and user lines stay"

# --- nested sites ---------------------------------------------------------
sub="$site/docs/deep"
mkdir -p "$sub"
run_logged "$log" "$sub" init
expect_rc 1 "$log" "init in a subdirectory"
expect_log "$log" "already a siteman site" "init in a subdirectory"
[ ! -e "$sub/.siteman" ] || fail "refused init still created .siteman/"
[ ! -e "$sub/.siteman/content" ] || fail "refused init still created content/"
pass "init in a subdirectory of a site refuses and writes nothing"

run_logged "$log" "$sub" init --deploy=github-pages
expect_rc 1 "$log" "deploy init in a subdirectory"
[ ! -e "$sub/.github" ] || fail "refused deploy init still wrote .github/"
pass "deploy scaffold in a subdirectory of a site refuses too"

run_logged "$log" "$sub" init --force
expect_rc 0 "$log" "init --force in a subdirectory"
[ -d "$sub/.siteman" ] || fail "--force did not create the nested site"
pass "--force creates a nested site on purpose"

# A site that is not inside another site still initializes without --force.
solo="$scratch/solo"
mkdir -p "$solo"
run_logged "$log" "$solo" init
expect_rc 0 "$log" "init outside any site"
pass "init outside any site needs no --force"

# --- init: bad arguments --------------------------------------------------
run_logged "$log" "$solo" init --bogus
expect_rc 3 "$log" "unknown init flag"
pass "init rejects an unknown flag with exit 3"

# --- new ------------------------------------------------------------------
n="$scratch/new-site"
new_site "$n"
run_logged "$log" "$n" new posts/first-post
expect_rc 0 "$log" "new"
[ -f "$n/.siteman/content/posts/first-post.md" ] || fail "new did not create content/posts/first-post.md"
grep -q '^title: ' "$n/.siteman/content/posts/first-post.md" || fail "new did not apply the archetype"
grep -q '^weight: ' "$n/.siteman/content/posts/first-post.md" || fail "the archetype has no weight"
grep -q '^description: ' "$n/.siteman/content/posts/first-post.md" || fail "the archetype has no description"
pass "new creates a file from the archetype"

run_logged "$log" "$n" new posts/second-post.md
expect_rc 0 "$log" "new with .md suffix"
[ -f "$n/.siteman/content/posts/second-post.md" ] || fail "new with .md created the wrong path"
[ ! -e "$n/.siteman/content/posts/second-post.md.md" ] || fail "new doubled the .md suffix"
pass "new accepts an explicit .md suffix"

mkdir -p "$n/.siteman/content/posts" "$n/.siteman/static/deep"
run_logged "$log" "$n/.siteman/static/deep" new posts/from-subdir
expect_rc 0 "$log" "new from a subdirectory"
[ -f "$n/.siteman/content/posts/from-subdir.md" ] || fail "new from a subdirectory missed content/posts/from-subdir.md"
[ ! -e "$n/.siteman/static/deep/content" ] || fail "new from a subdirectory wrote under the cwd"
pass "new works from a subdirectory of the site"

run_logged "$log" "$n" new posts/first-post
[ "$rc" -ne 0 ] || fail "new overwrote an existing file"
pass "new does not overwrite an existing file"

run_logged "$log" "$n" new
expect_rc 3 "$log" "new without a path"
run_logged "$log" "$n" new --bogus
expect_rc 3 "$log" "new with an unknown flag"
pass "new rejects a missing path and unknown flags with exit 3"

echo "ALL INIT/NEW CASES PASSED"
