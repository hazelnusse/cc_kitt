# 08: Rolling canary

**What to build:** Once a week, and whenever it's started by hand, CI tests the repo against the newest `rolling` Bazel. Breakage in an upcoming release then shows up before cc_kitt bumps its pin, without ever blocking a pull request.

**Blocked by:** 04 (three-platform matrix), 05 (warnings check).

**Status:** resolved

- [x] A separate workflow runs on a weekly schedule and by `workflow_dispatch`.
- [x] It runs the same matrix, the same test command and the same warnings check as `ci`, with the Bazel version overridden to `rolling`.
  - Both workflows call one reusable workflow, so the shared steps exist in only one place.
  - The canary also turns the lockfile off. `rolling` is Bazel 11 for now, and it rejects the lockfile that Bazel 9.4 wrote, so strict lockfile mode would fail every run before any test ran.
- [x] It's never a required check, and can't be confused with `ci` in the checks list.
  - Its checks are named `rolling / <system>`, and `ci`'s are `test / <system>`.
- [x] A manual run completes and its result is visible in the Actions tab. Failures there are expected from time to time and don't block anything.
  - GitHub only lets you start `workflow_dispatch` once the workflow is on `main`. So a temporary commit on #15 ran the canary on the pull request instead. In run 52432979580, Bazel 11.0.0-pre.20261206.2 passed the tests and the warnings check on both Linux systems. The commit was then dropped. The first manual run, which also covers macOS, follows the merge.
