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

        projects."github.com/synapdeck/synapdeck" = {
          worktree-path = ".worktrees/{{ branch | replace('typedrat/', '') | sanitize }}";
          # An alias rather than a hook: re-running `gs branch track` on an
          # already-tracked branch resets its base and flattens the stack.
          aliases.create = ''
            git branch typedrat/{{ args[0] }} {{ base | default(default_branch) }} &&
            gs branch track typedrat/{{ args[0] }} --base {{ base | default(default_branch) }} --no-prompt &&
            wt switch typedrat/{{ args[0] }}
          '';
        };
      };
    };

    # Command approvals are written beside the managed config.toml.
    home.persistence.${persistDir} = modules.mkIf impermanenceCfg.home.enable {
      files = [".config/worktrunk/approvals.toml"];
    };
  };
}
