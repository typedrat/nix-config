{
  osConfig,
  inputs,
  lib,
  pkgs,
  ...
}: let
  inherit (lib.modules) mkIf;

  impermanenceCfg = osConfig.rat.impermanence;
  inherit (impermanenceCfg) persistDir;
in {
  imports = [
    inputs.nixcord.homeModules.nixcord
  ];

  config = mkIf (osConfig.rat.gui.enable && osConfig.rat.gui.chat.enable) {
    programs.nixcord = {
      enable = true;

      discord.electron = {
        enable = true;
        clientMod = "equicord";
        krisp.enable = true;
        # Chromium refuses VA-API on NVIDIA's driver unless told otherwise, and
        # without hardware decoding Discord falls back to OpenH264, which
        # garbles some senders' H.264 screen shares and camera streams.
        commandLineArgs = lib.lists.optionals osConfig.rat.hardware.nvidia.enable [
          "--enable-features=VaapiOnNvidiaGPUs,VaapiIgnoreDriverChecks"
        ];
      };

      config = {
        useQuickCss = true;
        enabledThemeLinks = [
          "https://catppuccin.github.io/discord/dist/catppuccin-frappe-lavender.theme.css"
        ];
        plugins = {
          sendTimestamps.enable = true;
          readAllNotificationsButton.enable = true;
        };
      };
      extraConfig.plugins.GithubPrivateEmbeds = {
        enable = true;
        ghPath = lib.getExe pkgs.gh;
      };
      userPlugins.githubPrivateEmbeds = ../../../../users/awilliams/discord-plugins/githubPrivateEmbeds;

      quickCss = ''
        :root {
            --font-primary: sans-serif;
            --font-display: sans-serif;
            --font-headline: sans-serif;
            --font-code: monospace;
        }
      '';
    };

    home.persistence.${persistDir} = mkIf impermanenceCfg.home.enable {
      directories = [".config/discord" ".config/Vesktop" ".config/Vencord" ".config/Equicord"];
    };
  };
}
