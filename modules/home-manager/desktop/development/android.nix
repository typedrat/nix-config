{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}: let
  inherit (lib.modules) mkIf;
  inherit (config.home) username;
  userCfg = osConfig.rat.users.${username} or {};
  guiCfg = userCfg.gui or {};
  developmentCfg = guiCfg.development or {};
  impermanenceCfg = osConfig.rat.impermanence;
  inherit (impermanenceCfg) persistDir cacheRoot;
in {
  config = mkIf (guiCfg.enable && developmentCfg.enable && (developmentCfg.android.enable or false)) {
    home.packages = with pkgs; [
      android-studio
      android-tools
      qtscrcpy
    ];

    home.persistence = mkIf impermanenceCfg.home.enable {
      ${persistDir}.directories = [
        # IDE settings, plugins and license state
        ".config/Google"
        ".local/share/Google"
        # adb's host key (which devices have authorized) and the debug signing keystore
        ".android"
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
  };
}
