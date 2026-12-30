{
  # cc_kitt's Nix tooling, with one nixpkgs pin for all of it.
  #
  # bazel-wrapper: development only, built by tools/bazel. Consumers of
  # this project never need Nix.
  #
  # apply-ruleset: maintainer only. Applies the protection of main, and the
  # environment that guards the Cachix token, to hazelnusse/cc_kitt:
  #   nix run path:tools/nix#apply-ruleset
  # Follows infra's modules/github-ruleset.nix.
  description = "Nix tooling for cc_kitt development";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      repo = "hazelnusse/cc_kitt";

      ruleset = {
        name = "main-protection";
        target = "branch";
        enforcement = "active";
        conditions.ref_name = {
          include = [ "~DEFAULT_BRANCH" ];
          exclude = [ ];
        };
        bypass_actors = [ ];
        rules = [
          { type = "deletion"; }
          { type = "non_fast_forward"; }
          { type = "required_linear_history"; }
          {
            type = "pull_request";
            parameters = {
              required_approving_review_count = 0;
              dismiss_stale_reviews_on_push = false;
              require_code_owner_review = false;
              require_last_push_approval = false;
              required_review_thread_resolution = false;
              required_reviewers = [ ];
              # GitHub sets this when it's omitted, and doesn't document it
              # (2026-12-28). This keeps its value, so a change to GitHub's
              # default can't change main's protection unseen. Revisit when
              # Renovate starts opening pull requests.
              require_extra_approval_for_unattributed_changes = true;
              # Rebase only: main gets each commit exactly as reviewed.
              allowed_merge_methods = [ "rebase" ];
            };
          }
          {
            type = "required_status_checks";
            parameters = {
              # The aggregator job in .github/workflows/ci.yml. Its name stays
              # the same as platforms are added. 15368 is the GitHub Actions
              # app, so only a workflow run can satisfy the check.
              required_status_checks = [
                {
                  context = "ci";
                  integration_id = 15368;
                }
              ];
              strict_required_status_checks_policy = true;
              do_not_enforce_on_create = false;
            };
          }
        ];
      };

      # Separate from the ruleset: repo-wide merge-button settings (a
      # different API). Only rebase merges, as the ruleset requires. The
      # "Update branch" button rebases an out-of-date pull request, which
      # the strict check above asks for.
      repoSettings = {
        allow_merge_commit = false;
        allow_squash_merge = false;
        allow_rebase_merge = true;
        allow_update_branch = true;
      };

      # Holds the Cachix token, which infra also trusts. Only main may use
      # it: a pull request runs its branch's own workflow files, so a check
      # on the event in .github/workflows can be edited away.
      environment = {
        name = "cachix";
        branch = "main";
        settings.deployment_branch_policy = {
          protected_branches = false;
          custom_branch_policies = true;
        };
      };
    in
    {
      packages = forAllSystems (
        pkgs:
        let
          # The only PATH visible to build, exec and test actions.
          actionPath = pkgs.lib.makeBinPath [
            pkgs.bash # test-setup.sh, shell actions
            pkgs.coreutils # test-setup.sh
            pkgs.findutils # test-setup.sh
            pkgs.gawk # preset.update_test, check_warnings_test
            pkgs.diffutils # preset.update_test
            pkgs.gnused # preset.update_test, check_warnings_test
          ];
          rulesetFile = pkgs.writeText "main-ruleset.json" (builtins.toJSON ruleset);
          repoSettingsFile = pkgs.writeText "repo-settings.json" (builtins.toJSON repoSettings);
          environmentFile = pkgs.writeText "environment.json" (builtins.toJSON environment.settings);
        in
        {
          bazel-wrapper = pkgs.symlinkJoin {
            name = "bazel-wrapper";
            paths = [
              (pkgs.writeShellApplication {
                name = "bazel-wrapper";
                runtimeInputs = [ pkgs.bazelisk ];
                # Prevent bazelisk from re-entering tools/bazel.
                text = ''
                  export BAZELISK_SKIP_WRAPPER=1
                  exec bazelisk "$@"
                '';
              })
              # Symlinked into the workspace by tools/bazel and try-imported by
              # .bazelrc. NixOS has no /bin/bash, Bazel's default shell.
              (pkgs.writeTextDir "share/bazel-wrapper/nix.bazelrc" ''
                common --shell_executable=${pkgs.bash}/bin/bash
                common --action_env=PATH=${actionPath}
                common --host_action_env=PATH=${actionPath}
                common --test_env=PATH=${actionPath}
              '')
            ];
          };

          apply-ruleset = pkgs.writeShellApplication {
            name = "apply-ruleset";
            runtimeInputs = [ pkgs.gh ];
            text = ''
              existing_id=$(gh api "repos/${repo}/rulesets" --jq '.[] | select(.name == "${ruleset.name}") | .id')
              if [ -n "$existing_id" ]; then
                echo "Updating ruleset ${ruleset.name} (id $existing_id)..."
                gh api "repos/${repo}/rulesets/$existing_id" -X PUT --input ${rulesetFile} >/dev/null
              else
                echo "Creating ruleset ${ruleset.name}..."
                gh api "repos/${repo}/rulesets" -X POST --input ${rulesetFile} >/dev/null
              fi

              echo "Applying merge-button settings (rebase merges only)..."
              gh api "repos/${repo}" -X PATCH --input ${repoSettingsFile} >/dev/null

              env="repos/${repo}/environments/${environment.name}"
              echo "Applying environment ${environment.name} (${environment.branch} only)..."
              gh api "$env" -X PUT --input ${environmentFile} >/dev/null
              policies="$env/deployment-branch-policies"
              for id in $(gh api "$policies" --jq '.branch_policies[] | select(.name != "${environment.branch}") | .id'); do
                gh api "$policies/$id" -X DELETE
              done
              if [ -z "$(gh api "$policies" --jq '.branch_policies[] | select(.name == "${environment.branch}") | .id')" ]; then
                gh api "$policies" -X POST -f name=${environment.branch} -f type=branch >/dev/null
              fi
            '';
          };
        }
      );
    };
}
