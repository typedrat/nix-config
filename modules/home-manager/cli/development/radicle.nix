{
  config,
  osConfig,
  lib,
  ...
}: let
  inherit (lib) modules;
  inherit (config.home) username;
  userCfg = osConfig.rat.users.${username} or {};
  cliCfg = userCfg.cli or {};
  impermanenceCfg = osConfig.rat.impermanence;
  inherit (impermanenceCfg) persistDir;
in {
  config = modules.mkIf (cliCfg.enable && cliCfg.development.enable) {
    programs.radicle = {
      enable = true;
      settings.node.alias = osConfig.networking.hostName;
    };

    # ~/.radicle/config.json is a read-only store symlink, so only the
    # identity, repository storage and node state are persisted.
    home.persistence.${persistDir} = modules.mkIf impermanenceCfg.home.enable {
      directories = [
        ".radicle/keys"
        ".radicle/storage"
        ".radicle/node"
        ".radicle/cobs"
      ];
    };
  };
}
