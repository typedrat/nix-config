# Replaces Claude Code's WebSearch and WebFetch, which return a small model's
# summary under quoting limits, with tools that return source text. Based on
# https://www.jai.one/claude-code-web-tools/. Parallel is a claude.ai connector,
# added on the account rather than here. web-tools.md tells sessions which tool
# to use.
{
  config,
  osConfig,
  lib,
  pkgs,
  ...
}: let
  inherit (osConfig.rat) impermanence;
  hasChrome = config.programs.google-chrome.enable;

  # Starts its own Chrome, with a profile that holds only the accounts signed
  # in to there.
  chromeDevtools = {
    type = "stdio";
    command = "npx";
    args = [
      "-y"
      "chrome-devtools-mcp@1.17.0"
      "--executablePath=${lib.getExe config.programs.google-chrome.package}"
      "--no-performance-crux"
      "--no-usage-statistics"
    ];
    env.CHROME_DEVTOOLS_MCP_NO_UPDATE_CHECKS = "1";
  };

  # The page has no versioned URL. A hash mismatch means that the script
  # changed: read the new one before updating the hash.
  fetchDocSource = pkgs.fetchurl {
    url = "https://www.jai.one/claude-code-web-tools/fetch-doc.py";
    hash = "sha256-dVc11C+0hp//eRvTiptwEgwq+EPe0nYqNyJtSTOV1UI=";
  };
  fetchDocPython = pkgs.python3.withPackages (ps:
    with ps; [
      beautifulsoup4
      markdownify
      pymupdf
      requests
      trafilatura
    ]);
  fetchDoc = pkgs.writeShellScriptBin "fetch-doc" ''
    exec ${lib.getExe fetchDocPython} ${fetchDocSource} "$@"
  '';

  agentBrowser = pkgs.writeShellScriptBin "agent-browser" ''
    export AGENT_BROWSER_EXECUTABLE_PATH="''${AGENT_BROWSER_EXECUTABLE_PATH-${lib.getExe config.programs.google-chrome.package}}"
    exec ${lib.getExe pkgs.agent-browser} "$@"
  '';
in {
  home.packages = [fetchDoc] ++ lib.optional hasChrome agentBrowser;

  # The browser subagent's Chrome profile, and with it its sign-ins.
  home.persistence.${impermanence.persistDir} = lib.mkIf (impermanence.home.enable && hasChrome) {
    directories = [".cache/chrome-devtools-mcp"];
  };

  # The browser subagent starts its own copy, which keeps the tool definitions
  # out of every other session.
  rat.claude-code.excludedMcpServers = ["chrome-devtools"];

  programs.claude-code = {
    settings.permissions.deny = ["WebSearch" "WebFetch" "Agent(web-fetch)"];

    # JSON is valid YAML, so the server definition can go in the frontmatter
    # as it is.
    agents = lib.mkIf hasChrome {
      browser = ''
        ---
        name: browser
        description: Drives a real Chrome for the session that dispatched it - navigating, clicking, filling forms, reading rendered pages, screenshots, network traffic. Dispatch it with the goal and what to bring back; continue it with follow-ups rather than starting a new one.
        mcpServers:
          - chrome-devtools: ${builtins.toJSON chromeDevtools}
        ---

        ${builtins.readFile ./browser.md}'';
    };
  };
}
