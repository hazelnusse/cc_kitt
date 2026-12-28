# 06: Bazel cache

**What to build:** CI reuses Bazel's disk cache and repository cache between runs, so a typical pull request doesn't rebuild the toolchain's runtimes (about 720 actions) from scratch on every platform.

**Blocked by:** 04 (three-platform matrix).

**Status:** resolved

- [x] `actions/cache` saves and restores Bazel's disk cache and repository cache, keyed by OS, architecture, and a hash of the module lockfile plus the pinned Bazel version.
  - The key uses the matrix system, such as `x86_64-linux`, which names both the OS and the architecture. The cache paths are set in `.bazelrc`'s `ci` config.
- [x] Only `main` saves. Pull requests restore `main`'s cache.
  - The save step's `if:` enforces this. A pull request has nothing to restore until this merges and the push to `main` saves the first entries.
- [x] The disk cache is capped at about 3 GB per platform, so the three platforms stay under GitHub's 10 GB per-repo limit.
  - The cap comes from the design, not a flag. Bazel garbage-collects the disk cache only after its server has been idle for minutes, which never happens in CI. Instead, a key is never rewritten and there are no fallback keys, so each entry holds a single build: about 490 MiB compressed on Linux, covering both caches.
- [x] A second run on unchanged inputs shows cache hits and a clearly shorter test step than a cold run, with both durations recorded in the pull request.
  - In #14, the test step went from 64 s to 40 s on x86_64 and from 51 s to 42 s on aarch64, with every action a disk cache hit. Most of what remains is loading and analysis, which the disk cache doesn't cover. The durations are in a comment on #14.
