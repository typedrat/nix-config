{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}: let
  inherit (lib) modules;
  inherit (config.home) username homeDirectory;
  userCfg = osConfig.rat.users.${username} or {};
  cliCfg = userCfg.cli or {};
  claudeCfg = cliCfg.ai.claude-code;
  effective = (import ../ai-layering.nix {inherit lib;}).mergeHarness cliCfg.ai claudeCfg;

  hasUserSecrets = builtins.pathExists (config.rat.userSecretsDir + "/github.yaml");

  # Settings that would expose private details in this public repository,
  # such as autoMode rules naming collaborators. Claude Code reads them via
  # --settings, which merges list keys with settings.json instead of
  # replacing them. The flag is only added once sops-nix has decrypted the
  # file, so a missing secret leaves Claude Code startable.
  # Remote Control refuses to start unless the flag follows its subcommand.
  hasPrivateSettings = builtins.pathExists (config.rat.userSecretsDir + "/claude-code.yaml");
  withPrivateSettings = pkg:
    if !hasPrivateSettings
    then pkg
    else let
      exe = pkg.meta.mainProgram;
      settingsPath = config.sops.secrets."claude-code/settings".path;
    in
      pkgs.symlinkJoin {
        name = "${pkg.name}-private-settings";
        paths = [pkg];
        nativeBuildInputs = [pkgs.makeWrapper];
        postBuild = ''
          wrapProgram "$out/bin/${exe}" \
            --run 'if [ -r "${settingsPath}" ]; then
              case "''${1-}" in
                remote-control | rc) set -- "$1" --settings "${settingsPath}" "''${@:2}" ;;
                *) set -- --settings "${settingsPath}" "$@" ;;
              esac
            fi'
        '';
        inherit (pkg) meta;
        passthru = pkg.passthru or {};
      };
  impermanenceCfg = osConfig.rat.impermanence;
  inherit (impermanenceCfg) persistDir;
  inherit (config.programs.claude-code) configDir;
in {
  options.rat.claude-code.appOwned = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [];
    description = ''
      Paths under Claude Code's configuration directory that Claude Code
      maintains itself rather than Nix. scripts/claude-config-drift.sh leaves
      them out of its report.
    '';
  };

  options.rat.claude-code.excludedMcpServers = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [];
    description = ''
      Names of shared MCP servers that Claude Code does not load in every
      session. Other coding agents still get them.
    '';
  };

  config = modules.mkIf (cliCfg.enable && cliCfg.development.enable) {
    # claude.ai's skill sync writes here.
    rat.claude-code.appOwned = ["skills/synced"];

    rat.userSecrets = lib.mkMerge [
      (lib.mkIf hasUserSecrets {
        github.personalAccessToken = {};
      })
      (lib.mkIf hasPrivateSettings {
        claude-code.settings = {};
      })
    ];

    home.packages = [pkgs.cclogviewer];

    programs.claude-code = {
      enable = true;
      # nixpkgs' claude-code with skrabe's system-prompt + system-
      # reminder overrides applied via tweakcc-fixed at build time.
      # See packages/claude-code-patched.nix.
      package = osConfig.rat.agentSlice.wrap (withPrivateSettings pkgs.claude-code-patched);

      plugins = modules.mkIf config.catppuccin.enable {
        catppuccin = "${pkgs.claude-themes}/catppuccin";
      };

      settings = lib.mkMerge [
        claudeCfg.settings
        # A plugin theme is selected as custom:<plugin>:<file slug>.
        (modules.mkIf config.catppuccin.enable {
          theme = modules.mkDefault "custom:catppuccin:catppuccin-${config.catppuccin.flavor}";
        })
        (modules.mkIf config.programs.peon-ping.enable {
          hooks = let
            peon = matcher: async: {
              inherit matcher;
              hooks = [
                ({
                    type = "command";
                    command = "\${CLAUDE_CONFIG_DIR:-$HOME/.claude}/hooks/peon-ping/peon.sh";
                    timeout = 10;
                  }
                  // lib.optionalAttrs async {inherit async;})
              ];
            };
          in {
            SessionStart = [(peon "" false)];
            SessionEnd = [(peon "" true)];
            SubagentStart = [(peon "" true)];
            SubagentStop = [(peon "" true)];
            UserPromptSubmit = [(peon "" true)];
            Stop = [(peon "" true)];
            Notification = [(peon "" true)];
            PermissionRequest = [(peon "" true)];
            PostToolUseFailure = [(peon "Bash" true)];
            PreCompact = [(peon "" true)];
          };
        })
      ];

      inherit (effective) context rules skills;
    };

    # These replace files that predate home-manager owning them. Changes made
    # from Claude Code's UI to the read-only settings.json last one session.
    home.file = lib.mkMerge [
      (modules.mkIf (claudeCfg.settings != {}) {
        "${configDir}/settings.json".force = true;
      })
      (modules.mkIf (effective.context != "") {
        "${configDir}/CLAUDE.md".force = true;
      })
      (lib.mapAttrs' (name: _: lib.nameValuePair "${configDir}/rules/${name}.md" {force = true;}) effective.rules)
      (lib.mapAttrs' (name: _: lib.nameValuePair "${configDir}/skills/${name}" {force = true;}) effective.skills)
      (modules.mkIf config.programs.peon-ping.enable {
        # The wrapper, not share/peon-ping/peon.sh: it carries the runtime PATH.
        ".claude/hooks/peon-ping/peon.sh".source = lib.getExe' config.programs.peon-ping.package "peon";
      })
    ];

    # Add ~/.local/bin to PATH
    home.sessionPath = [
      "${homeDirectory}/.local/bin"
    ];

    programs.git.ignores = [
      ".claude/settings.local.json"
      "AGENTS.local.md"
      "CLAUDE.local.md"
    ];

    programs.zsh.initContent = lib.mkIf hasUserSecrets (lib.mkBefore ''
      export GITHUB_PERSONAL_ACCESS_TOKEN=$(cat ${config.sops.secrets."github/personalAccessToken".path})
    '');

    home.persistence.${persistDir} = modules.mkIf impermanenceCfg.home.enable {
      directories = [
        ".claude"
        ".config/codebook"
        ".local/share/codebook"
      ];
      files = [".claude.json"];
    };
  };
}
