# 05: Warnings check (ADR-0005)

**What to build:** CI fails when Bazel prints any `WARNING:` line that isn't justified in this repo's allowlist, which makes "warnings are errors unless justified" an enforced rule. The check lives in cc_kitt and runs through Bazel, so downstream projects can run the same check against their own allowlists.

**Blocked by:** 03 (CI tracer bullet).

**Status:** ready-for-agent

- [ ] A check, runnable as a Bazel target, reads saved Bazel output and fails on every `WARNING:` line that doesn't match an allowlist entry, naming each offending line.
- [ ] An allowlist entry is a regex plus a required justification. An entry without a justification is itself an error.
- [ ] This repo's allowlist starts empty.
- [ ] The check has its own tests: no warnings passes, an unlisted warning fails, a justified warning passes, and an entry missing its justification fails.
- [ ] CI saves the output of the test step and runs the check on it, on every platform in the matrix.
- [ ] A deliberately warning change is shown to turn CI red, and is not merged.
- [ ] Any new implicit dependency the check needs on the action PATH is justified per ADR-0002. Prefer one that's already there.
