# Warnings are errors unless justified

A warning is a defect until someone writes down why it's acceptable. Bazel has no flag that makes its own warnings fatal, so CI captures Bazel's output and fails on any `WARNING:` line that doesn't match an entry in `tools/ci/allowed_warnings.txt`. Each entry there is a regex plus a required justification, and the list starts empty. The check script ships in cc_kitt, so every **Downstream project** runs the same check against its own allowlist.

Compiler warnings are handled separately: `-Werror` and similar strictness live only in cc_kitt's toolchain configuration, which applies to a downstream project's own builds, and never in a shipped target's `copts`. A **Library consumer** builds with its own compiler and flags, and would otherwise fail on warnings that cc_kitt's clang never produced.

## Considered Options

- **Reading warnings by eye.** They accumulate, because each one looks harmless on its own. The two deprecated preset flags printed on every command until someone asked.
- **`-Werror` in `copts`.** Simple, but it ships the strictness to library consumers along with the code.

## Consequences

A Bazel bump that introduces new warnings fails CI until each warning is fixed or justified in the allowlist, so the bump and its warnings land as one change.
