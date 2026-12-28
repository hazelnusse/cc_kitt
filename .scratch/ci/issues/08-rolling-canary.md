# 08: Rolling canary

**What to build:** Once a week, and whenever it's started by hand, CI tests the repo against the newest `rolling` Bazel. Breakage in an upcoming release then shows up before cc_kitt bumps its pin, without ever blocking a pull request.

**Blocked by:** 04 (three-platform matrix), 05 (warnings check).

**Status:** ready-for-agent

- [ ] A separate workflow runs on a weekly schedule and by `workflow_dispatch`.
- [ ] It runs the same matrix, the same test command and the same warnings check as `ci`, with the Bazel version overridden to `rolling`.
- [ ] It's never a required check, and can't be confused with `ci` in the checks list.
- [ ] A manual run completes and its result is visible in the Actions tab. Failures there are expected from time to time and don't block anything.
