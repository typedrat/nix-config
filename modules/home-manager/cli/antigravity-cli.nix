# Antigravity CLI's instructions, rules and skills, layered from `cli.ai` and
# `cli.ai.antigravity-cli`. They are written to ~/.gemini/config, the global
# customization root Antigravity CLI reads; home-manager's
# programs.antigravity-cli puts skills in ~/.gemini/antigravity-cli/skills,
# which Antigravity CLI 1.5 does not search.
{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}: let
  inherit (lib) modules;
  inherit (config.home) username;
  cliCfg = (osConfig.rat.users.${username} or {}).cli or {};
  layering = import ./ai-layering.nix {inherit lib;};
  effective = layering.mergeHarness cliCfg.ai cliCfg.ai.antigravity-cli;
  root = ".gemini/config";

  textOrSource = value:
    if lib.isPath value
    then {source = value;}
    else {text = value;};

  # A rule without a trigger in its frontmatter is only applied on request.
  # Rules written for other harnesses have none, and they are always loaded
  # there.
  alwaysOn = rule: let
    text = layering.read rule;
  in
    if lib.hasPrefix "---\n" text
    then text
    else "---\ntrigger: always_on\n---\n\n${text}";

  skillEntry = name: source:
    if lib.hm.strings.isPathLike source
    then
      lib.nameValuePair "${root}/skills/${name}" {
        source = pkgs.runCommandLocal "antigravity-cli-skill-${name}" {} ''
          source=${lib.escapeShellArg "${source}"}
          if [[ -d "$source" ]]; then
            ln -s "$source" "$out"
          else
            mkdir "$out"
            ln -s "$source" "$out/SKILL.md"
          fi
        '';
      }
    else lib.nameValuePair "${root}/skills/${name}/SKILL.md" {text = source;};
in {
  config = modules.mkIf (cliCfg.enable && cliCfg.ai.enable) {
    # Used only for MCP servers, merged into ~/.gemini/config/mcp_config.json
    # at activation because Antigravity CLI writes that file too. Removing a
    # server here does not remove it from the file.
    programs.antigravity-cli = {
      enable = true;
      # ai.nix installs Antigravity CLI inside the agent slice.
      package = null;
      mutableSettings = true;
      enableMcpIntegration = true;
    };

    home.file = lib.mkMerge [
      (modules.mkIf (effective.context != "") {
        "${root}/AGENTS.md" = textOrSource effective.context;
      })
      (lib.mapAttrs' (name: rule: lib.nameValuePair "${root}/rules/${name}.md" {text = alwaysOn rule;}) effective.rules)
      (lib.mapAttrs' skillEntry effective.skills)
    ];
  };
}
