#!/usr/bin/env bash
# Tests for check_warnings.sh. Each case writes an allowlist and a log, runs
# the check, and compares its exit status (and, where it matters, output).
set -euo pipefail

check="$1"
dir="${TEST_TMPDIR:-$(mktemp -d)}"
failures=0

# expect STATUS NAME: runs the check on $dir/allow and $dir/log.
expect() {
  local want=$1 name=$2 got=0
  "$check" "$dir/allow" "$dir/log" >"$dir/out" 2>&1 || got=$?
  if [[ $got -ne $want ]]; then
    echo "FAIL: $name: exit $got, want $want" >&2
    sed 's/^/  | /' "$dir/out" >&2
    failures=$((failures + 1))
  else
    echo "ok: $name"
  fi
}

empty_allowlist() { printf '# nothing allowed\n' >"$dir/allow"; }

empty_allowlist
printf 'INFO: Build completed successfully\nExecuted 2 out of 2 tests\n' >"$dir/log"
expect 0 "no warnings passes"

empty_allowlist
printf 'INFO: start\nWARNING: option --foo is deprecated\n' >"$dir/log"
expect 1 "an unlisted warning fails"
if [[ $(<"$dir/out") != *'log:2: unjustified warning: WARNING: option --foo is deprecated'* ]]; then
  echo "FAIL: the failure names the offending line" >&2
  failures=$((failures + 1))
fi

printf 'warning: ^option --foo is deprecated$\nbecause: upstream still sets it\n' >"$dir/allow"
expect 0 "a justified warning passes"

printf 'warning: ^option --foo\nbecause:\n' >"$dir/allow"
expect 2 "an entry with an empty justification fails"

printf 'warning: ^option --foo\n' >"$dir/allow"
expect 2 "an entry with no justification line fails"

printf 'warning: ^option --foo\n\nwarning: ^bar\nbecause: x\n' >"$dir/allow"
expect 2 "an entry followed by another without a justification fails"

printf 'option --foo\n' >"$dir/allow"
expect 2 "a line that isn't part of an entry fails"

: >"$dir/allow"
printf 'WARNING: option --foo is deprecated\n' >"$dir/log"
expect 1 "an empty allowlist file allows nothing"

empty_allowlist
: >"$dir/log"
expect 0 "an empty log passes"

empty_allowlist
printf '\033[35mWARNING: \033[0moption --foo is deprecated\n' >"$dir/log"
expect 1 "a colored warning is still found"

empty_allowlist
printf '[1 / 5] building\r\033[1A\033[KWARNING: option --foo is deprecated\n' >"$dir/log"
expect 1 "a warning after curses progress output is still found"

empty_allowlist
printf '(12:00:01) WARNING: option --foo is deprecated\n' >"$dir/log"
expect 1 "a timestamped warning is still found"

empty_allowlist
printf 'INFO: a test printed WARNING: in its own output\n' >"$dir/log"
expect 0 "WARNING: inside another line is not a Bazel warning"

if [[ $failures -ne 0 ]]; then
  echo "$failures case(s) failed" >&2
  exit 1
fi
