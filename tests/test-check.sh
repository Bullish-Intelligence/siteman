#!/usr/bin/env bash
# siteman-check: a clean site passes; each kind of problem exits 1.
set -euo pipefail

# shellcheck source=helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

# Front matter supplies the title, so post bodies use "##" to avoid MD025.
site="$scratch/site"
new_site "$site"
log="$scratch/check.log"

run_logged "$log" "$site" check
expect_rc 0 "$log" "clean site"
expect_log "$log" "all checks passed" "clean site"
pass "a clean site exits 0"

write_post "$site" bad-link '## Bad link

A [broken link](/does-not-exist/) here.'
run_logged "$log" "$site" check
expect_rc 1 "$log" "broken internal link"
expect_log "$log" "target does not exist" "broken internal link"
expect_log "$log" "checks FAILED" "broken internal link"
pass "a broken internal link exits 1"

write_post "$site" bad-link '## Fixed

No link here.'
run_logged "$log" "$site" check
expect_rc 0 "$log" "fixed link"
pass "removing the broken link restores exit 0"

# MD001: heading levels must increase by one.
write_post "$site" bad-markdown '## Top

#### Skipped a level'
run_logged "$log" "$site" check
expect_rc 1 "$log" "markdownlint error"
expect_log "$log" "MD001" "markdownlint error"
pass "a markdownlint error exits 1"
rm "$site/.siteman/content/posts/bad-markdown.md"

# Vale.Repetition is an error-level rule in the built-in Vale style.
write_post "$site" bad-prose '## Prose

This sentence has a repeated repeated word.'
run_logged "$log" "$site" check
expect_rc 1 "$log" "vale error"
expect_log "$log" "Repetition" "vale error"
pass "a vale error exits 1"
rm "$site/.siteman/content/posts/bad-prose.md"

# Every check runs even when an earlier one fails: lint error plus broken link.
write_post "$site" both '## Both

#### Skipped

[gone](/gone/)'
run_logged "$log" "$site" check
expect_rc 1 "$log" "lint plus link failure"
expect_log "$log" "MD001" "lint plus link failure"
expect_log "$log" "target does not exist" "lint plus link failure"
pass "one run reports both lint and link problems"
rm "$site/.siteman/content/posts/both.md"

# A site without content/ skips lint and still builds and checks links.
rm -rf "$site/.siteman/content"
run_logged "$log" "$site" check
expect_rc 0 "$log" "site without content/"
expect_log "$log" "no .siteman/content/ directory" "site without content/"
pass "a site without content/ skips lint and passes"

# A failed build is a fault: exit 2 before the link check.
mkdir -p "$site/.siteman/content"
printf 'this = is not [valid toml\n' >"$site/.siteman/hugo.toml"
run_logged "$log" "$site" check
expect_rc 2 "$log" "broken hugo.toml"
pass "a build failure exits 2"

echo "ALL CHECK CASES PASSED"
