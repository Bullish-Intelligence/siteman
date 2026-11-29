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
# One extension: a pre-build hook, a check hook, a theme component, Hugo config,
# and a .gitignore line. This proves that the devenv options render and that
# the wrappers export SITEMAN_EXTENSIONS_DIR.
mkdir -p "$consumer/ext-theme/layouts/partials/siteman"
printf '<meta name="smoke-ext" content="{{ site.Params.smoke }}">\n' \
  >"$consumer/ext-theme/layouts/partials/siteman/head-extra.html"
cat >"$consumer/devenv.nix" <<'NIX'
{ ... }:
{
  siteman.extensions.smoke = {
    hooks.pre-build = ''
      printf 'pre-build\n' >"$SITEMAN_EXT_DIR/pre-build.marker"
    '';
    hooks.check = ''
      test -f "$SITEMAN_EXT_DIR/pre-build.marker"
    '';
    themes.smoke-theme = ./ext-theme;
    hugoConfig.params.smoke = "from-extension";
    gitignore = [ "/smoke-output/" ];
  };
}
NIX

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
  test -s .siteman/public/index.html
  siteman-check
  siteman-clean
  test ! -e .siteman/public
  test ! -e .siteman/ext
' || fail "the consumer wrappers failed"
pass "init, new, build, check, and clean work through the module wrappers"

run bash -c '
  set -euo pipefail
  grep -qxF "/smoke-output/" .gitignore
  grep -qF "\"smoke-theme\", \"siteman-default\"" .siteman/hugo.toml
  siteman-build
  grep -q "name=smoke-ext content=\"from-extension\"" .siteman/public/index.html
  test -f .siteman/ext/smoke/pre-build.marker
  test "$(siteman-root)" = "$PWD"
  test "$(siteman-publish-dir)" = "$PWD/.siteman/public"
' || fail "the consumer extension failed"
pass "an extension declared in devenv.nix renders and takes effect"

echo "CONSUMER SMOKE TEST PASSED"
