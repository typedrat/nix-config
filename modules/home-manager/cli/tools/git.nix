{
  config,
  osConfig,
  lib,
  self',
  ...
}: let
  inherit (lib.modules) mkIf mkMerge;
  inherit (config.home) username;
  userCfg = osConfig.rat.users.${username} or {};
  cliCfg = userCfg.cli or {};
  gitCfg = userCfg.git or {};
  impermanenceCfg = osConfig.rat.impermanence;
  inherit (impermanenceCfg) persistDir;
in {
  config = mkMerge [
    # Base git configuration (if user has configured name/email)
    (mkIf (gitCfg.name != null && gitCfg.email != null) {
      programs.git = {
        enable = true;
        lfs.enable = true;

        signing = mkIf (gitCfg.signing.key != null) {
          inherit (gitCfg.signing) key format;
          inherit (gitCfg.signing) signByDefault;
        };

        settings = {
          user = {
            inherit (gitCfg) name;
            inherit (gitCfg) email;
          };

          init = {
            defaultBranch = "master";
          };

          push = {
            autoSetupRemote = true;
          };
        };
      };
    })

    # Git CLI tools
    (mkIf (cliCfg.enable && cliCfg.tools.enable) {
      home.persistence.${persistDir} = mkIf impermanenceCfg.home.enable {
        directories = [
          ".local/share/mergiraf"
        ];
      };

      home.packages = [
        self'.packages.git-merged-branches
      ];

      programs.difftastic = {
        enable = true;
        git = {
          enable = true;
          mode = "difftool";
        };
      };

      # Git reads ~/.gitconfig after the XDG config, unless GIT_CONFIG_GLOBAL
      # names a single file in place of both. Keeping diff.external alone in
      # ~/.gitconfig lets coding agents drop it by pointing GIT_CONFIG_GLOBAL
      # at the XDG config: their `git diff` is git's own unified diff, while
      # `git -c diff.external=difft diff` still reaches difftastic.
      home.file.".gitconfig".text = lib.generators.toGitINI {
        diff.external = lib.getExe config.programs.difftastic.package;
      };
      programs.claude-code.settings.env.GIT_CONFIG_GLOBAL = "${config.xdg.configHome}/git/config";

      programs.lazygit.enable = true;

      programs.mergiraf.enable = true;
    })
  ];
}
