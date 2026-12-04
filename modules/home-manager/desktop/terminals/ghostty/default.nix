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
  guiCfg = userCfg.gui or {};
  terminalsCfg = guiCfg.terminals or {};

  # Ghostty marks every newline in PS1 with `%{...%}`, including newlines
  # that powerlevel10k places inside `${...}` expansions. The `}` in the
  # mark closes the expansion early and its tail is printed as literal
  # `:-` and `}}` around the prompt. This copy leaves multiline prompts
  # unmarked; the first line still gets its marks.
  zshIntegration = pkgs.runCommand "ghostty-zsh-integration" {} ''
    cp ${config.programs.ghostty.package}/share/ghostty/shell-integration/zsh/ghostty-integration $out
    substituteInPlace $out --replace-fail '(( ! ps1_changed ))' 'false'
  '';
in {
  config = modules.mkIf (guiCfg.enable && terminalsCfg.ghostty.enable) {
    programs.ghostty = {
      enable = true;
      enableZshIntegration = false;
      settings = {
        shell-integration = "none";
        font-family = [
          "TX-02"
          "Miriam Mono CLM"
          "M PLUS 1 Code"
          "JuliaMono"
          "Symbols Nerd Font"
          "Apple Color Emoji"
          "Noto Sans Devanagari"
        ];
        font-size = 14;
        window-padding-x = 8;
        window-padding-y = 8;
        background-opacity = 0.625;
        # Ghostty requests its blur over ext-background-effect-v1, which
        # Hyprland honours: leaving this off asks Hyprland not to blur the
        # window at all, overriding the compositor's own blur settings.
        background-blur = true;
        keybind = "shift+enter=text:\\x1b\\r";
        # The kernel counts a thread blocked in io_uring_enter with requests
        # in flight as waiting on IO, and Ghostty's io_uring loop always has
        # a pty read pending. That holds system-wide IO pressure
        # (/proc/pressure/io) above 80% while Ghostty is open, and programs
        # that back off under IO pressure, such as Steam's Fossilize shader
        # compiler, throttle themselves to a single paused-and-resumed worker.
        async-backend = "epoll";
      };
    };

    programs.zsh.initContent = ''
      if [[ -n $GHOSTTY_RESOURCES_DIR ]]; then
        source ${zshIntegration}
      fi
    '';

    home.packages = [
      pkgs.xdg-terminal-exec
    ];

    programs.plasma.configFile."kdeglobals".General = {
      TerminalApplication.value = "ghostty";
      TerminalService.value = "com.mitchellh.ghostty.desktop";
    };

    xdg.configFile."xdg-terminals.list".text = ''
      com.mitchellh.ghostty.desktop
    '';
  };
}
