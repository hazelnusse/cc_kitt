# 06: Bazel cache

**What to build:** CI reuses Bazel's disk cache and repository cache between runs, so a typical pull request doesn't rebuild the toolchain's runtimes (about 720 actions) from scratch on every platform.

**Blocked by:** 04 (three-platform matrix).

**Status:** ready-for-agent

- [ ] `actions/cache` saves and restores Bazel's disk cache and repository cache, keyed by OS, architecture, and a hash of the module lockfile plus the pinned Bazel version.
- [ ] Only `main` saves. Pull requests restore `main`'s cache.
- [ ] The disk cache is capped at about 3 GB per platform, so the three platforms stay under GitHub's 10 GB per-repo limit.
- [ ] A second run on unchanged inputs shows cache hits and a clearly shorter test step than a cold run, with both durations recorded in the pull request.
