#!/usr/bin/env bash
# Shared setup for the siteman test scripts. Source this file; do not run it.
# It sets SITEMAN_ROOT, makes a scratch dir (removed on exit), and offers small
# helpers. Tests run offline: GOPROXY=off stops any module download.

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export SITEMAN_ROOT="${SITEMAN_ROOT:-$repo_root/module}"
export GOPROXY=off

scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

pass() {
  echo "PASS: $*"
}

# siteman <command> [args...]: run scripts/siteman-<command>.sh in the cwd.
siteman() {
  local cmd="$1"
  shift
  bash "$SITEMAN_ROOT/scripts/siteman-$cmd.sh" "$@"
}

# in_site <dir> <command> [args...]: run a siteman command from <dir>.
in_site() {
  local dir="$1"
  shift
  (cd "$dir" && siteman "$@")
}

# new_site <dir>: create <dir> and scaffold a site in it.
new_site() {
  mkdir -p "$1"
  in_site "$1" init >/dev/null
}

# run_logged <log> <dir> <command> [args...]: run in_site, save all output in
# <log>, and set the global `rc` to the exit status. Never aborts the test.
run_logged() {
  local log="$1" dir="$2"
  shift 2
  rc=0
  in_site "$dir" "$@" >"$log" 2>&1 || rc=$?
}

# expect_rc <want> <log> <what>: fail with the log when `rc` differs from <want>.
expect_rc() {
  local want="$1" log="$2" what="$3"
  if [ "$rc" -ne "$want" ]; then
    cat "$log" >&2
    fail "$what: expected exit $want, got $rc"
  fi
}

# expect_log <log> <text> <what>: fail with the log unless it contains <text>.
expect_log() {
  local log="$1" text="$2" what="$3"
  if ! grep -Fq -- "$text" "$log"; then
    cat "$log" >&2
    fail "$what: log lacks '$text'"
  fi
}

# write_post <site> <name> <body>: write content/posts/<name>.md with a title.
write_post() {
  printf -- '---\ntitle: %s\n---\n\n%s\n' "$2" "$3" >"$1/.siteman/content/posts/$2.md"
}
