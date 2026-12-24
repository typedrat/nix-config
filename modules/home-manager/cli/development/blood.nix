{
  config,
  osConfig,
  inputs,
  pkgs,
  lib,
  ...
}: let
  inherit (lib) modules;
  inherit (config.home) username;
  userCfg = osConfig.rat.users.${username} or {};
  cliCfg = userCfg.cli or {};
  impermanenceCfg = osConfig.rat.impermanence;
in {
  imports = [
    inputs.blood-nix.homeManagerModules.default
  ];

  config = modules.mkIf (cliCfg.enable && cliCfg.development.enable) {
    # The agent skill is installed through `cli.ai.skills`, which covers every
    # harness, so the module's own `skill` option stays off.
    programs.blood = {
      enable = true;
      package = pkgs.blood-lang;
      editors.zed.enable = config.programs.zed-editor.enable;
    };

    home.persistence.${impermanenceCfg.cacheRoot} = modules.mkIf impermanenceCfg.home.enable {
      directories = [".cache/blood"];
    };
  };
}
