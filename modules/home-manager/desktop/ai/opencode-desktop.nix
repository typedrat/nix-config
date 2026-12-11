{
  osConfig,
  inputs',
  lib,
  ...
}: {
  config = lib.mkIf (osConfig.rat.gui.enable && osConfig.rat.gui.chat.enable) {
    home.packages = [inputs'.llm-agents.packages.opencode2-desktop];
  };
}
