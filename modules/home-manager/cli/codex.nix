# Codex's instructions and skills, layered from `cli.ai` and `cli.ai.codex`.
{
  config,
  osConfig,
  lib,
  ...
}: let
  inherit (lib) modules;
  inherit (config.home) username;
  cliCfg = (osConfig.rat.users.${username} or {}).cli or {};
  layering = import ./ai-layering.nix {inherit lib;};
  effective = layering.mergeHarness cliCfg.ai cliCfg.ai.codex;

  # Codex's own rules/ directory holds command-approval policy rather than
  # instructions, so the Markdown rules are appended to AGENTS.md instead.
  context = layering.inlineRules effective;
in {
  config = modules.mkIf (cliCfg.enable && cliCfg.ai.enable) {
    programs.codex = {
      enable = true;
      # ai.nix installs Codex inside the agent slice.
      package = null;
      inherit context;
      inherit (effective) skills;
    };

    # Codex creates an empty AGENTS.md on first run.
    home.file.".codex/AGENTS.md" = modules.mkIf (context != "") {force = true;};
  };
}
