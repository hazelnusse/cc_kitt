# 05: Warnings check (ADR-0005)

**What to build:** CI fails when Bazel prints any `WARNING:` line that isn't justified in this repo's allowlist, which makes "warnings are errors unless justified" an enforced rule. The check lives in cc_kitt and runs through Bazel, so downstream projects can run the same check against their own allowlists.

**Blocked by:** 03 (CI tracer bullet).

**Status:** resolved

- [x] A check, runnable as a Bazel target, reads saved Bazel output and fails on every `WARNING:` line that doesn't match an allowlist entry, naming each offending line.
- [x] An allowlist entry is a regex plus a required justification. An entry without a justification is itself an error.
- [x] This repo's allowlist starts empty.
- [x] The check has its own tests: no warnings passes, an unlisted warning fails, a justified warning passes, and an entry missing its justification fails.
- [x] CI saves the output of the test step and runs the check on it, on every platform in the matrix.
- [x] A deliberately warning change is shown to turn CI red, and is not merged.
  - A temporary commit on #11 added a dependency on a deprecated target. In run 52338966731 the tests passed and the check failed on all three platforms, naming both warnings. The commit was then dropped.
- [x] Any new implicit dependency the check needs on the action PATH is justified per ADR-0002. Prefer one that's already there.
  - None: the check uses awk, and its test also uses sed, both already on the action PATH. Under `bazel run` it uses the host's awk, so it sticks to POSIX awk; its tests pass under gawk, mawk, busybox awk and nawk.
