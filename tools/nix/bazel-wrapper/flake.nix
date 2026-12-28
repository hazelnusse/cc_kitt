{
  # Development only: consumers of this project never need Nix.
  description = "Bazel wrapper for cc_kitt development";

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
    in
    {
      packages = forAllSystems (pkgs: {
        default =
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
          in
          pkgs.symlinkJoin {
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
      });
    };
}
