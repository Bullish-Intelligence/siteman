#!/usr/bin/env bash
# Consumer smoke test: import module/ the way a consumer does and run the real
# devenv wrappers. NOT part of `ci`: it evaluates a second devenv, so it needs
# the Nix store to hold the pinned nixpkgs (it reuses the repo's devenv.lock) and
# takes tens of seconds. Run it by hand before a release:
#
#   devenv shell -- bash tests/smoke-consumer.sh
set -euo pipefail

# shellcheck source=helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

consumer="$scratch/consumer"
mkdir -p "$consumer"
cp "$repo_root/devenv.lock" "$consumer/devenv.lock"
# devenv only imports paths inside the project, so copy the module in.
cp -r "$repo_root/module" "$consumer/siteman-module"
chmod -R u+w "$consumer/siteman-module"
cat >"$consumer/devenv.yaml" <<YAML
inputs:
  nixpkgs:
    url: github:cachix/devenv-nixpkgs/rolling
imports:
  - ./siteman-module
YAML
printf '{ ... }: { }\n' >"$consumer/devenv.nix"

# The wrappers set SITEMAN_ROOT themselves; do not leak the test's value.
unset SITEMAN_ROOT

run() {
  (cd "$consumer" && devenv shell -- "$@")
}

run bash -c '
  set -euo pipefail
  siteman-init
  siteman-new posts/smoke
  siteman-build
  test -s public/index.html
  siteman-check
  siteman-clean
  test ! -e public
' || fail "the consumer wrappers failed"
pass "init, new, build, check, and clean work through the module wrappers"

echo "CONSUMER SMOKE TEST PASSED"
