{
  description = "Community-maintained checks for Credo";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (
        pkgs:
        let
          beamPackages = pkgs.beam29Packages;

          env = {
            ELIXIR_ERL_OPTIONS = "+fnu -kernel shell_history enabled";
            ERL_CRASH_DUMP_SECONDS = 30;
            MIX_PATH = "${beamPackages.hex}/lib/erlang/lib/hex/ebin";
            MIX_REBAR3 = pkgs.lib.getExe beamPackages.rebar3;
          };

          beam = [
            beamPackages.elixir_1_20
            beamPackages.erlang
          ];

          customFish = pkgs.wrapFish {
            pluginPkgs = with pkgs.fishPlugins; [
              bang-bang
              fzf
              git-abbr
            ];
          };
        in
        {
          default = pkgs.mkShell {
            inherit env;
            packages = beam ++ [ customFish ];

            shellHook = ''
              # direnv and `nix develop -c` run this hook in non-interactive bash,
              # which `exec fish` would replace.
              if [ -z "''${DIRENV_IN_ENVRC:-}" ]; then
                case "$-" in
                  *i*) exec fish ;;
                esac
              fi
            '';
          };

          ci = pkgs.mkShell {
            inherit env;
            packages = beam;
          };
        }
      );
    };
}
