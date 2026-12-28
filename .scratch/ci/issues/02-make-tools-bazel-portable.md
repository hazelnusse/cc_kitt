# 02: Make `tools/bazel` portable to macOS

**What to build:** The Bazelisk wrapper works unchanged on macOS as well as Linux, so the macOS CI job (ticket 04) can run Bazel the same way developers do. Today it renames its cache link with GNU `mv -T`, which BSD `mv` lacks. `sha1sum` can stay, because macOS 15 and later has it.

**Blocked by:** None (can start immediately).

**Status:** resolved

- [x] The wrapper uses only commands that behave the same on GNU/Linux and on macOS 15 or later.
- [x] The cache link is still replaced atomically, so concurrent invocations never see a partial link.
- [x] On Linux, a cold start (no cached wrapper) and a warm start both work, and `bazelisk test //...` passes.
- [x] macOS is verified by the `aarch64-darwin` job in ticket 04.
  - Passed in #10.
