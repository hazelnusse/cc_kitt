# Renovate runs self-hosted on librem as a GitHub App

Renovate keeps `.bazelversion`, `MODULE.bazel`, the workflow actions (pinned by commit SHA) and `flake.lock` current. It runs as the NixOS `services.renovate` module on librem, configured in the `infra` repo, not as the hosted Mend app. Only a self-hosted Renovate can regenerate the files a bump needs: `MODULE.bazel.lock` needs the global `allowedUnsafeExecutions` option, and the preset needs `postUpgradeTasks` commands to be allowed, and neither is configurable on the hosted app. Regenerating also needs Nix, because `tools/bazel` runs Bazel through it. On librem Nix is native, and Renovate runs under the module's sandboxed systemd user. Forgejo has no hosted Renovate, so this setup carries over if development moves there.

Renovate authenticates as a GitHub App owned by the maintainer's account and installed only on chosen repos. Before each run, `gh-token` mints a one-hour installation token from the App's private key, which is kept in sops. Pull requests then appear as the App's bot, not as the maintainer, and they trigger CI, which pull requests opened with the default `GITHUB_TOKEN` don't.

## Considered Options

- **The hosted Mend app.** No machine to run, but bot pull requests that need a regenerated lockfile or preset would arrive red and need fixing by hand.
- **`renovatebot/github-action` on a GitHub-hosted runner.** It runs Renovate in a container, where the runner's Nix isn't visible.
- **A fine-grained personal access token.** Simpler, but long-lived, and every bot pull request would appear as authored by the maintainer.
- **Dependabot.** Its support for `.bazelversion` is unconfirmed, and it doesn't run on Forgejo.

## Consequences

Regenerating the lockfile evaluates module extensions from the *updated* dependencies, so a compromised update runs code on librem. That code is contained only by the service's sandbox and the App's repo-scoped one-hour token. Updates stop while librem is down, but nothing breaks.
