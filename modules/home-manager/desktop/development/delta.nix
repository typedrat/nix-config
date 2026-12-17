{
  config,
  osConfig,
  inputs',
  lib,
  ...
}: let
  inherit (lib.modules) mkIf;
  inherit (config.home) username;
  userCfg = osConfig.rat.users.${username} or {};
  guiCfg = userCfg.gui or {};
  developmentCfg = guiCfg.development or {};
  impermanenceCfg = osConfig.rat.impermanence;
  inherit (impermanenceCfg) persistDir;
in {
  config = mkIf (guiCfg.enable && developmentCfg.enable && (developmentCfg.delta.enable or false)) {
    home.persistence.${persistDir} = mkIf impermanenceCfg.home.enable {
      # .local/share/delta holds threads and checkouts that may not have synced.
      directories = [".config/delta" ".local/share/delta"];
    };

    # One package provides both the desktop application and the `delta` CLI.
    home.packages = [inputs'.delta.packages.delta];
  };
}
