#!/usr/bin/env bash
# siteman-check deploy pass: each broken workflow rule must fail the check.
# tests/test-deploy.sh covers the scaffold and the publishDir mismatch.
set -euo pipefail

# shellcheck source=helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

template="$SITEMAN_ROOT/templates/deploy/github-pages.yml"
site="$scratch/site"
new_site "$site"
mock_github_pages
github_origin "$site"
in_site "$site" init --deploy=github-pages >/dev/null
workflow="$site/.github/workflows/siteman-deploy-github-pages.yml"
log="$scratch/check.log"

# mutate <sed-expression> <expected-message> <what>: edit a fresh copy of the
# template, run siteman-check, and expect exit 1 with the message in the log.
mutate() {
  local expr="$1" message="$2" what="$3"
  cp "$template" "$workflow"
  chmod u+w "$workflow"
  sed -i -E "$expr" "$workflow"
  if cmp -s "$template" "$workflow"; then
    fail "$what: the sed expression changed nothing"
  fi
  run_logged "$log" "$site" check
  expect_rc 1 "$log" "$what"
  expect_log "$log" "$message" "$what"
  pass "$what"
}

run_logged "$log" "$site" check
expect_rc 0 "$log" "unmodified workflow"
pass "the unmodified workflow passes"

mutate '/^  contents: read$/d' 'required permission is missing: contents' \
  "a missing contents: read permission fails"
mutate '/^  pages: write$/d' 'required permission is missing: pages' \
  "a missing pages: write permission fails"
mutate 's/^  id-token: write$/  id-token: read/' 'required permission is missing: id-token' \
  "a wrong id-token permission fails"

mutate 's/cancel-in-progress: false/cancel-in-progress: true/' 'cancel-in-progress must be false' \
  "cancel-in-progress: true fails"
mutate '/cancel-in-progress/d' 'cancel-in-progress must be false' \
  "a missing cancel-in-progress fails"

mutate 's/include-hidden-files: true/include-hidden-files: false/' 'upload must include hidden files' \
  "include-hidden-files: false fails"
mutate '/include-hidden-files/d' 'upload must include hidden files' \
  "a missing include-hidden-files fails"

mutate 's|--baseURL "\$\{\{ steps.pages.outputs.base_url \}\}/"||' 'build must pass configure-pages base_url' \
  "a build step without --baseURL fails"
mutate 's|steps.pages.outputs.base_url|steps.pages.outputs.other|' 'build must pass configure-pages base_url' \
  "a --baseURL that ignores the configure-pages output fails"

mutate 's|path: \./\.siteman/public|path: ./dist|' 'does not match publishDir' \
  "a wrong artifact path fails"

mutate 's/^    runs-on: .*$/    runs-on-typo: ubuntu-latest/' 'actionlint reported a workflow error' \
  "an invalid workflow fails actionlint"

# A user-owned workflow (no marker) is still checked once its name matches.
cp "$template" "$workflow"
tail -n +2 "$workflow" >"$scratch/user-owned.yml"
mv "$scratch/user-owned.yml" "$workflow"
run_logged "$log" "$site" check
expect_rc 0 "$log" "user-owned but valid workflow"
pass "a valid workflow without the ownership marker passes"

echo "ALL DEPLOY CHECK CASES PASSED"
