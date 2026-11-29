{ pkgs, ... }:

# Dev environment for working ON siteman itself.
# The importable module that consumers use lives in ./module.

{
  packages = [
    pkgs.git
    pkgs.shellcheck
    pkgs.shfmt
    pkgs.hugo # for manual end-to-end testing + the `ci` demo build
    pkgs.go
    # siteman-check's toolchain, so `ci` can run it against the working-tree
    # module directly (the module ships these for consumers too).
    pkgs.htmltest
    pkgs.markdownlint-cli2
    pkgs.vale
    pkgs.actionlint # lint the GitHub Actions workflows
  ];

  # Glob of every shell script we lint/format.
  env.SITEMAN_SH = "module/lib/*.sh module/scripts/*.sh examples/*/.siteman/*.sh tests/*.sh";

  # Lint every shell script in the module, examples, and deploy harness.
  scripts.lint.exec = ''
    # shellcheck disable=SC2086
    shellcheck -x --source-path=SCRIPTDIR $SITEMAN_SH
  '';

  # Format the shell scripts in place.
  scripts.fmt.exec = ''
    # shellcheck disable=SC2086
    shfmt -w -i 2 -ci $SITEMAN_SH
  '';

  # Format CHECK (no writes): fails if anything is unformatted. Used by `ci`.
  scripts.fmt-check.exec = ''
    # shellcheck disable=SC2086
    shfmt -d -i 2 -ci $SITEMAN_SH
  '';

  # Local CI — the same offline suite a CI runner should gate on. Runs the
  # working-tree module straight against examples/demo (no devenv nesting, no
  # --refresh-eval-cache lag): format check, shellcheck, then an offline
  # siteman-default docs build + siteman-check, then the offline deploy harness.
  scripts.ci.exec = ''
    set -euo pipefail
    cd "$DEVENV_ROOT"

    echo "── format check (shfmt) ──"
    fmt-check

    echo "── shellcheck ──"
    lint

    echo "── demo end-to-end (siteman-default docs build + siteman-check) ──"
    export SITEMAN_ROOT="$DEVENV_ROOT/module"
    (
      cd examples/demo
      bash "$SITEMAN_ROOT/scripts/siteman-init.sh" --force >/dev/null
      export GOPROXY=off
      bash "$SITEMAN_ROOT/scripts/siteman-build.sh" >/dev/null
      grep -qF 'layout-docs' .siteman/public/index.html
      grep -qF 'home-hero' .siteman/public/index.html
      grep -qF 'card-grid' .siteman/public/index.html
      grep -qF 'docs-sidebar' .siteman/public/guides/theming/index.html
      grep -qF 'heading-anchor' .siteman/public/guides/theming/index.html
      bash "$SITEMAN_ROOT/scripts/siteman-check.sh"
    )

    echo "── deploy harness (scratch site + real build) ──"
    bash tests/test-deploy.sh

    echo "── workflow lint (actionlint) ──"
    actionlint .github/workflows/*.yml

    echo "── command tests ──"
    for t in test-check test-init-new test-publishdir test-deploy-checks test-cli test-extensions test-layout test-theme; do
      echo "· $t"
      bash "tests/$t.sh"
    done
    # tests/smoke-consumer.sh is not run here: it nests a second devenv.

    echo "✓ ci passed"
  '';

  # Theme-matrix integration: build the demo site against PaperMod / hugo-coder
  # / Syna / terminal. Offline by default — examples/themed ships a committed _vendor/
  # snapshot, so this needs no network (delete _vendor/ to fetch themes live).
  # Kept out of `ci` because it nests a second devenv for the example shell.
  scripts.ci-themed.exec = ''
    set -euo pipefail
    cd "$DEVENV_ROOT/examples/themed"
    exec devenv shell --refresh-eval-cache -- bash .siteman/test-themes.sh
  '';

  enterShell = ''
    echo "siteman dev shell — importable module is ./module"
    echo "  lint        shellcheck the scripts"
    echo "  fmt         shfmt the scripts (fmt-check to verify only)"
    echo "  ci          full offline CI: fmt-check + lint + demo build + actionlint + tests"
    echo "  ci-themed   theme-matrix integration test (offline via vendored themes)"
  '';

  # `devenv test` runs the offline CI suite.
  enterTest = ''
    ci
  '';

  # https://devenv.sh/tasks/
  #
  # Testee runs `setup:*` once, then the standard tasks (check:*, test:*).
  # Every task declares `input.testee`, so Testee can reuse a verdict when a commit
  # changes none of its inputs. Run `testee doctor` after any edit to this table.
  # devman's `base` group calls `base:check` and `base:test`.
  tasks =
    let
      # Files that no lint, format, type, or test task reads.
      unread = [
        "README.md"
        "AGENTS.md"
        "CLAUDE.md"
        ".tmuxp.yaml"
      ];
    in
    {
      "check:lint" = {
        exec = ''
          set -eu
          cd "$DEVENV_ROOT"
          lint
        '';
        input.testee = { ignores = unread; };
      };

      "check:format" = {
        exec = ''
          set -eu
          cd "$DEVENV_ROOT"
          fmt-check
        '';
        input.testee = { ignores = unread; };
      };

      "check:types" = {
        exec = ''
          echo "n/a: shell repository: no typed language"
          exit 0
        '';
        input.testee.ignores = unread;
      };

      "test:quick" = {
        exec = ''
          echo "n/a: no quick test subset"
          exit 0
        '';
        input.testee.ignores = unread;
      };

      "test:full" = {
        exec = ''
          set -eu
          cd "$DEVENV_ROOT"
          ci
        '';
        input.testee = { timeout_s = 900; ignores = unread; };
      };

      "base:check" = {
        after = [ "check:lint" "check:format" "check:types" ];
        input.testee.ignores = unread;
      };
      "base:test" = {
        after = [ "test:full" ];
        input.testee.ignores = unread;
      };
    };
}
