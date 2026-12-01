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
    programs.worktrunk = {
      enable = true;

      # config.toml is a read-only store symlink, so the first-run prompts
      # that offer to write to it would fail.
      settings = {
        skip-shell-integration-prompt = true;
        skip-commit-generation-prompt = true;
      };
    };

    # Command approvals are written beside the managed config.toml.
    home.persistence.${persistDir} = modules.mkIf impermanenceCfg.home.enable {
      files = [".config/worktrunk/approvals.toml"];
    };
  };
}
