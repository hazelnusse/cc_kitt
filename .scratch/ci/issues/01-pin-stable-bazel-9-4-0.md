# 01: Pin stable Bazel 9.4.0

**What to build:** The repo builds and tests on the stable Bazel 9.4.0 instead of a rolling prerelease, so downstream projects that follow the pin in lockstep (ADR-0004) get a version that changes rarely. The project instructions say how a Bazel bump is done now: stable releases, with the canary (ticket 08) watching `rolling`.

**Blocked by:** None (can start immediately). Doing it before tickets 06 and 07 avoids building caches for a version about to be dropped.

**Status:** ready-for-agent

- [ ] The pinned Bazel version is 9.4.0.
- [ ] The module lockfile is regenerated for 9.4.0, and the build passes with the lockfile in `error` mode.
- [ ] `bazelisk test //...` passes with no `WARNING:` lines in its output.
- [ ] The generated preset is unchanged, or regenerated if it differs, and its update test passes.
- [ ] The two preset flag overrides stay in place, since the warnings return with Bazel 10. Their comments still point at bazelrc-preset.bzl #123 and #124.
- [ ] The "Bazel version" guidance for agents describes stable releases plus the rolling canary.
