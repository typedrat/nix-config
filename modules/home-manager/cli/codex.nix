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

  # Codex's own entry for Linear is named `linear`; the shared server takes
  # that name so the merge updates it instead of adding a second one.
  sharedServers = config.programs.mcp.servers;
  servers =
    removeAttrs sharedServers ["linear-server"]
    // lib.optionalAttrs (sharedServers ? linear-server) {linear = sharedServers.linear-server;};

  # programs.mcp.servers fills every unset field with null or {}.
  toCodexMcp = declared: let
    server = lib.filterAttrs (_: value: value != null && value != {}) declared;
  in
    if server ? url
    then
      {inherit (server) url;}
      // lib.optionalAttrs (server ? headers) {http_headers = server.headers;}
    else
      {
        inherit (server) command;
        args = server.args or [];
      }
      // lib.optionalAttrs (server ? env) {inherit (server) env;};
in {
  config = modules.mkIf (cliCfg.enable && cliCfg.ai.enable) {
    programs.codex = {
      enable = true;
      # ai.nix installs Codex inside the agent slice.
      package = null;
      inherit context;
      inherit (effective) skills;

      # The Codex desktop application writes config.toml too, so these are
      # merged into it at activation rather than replacing it. Removing a
      # server here does not remove it from the file.
      mutableSettings = true;
      settings.mcp_servers = lib.mapAttrs (_: toCodexMcp) servers;
    };

    # Codex creates an empty AGENTS.md on first run.
    home.file.".codex/AGENTS.md" = modules.mkIf (context != "") {force = true;};
  };
}
