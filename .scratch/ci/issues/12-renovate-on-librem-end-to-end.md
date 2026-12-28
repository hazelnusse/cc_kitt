# 12: Renovate on librem, end to end

**What to build:** Renovate runs on a daily schedule on librem, as the GitHub App, and opens pull requests on `cc_kitt` whose regenerated lockfile and preset are already in place, so CI is green without manual fixes (ADR-0006). The work is in the `infra` repository; this ticket tracks it from here.

**Blocked by:** 03 (CI tracer bullet), 10 (Renovate config), 11 (GitHub App).

**Status:** ready-for-agent

- [ ] librem runs the NixOS Renovate service from `infra`, on a daily timer, with Nix, Bazelisk and git available to it.
- [ ] Before each run, a fresh one-hour installation token is minted from the App's private key in sops. No long-lived token exists.
- [ ] Lockfile regeneration is allowed, and only the preset-update command is allowed. Everything else stays blocked.
- [ ] The service keeps the module's sandboxing (dynamic user, home and kernel protections).
- [ ] A real bot pull request (for example an action or Bazel bump) arrives authored by the App, includes the regenerated files it needs, and is green.
- [ ] Record whether the `bazel-module` manager updates `git_override` commits, which is one of the spec's unverified items. That answer feeds the downstream Renovate preset, which ships with the ADR-0004 work.
