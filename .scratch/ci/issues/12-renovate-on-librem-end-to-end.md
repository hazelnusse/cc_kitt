# 12: Renovate on librem, end to end

**What to build:** Renovate runs on a daily schedule on librem, as the GitHub App, and opens pull requests on `cc_kitt` whose regenerated lockfile and preset are already in place, so CI is green without manual fixes (ADR-0006). The work is in the `infra` repository; this ticket tracks it from here.

**Blocked by:** 03 (CI tracer bullet), 10 (Renovate config), 11 (GitHub App).

**Status:** resolved

- [x] librem runs the NixOS Renovate service from `infra`, on a daily timer, with Nix, Bazelisk and git available to it.
  - infra #187, #188. Bash is on its PATH too, since `tools/bazel` is a bash script. The Bazel release that bazelisk downloads is dynamically linked, so librem gained nix-ld.
- [x] Before each run, a fresh one-hour installation token is minted from the App's private key in sops. No long-lived token exists.
  - systemd passes the key to the service as a credential, and the start script mints the token with `gh-token`.
- [x] Lockfile regeneration is allowed, and only the preset-update command is allowed. Everything else stays blocked.
  - Also gated in cc_kitt (#20): a Bazel release must have been public for three days, and each module update waits for approval on the Dependency Dashboard, because the registry gives no release dates.
- [x] The service keeps the module's sandboxing (dynamic user, home and kernel protections).
  - Tightened beyond the module: the service reaches only the internet, not loopback, the LAN or the tailnet. Bazel therefore runs with `--batch`, and Nix gets public DNS resolvers. systemd mounts a dynamic user's state directory `noexec`, so the service allows execution there for Bazel's downloads. Testing on librem found each of these needs.
- [x] A real bot pull request (for example an action or Bazel bump) arrives authored by the App, includes the regenerated files it needs, and is green.
  - #25, the Nix lock maintenance, by `hazelnusse-renovate[bot]`, with a verified commit. The first attempt failed on DNS (fixed in infra #188). No module or Bazel update was available, so the lockfile and preset regeneration haven't run in a bot pull request yet; on librem, under the service's limits, both ran successfully by hand.
- [x] Record whether the `bazel-module` manager updates `git_override` commits, which is one of the spec's unverified items. That answer feeds the downstream Renovate preset, which ships with the ADR-0004 work.
  - From Renovate 45.39.3's source, not a run: a `git_override` with a GitHub `remote` is tracked through the `github-tags` datasource with its `commit` as the current digest, and the matching `bazel_dep` is skipped. cc_kitt has no `git_override`, so a downstream run has to confirm it.
