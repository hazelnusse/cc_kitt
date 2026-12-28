# 09: Ruleset as code

**What to build:** `main` can only change through a pull request whose aggregate CI check is green, and the protection is defined in this repo the same way `infra` defines its own, so it's reviewable and reproducible.

**Blocked by:** 03 (CI tracer bullet: the required check must exist).

**Status:** ready-for-agent

- [ ] The ruleset is defined as code in cc_kitt, following `infra`'s pattern:
  - the aggregator check required, with strict up-to-date checks
  - changes only through pull requests, with 0 approvals required
  - linear history, with rebase merges only, so each reviewed commit lands as written
  - deletion and force pushes blocked
  - no bypass actors
- [ ] There's a documented command to apply it, and it has been applied to `hazelnusse/cc_kitt`, after the maintainer approved the apply step.
- [ ] A direct push to `main` is rejected, and a pull request can't merge until the check is green.
- [ ] Merge-button settings, if they're separate from the ruleset as in `infra`, also allow only rebase merges. They're already set that way by hand (2026-12-28); the code makes that reproducible.
