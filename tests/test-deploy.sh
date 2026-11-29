#!/usr/bin/env bash
# Exercise GitHub Pages scaffolding and its build checks in scratch sites.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export SITEMAN_ROOT="${SITEMAN_ROOT:-$repo_root/module}"
export GOPROXY=off

template="$SITEMAN_ROOT/templates/deploy/github-pages.yml"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

pass() {
  echo "PASS: $*"
}

init_at() {
  local site="$1"
  shift
  (cd "$site" && bash "$SITEMAN_ROOT/scripts/siteman-init.sh" "$@")
}

build_at() {
  local site="$1"
  shift
  (cd "$site" && bash "$SITEMAN_ROOT/scripts/siteman-build.sh" "$@")
}

normalize_path() {
  local path="$1"
  path="${path#./}"
  while [ "${path%/}" != "$path" ]; do
    path="${path%/}"
  done
  printf '%s\n' "$path"
}

site="$scratch/scaffold"
mkdir -p "$site"
init_at "$site" --deploy=github-pages >/dev/null
workflow="$site/.github/workflows/siteman-deploy-github-pages.yml"
[ -f "$workflow" ] || fail "deploy workflow was not created"
[ "$(head -n 1 "$workflow")" = '# siteman-managed: deploy/github-pages v1' ] || fail "ownership marker is missing"
[ -w "$workflow" ] || fail "scaffolded workflow is not writable"
actionlint "$workflow" || fail "scaffolded workflow failed actionlint"
pass "fresh scaffold writes a marked, writable, valid workflow"

before="$(cksum <"$workflow")"
output="$(init_at "$site" --deploy github-pages)"
after="$(cksum <"$workflow")"
[ "$before" = "$after" ] || fail "current workflow changed on re-run"
[ ! -e "$workflow.siteman-new" ] || fail "current workflow created a sidecar"
printf '%s\n' "$output" | grep -q 'already current' || fail "re-run did not report current state"
pass "re-run is a no-op"

printf '\n# user edit\n' >>"$workflow"
cp "$workflow" "$scratch/workflow.before-drift"
init_at "$site" --deploy=github-pages >/dev/null
cmp -s "$workflow" "$scratch/workflow.before-drift" || fail "drift overwrote the user's workflow"
cmp -s "$workflow.siteman-new" "$template" || fail "drift sidecar does not contain the current template"
[ -w "$workflow.siteman-new" ] || fail "drift sidecar is not writable"
pass "drift preserves the workflow and writes a writable sidecar"

init_at "$site" --deploy=github-pages --force >/dev/null
cmp -s "$workflow" "$template" || fail "--force did not restore the template"
[ ! -e "$workflow.siteman-new" ] || fail "--force left the drift sidecar"
pass "--force restores the template and removes the sidecar"

tail -n +2 "$workflow" >"$scratch/workflow.user-owned"
mv "$scratch/workflow.user-owned" "$workflow"
cp "$workflow" "$scratch/workflow.before-handoff"
output="$(init_at "$site" --deploy=github-pages --force)"
cmp -s "$workflow" "$scratch/workflow.before-handoff" || fail "marker removal did not hand off ownership"
[ ! -e "$workflow.siteman-new" ] || fail "user-owned workflow created a sidecar"
printf '%s\n' "$output" | grep -q 'user-owned' || fail "ownership handoff was not reported"
pass "removing the marker hands off ownership, including with --force"

invalid="$scratch/invalid"
mkdir -p "$invalid"
if init_at "$invalid" --deploy=nope >/dev/null 2>&1; then
  fail "unsupported target returned success"
fi
[ ! -e "$invalid/.github" ] || fail "unsupported target wrote files"
[ ! -e "$invalid/.siteman" ] || fail "unsupported target initialized a site"
pass "unsupported targets fail without writing files"

existing="$scratch/existing"
mkdir -p "$existing"
init_at "$existing" >/dev/null
printf '\n# preserve this user setting\n' >>"$existing/.siteman/hugo.toml"
before="$(cksum <"$existing/.siteman/hugo.toml")"
init_at "$existing" --deploy=github-pages >/dev/null
after="$(cksum <"$existing/.siteman/hugo.toml")"
[ "$before" = "$after" ] || fail "deploy-only init changed hugo.toml"
[ -f "$existing/.github/workflows/siteman-deploy-github-pages.yml" ] || fail "deploy-only init did not create the workflow"
pass "deploy-only init leaves an existing site's config unchanged"

artifact_path="$(awk '
  /uses:[[:space:]]*actions\/upload-pages-artifact@/ { in_upload = 1; next }
  in_upload && /^[[:space:]]*-[[:space:]]/ { exit }
  in_upload && /^[[:space:]]*path:[[:space:]]*/ {
    sub(/^[[:space:]]*path:[[:space:]]*/, "")
    gsub(/^"|"$/, "")
    print
    exit
  }
' "$template")"
publish_dir="$(sed -nE 's/^[[:space:]]*publishDir[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' "$SITEMAN_ROOT/templates/hugo.toml" | head -n 1)"
[ "$(normalize_path "$artifact_path")" = "$(normalize_path ".siteman/$publish_dir")" ] || fail "artifact path does not match the shipped publishDir"
pass "artifact path matches the shipped publishDir"

build_site="$scratch/build"
mkdir -p "$build_site"
init_at "$build_site" >/dev/null
build_at "$build_site" --baseURL https://example.github.io/demo/ >/dev/null
[ -s "$build_site/.siteman/public/sitemap.xml" ] || fail "build did not write sitemap.xml"
grep -Fq 'https://example.github.io/demo/' "$build_site/.siteman/public/sitemap.xml" || fail "sitemap does not use the Pages subpath baseURL"
if grep -Fq 'example.com' "$build_site/.siteman/public/sitemap.xml"; then
  fail "sitemap still contains the default example.com baseURL"
fi
pass "Pages project subpath appears in the built sitemap"

mkdir -p "$build_site/.siteman/static/.well-known"
printf 'probe\n' >"$build_site/.siteman/static/.well-known/probe.txt"
build_at "$build_site" --baseURL https://example.github.io/demo/ >/dev/null
[ -f "$build_site/.siteman/public/.well-known/probe.txt" ] || fail "Hugo did not copy static/.well-known"
grep -Eq '^[[:space:]]*include-hidden-files:[[:space:]]*true[[:space:]]*$' "$template" || fail "workflow does not upload hidden files"
pass "hidden static files reach public and the workflow uploads them"

check_site="$scratch/check"
mkdir -p "$check_site"
init_at "$check_site" >/dev/null
init_at "$check_site" --deploy=github-pages >/dev/null
(cd "$check_site" && bash "$SITEMAN_ROOT/scripts/siteman-check.sh") >"$scratch/check-good.log" 2>&1 || {
  cat "$scratch/check-good.log" >&2
  fail "siteman-check rejected a valid deploy workflow"
}
grep -q 'confirm Settings → Pages' "$scratch/check-good.log" || fail "deploy check did not report the manual Pages setting"
sed -i 's/^publishDir.*/publishDir = "elsewhere"/' "$check_site/.siteman/hugo.toml"
if (cd "$check_site" && bash "$SITEMAN_ROOT/scripts/siteman-check.sh") >"$scratch/check-bad.log" 2>&1; then
  fail "siteman-check accepted a mismatched publishDir"
fi
grep -q 'does not match publishDir' "$scratch/check-bad.log" || fail "publishDir mismatch was not reported"
pass "siteman-check accepts a valid workflow and rejects a mismatched publishDir"

echo "ALL DEPLOY CASES PASSED"
