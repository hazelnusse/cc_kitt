#!/usr/bin/env bash
# Fails on every Bazel WARNING: line in the given logs that no allowlist
# entry justifies (ADR-0005).
#
# Usage: check_warnings ALLOWLIST LOG...
#
# The allowlist holds entries of two lines each, separated by blank lines;
# lines starting with # are comments:
#
#   warning: <POSIX extended regex, matched against the text after "WARNING: ">
#   because: <why this warning is acceptable>
#
# An entry without a justification is an error. Exit status: 0 when every
# warning is justified, 1 when some aren't, 2 for a usage or allowlist error.
#
# Uses only POSIX awk: under `bazel run` it runs with the host's awk, which
# is BSD awk on macOS and often mawk on Linux.
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "usage: check_warnings ALLOWLIST LOG..." >&2
  exit 2
fi

# `bazel run` starts in the runfiles tree; resolve relative paths against
# the directory it was invoked from.
resolve() {
  if [[ $1 == /* || -z ${BUILD_WORKING_DIRECTORY:-} ]]; then
    printf '%s\n' "$1"
  else
    printf '%s\n' "$BUILD_WORKING_DIRECTORY/$1"
  fi
}

args=()
for arg in "$@"; do
  args+=("$(resolve "$arg")")
done

exec awk '
  function fail_allowlist(msg) {
    printf "%s:%d: %s\n", FILENAME, FNR, msg > "/dev/stderr"
    allowlist_error = 1
  }

  # The first file is the allowlist.
  FILENAME == ARGV[1] {
    if ($0 ~ /^[ \t]*(#|$)/) next
    if ($0 ~ /^warning:/) {
      if (pending) fail_allowlist("entry has no \"because:\" line")
      pattern = $0
      sub(/^warning:[ \t]*/, "", pattern)
      if (pattern == "") fail_allowlist("\"warning:\" has no regex")
      pending = 1
      pending_line = FNR
      next
    }
    if ($0 ~ /^because:/) {
      reason = $0
      sub(/^because:[ \t]*/, "", reason)
      if (!pending) fail_allowlist("\"because:\" without a \"warning:\" line")
      else if (reason ~ /^[ \t]*$/) fail_allowlist("entry has an empty justification")
      else patterns[++npatterns] = pattern
      pending = 0
      next
    }
    fail_allowlist("expected \"warning:\", \"because:\", a comment or a blank line")
    next
  }

  # The allowlist is complete at the first log line: an entry still open
  # there has no "because:".
  !allowlist_done {
    allowlist_done = 1
    if (pending) {
      printf "%s: entry at line %d has no \"because:\" line\n", ARGV[1], pending_line > "/dev/stderr"
      allowlist_error = 1
      pending = 0
    }
  }

  allowlist_error { exit 2 }

  {
    # --color and --curses put escape sequences and carriage returns in
    # saved output; check each carriage-return-separated segment.
    line = $0
    gsub(/\033\[[0-9;?]*[A-Za-z]/, "", line)
    nseg = split(line, segs, "\r")
    for (s = 1; s <= nseg; s++) {
      seg = segs[s]
      if (seg !~ /^(\([^)]*\) )?WARNING: /) continue
      text = seg
      sub(/^(\([^)]*\) )?WARNING: /, "", text)
      allowed = 0
      for (i = 1; i <= npatterns; i++) {
        if (text ~ patterns[i]) { allowed = 1; break }
      }
      if (!allowed) {
        printf "%s:%d: unjustified warning: %s\n", FILENAME, FNR, seg
        unjustified++
      }
    }
  }

  END {
    if (allowlist_error) exit 2
    if (pending) {
      printf "%s: entry at line %d has no \"because:\" line\n", ARGV[1], pending_line > "/dev/stderr"
      exit 2
    }
    if (unjustified) {
      printf "%d unjustified warning(s). Fix each one, or justify it in %s (ADR-0005).\n", unjustified, ARGV[1]
      exit 1
    }
  }
' "${args[@]}"
