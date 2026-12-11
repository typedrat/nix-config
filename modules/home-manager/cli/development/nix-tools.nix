{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}: let
  inherit (lib) modules;
  inherit (config.home) username;
  userCfg = osConfig.rat.users.${username} or {};
  cliCfg = userCfg.cli or {};

  nixBuildLogged = pkgs.writeShellApplication {
    name = "nix-build-logged";
    runtimeInputs = with pkgs; [coreutils findutils gnugrep gnused jq];
    text = builtins.readFile ./nix-build-logs/nix-build-logged.sh;
  };

  watchNixBuild = pkgs.writeShellApplication {
    name = "watch-nix-build";
    runtimeInputs = with pkgs; [coreutils nix-output-monitor];
    text = builtins.readFile ./nix-build-logs/watch-nix-build.sh;
  };
in {
  config = modules.mkIf (cliCfg.enable && cliCfg.development.enable) {
    home.packages = with pkgs; [
      # Nix formatters and linters
      alejandra
      nixfmt

      # Nix LSP and development tools
      nixd

      # Configuration languages
      pkl

      # Progress logs that nom can render from another terminal
      nixBuildLogged
      watchNixBuild
    ];
  };
}
