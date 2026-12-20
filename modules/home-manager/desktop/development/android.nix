{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}: let
  inherit (lib.modules) mkIf mkMerge;
  inherit (config.home) username;
  userCfg = osConfig.rat.users.${username} or {};
  cliCfg = userCfg.cli or {};
  guiCfg = userCfg.gui or {};
  developmentCfg = guiCfg.development or {};
  impermanenceCfg = osConfig.rat.impermanence;
  inherit (impermanenceCfg) persistDir cacheRoot;

  studioEnable = guiCfg.enable && developmentCfg.enable && (developmentCfg.android.enable or false);
  # adb is also a command-line development tool, so it is installed without
  # the graphical tools.
  adbEnable = studioEnable || (cliCfg.enable && cliCfg.development.enable);
in {
  config = mkMerge [
    (mkIf adbEnable {
      home.packages = [pkgs.android-tools];

      home.persistence.${persistDir} = mkIf impermanenceCfg.home.enable {
        # adb's host key (which devices have authorized) and the debug signing keystore
        directories = [".android"];
      };
    })

    (mkIf studioEnable {
      home.packages = with pkgs; [
        android-studio
        qtscrcpy
      ];

      home.persistence = mkIf impermanenceCfg.home.enable {
        # IDE settings, plugins and license state
        ${persistDir}.directories = [
          ".config/Google"
          ".local/share/Google"
        ];

        # Everything here is downloaded or rebuilt on demand, and the emulator
        # disk images are several gigabytes that rewrite constantly.
        ${cacheRoot}.directories = [
          ".cache/Google"
          ".gradle"
          ".android/avd"
          "Android/Sdk"
        ];
      };
    })
  ];
}
