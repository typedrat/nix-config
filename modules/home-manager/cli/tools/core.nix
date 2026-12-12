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
  impermanenceCfg = osConfig.rat.impermanence;
  inherit (impermanenceCfg) persistDir;
in {
  config = modules.mkIf (cliCfg.enable && cliCfg.tools.enable) {
    home.persistence.${persistDir} = modules.mkIf impermanenceCfg.home.enable {
      directories = [
        ".config/tksync"
        ".local/share/direnv"
        ".local/share/fonts"
        ".local/share/zoxide"
        ".local/state/yazi"
      ];
    };

    home.packages = with pkgs; [
      bubblewrap
      catbox-cli
      cowsay
      (fastfetch.overrideAttrs (oldAttrs: {
        buildInputs =
          (oldAttrs.buildInputs or [])
          ++ [
            zfs
          ];
      }))
      file
      gawk
      gdu
      gnused
      gnutar
      hyfetch
      jd-diff-patch
      mdcat
      openssl
      pv
      rename
      tksync
      tree
      vim.xxd
      which
    ];

    programs.aria2.enable = true;

    programs.bat.enable = true;
    programs.zsh.shellAliases.cat = "bat";

    # Coding agents expect a stock shell: they parse command output, pass flags
    # meant for coreutils, and do not expect `*` to match dotfiles. Claude Code
    # captures its tool shell's aliases and options from an interactive zsh,
    # which is why this runs in .zshrc; it has to follow the option and alias
    # definitions (orders 950 and 1100).
    programs.zsh.initContent = lib.mkOrder 1150 ''
      if [[ -n "$CLAUDECODE" || -n "$AI_AGENT" || -n "$OPENCODE" ]]; then
        unalias cat ls la ll lla lt eza 2>/dev/null
        unsetopt GLOB_DOTS
      fi
    '';

    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;

      config = {
        whitelist = {
          prefix = [
            "/home/awilliams/Development/synapdeck"
          ];
        };
      };
      enableZshIntegration = true;
      silent = true;
    };

    programs.eza = {
      enable = true;
      enableZshIntegration = true;
      colors = "auto";
      icons = "auto";
    };

    programs.fd = {
      enable = true;
    };

    programs.fzf = {
      enable = true;
      enableZshIntegration = true;
      fileWidget.command = "${lib.getExe config.programs.fd.package} --type f";

      defaultOptions = [
        ''--preview \"${lib.getExe config.programs.bat.package} --color=always --style=numbers --line-range=:500 {}\"''
      ];
    };

    programs.jq.enable = true;

    programs.parallel = {
      enable = true;
      will-cite = true;
    };

    programs.ripgrep.enable = true;

    programs.yazi = {
      enable = true;
      enableZshIntegration = true;
    };

    programs.zoxide = {
      enable = true;
      enableZshIntegration = true;
    };
  };
}
