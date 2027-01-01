{
  config,
  pkgs,
  lib,
  inputs,
  ...
}: let
  hostname = config.networking.hostName;
in {
  home-manager.users.awilliams.imports = [
    ./awilliams/claude/web-tools.nix
    ./awilliams/synapdeck.nix
  ];

  rat.users.awilliams = {
    uid = 1000;
    isNormalUser = true;
    home = "/home/awilliams";
    extraGroups =
      [
        "audio"
        "dialout"
        "games"
        "wheel"
      ]
      ++ lib.optionals config.rat.gaming.enable [
        "gamemode"
      ]
      ++ lib.optionals config.rat.hardware.esp32Dev.enable [
        "plugdev"
      ];
    shell = pkgs.zsh;
    sshKeys = [
      "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAypJPWa8f9pjrdsdtHxd9JlDrr9QaGU6d+AfbF3Bqg0UGL1RTWRMOFbYEuWUZBR9/PBiQYfPvsTgTsEHh8O7DflypNtzetVGRhYQhU8VgxglWYk4eVbJSRAHAZChuFp0cqLBou+QEEcp20RqEH2Ci2HBg8S8Ud2O6ivQnfffj4MBllJiFni6OF2oXJYL3uRIP+Zp+042QOHuiGwIgj8ABIhy6yc6+qJNabuBTGRvYNoOb9LaMCKiOgpFSGGAUpW9H9tsYB6Ye8MqV2FJqNa1OIufAYMbEjcrS+C3GwC5wRkUg43lrd7MCiirllIp8Zvzw4+TneuL5yc6qyvUWoLNvTpHzs0BmR2x2zH8fIq0bT6jWld3Z9GnxfAwalBJHgc4OYb5wr8qoj7jSNCleOQXtYHfGbfkAy3xpQiti2wPImtODz39Ia83DtC+fMYppTqbIJOVy/w9K3WOxPzTZggKxTmSXfnXXPQ7OLyQ3yLuBfPbq3HX+vnu5N46JH596zijyUfEFyKQbbiBFIxaooAftfK76gyln5cUfs580KtPOuUfNpxX1YlogL7Mtow7Ftoe7PjZ8MTij/QZz7O0fB6BRxjUh1yggvAkpY8VcVazAWhlsMWbeUxVkCIy88ygdjyMqSgbW2T0KKISFIyRml+YXPXKt6MUYvriIgz7ja6XKuei/R5ybqKO8BuhT75ukkGrMRl7qGFNKjpbjxcW4RfWFQyLQaBvF2ZV+2yaXlJU3GznfFjFvTE+MfqZ9w2EHKGuwtPolRbHMVAXekzucikIN8gaH2bT5KBMQjVWsckhzeRxi/LPt7G8OT8T9y2XeTs/2WUTa2or8tukVJmvRWlSeKUq54xk7BgeUYPufj40/Ey/jWb6VRj7o0f3Vj2xvw3mMT5FJMYUQ0W2p0qmUMlsi6qQjhvTLoTAB7KojFwnJ5somQUMlDMRCi3aPqGTSUmC4WDyjHnOaYURDhaXwp2uHPrJSTodwXFPWBzYksQxNtUXOp1vM9rqUQQ3lis0LOEt4qGqQ+xPfPJYQYKpvVLxScbX4oseVRGqwshnTbJ49DFTrhjsvARRaDc9aYEwP9dkTDwEtBCfd6byiWw8QjqjMvBup4OYKMBZp74mDy5gP32130/sm2a9M6Xep15O097Q1/uEFPfGen8Pg8fCJG2z0wgPinWia8eTIxk5O2EUX2dHI9EHVcQLzjE8xclC1i7AR2tzIBM6z9kbCO3CxTIbYIZVAvHLoI4HFC4uCFnq2I6U7FASczpOI9qzpS3MqvY1VLtAxScO3MyxOyciXRUPoe47REMczWyvH9r8J6KymPHzUC6Cig59D6eR/AdgEGG+GguC4/6tUPVuIIMYvHfuyLxIRwIDt/IMTgZ6Fbly6UsRlwDgERzO4LUN52Vwwh2qX+9oiue07uiVUFbm3xFf71UzQti+YuL6RHEio4jfOLUMS80F5vfbSNQke2taXz6EmUhzRe/C3SoDj91TpciN6er6MwLFDy1/BAzZL+70Oz14OCq0+FfZy0QI/YXFEWVtMbcdYbEtkzHsQTeQR8PLYShL7/CM5tsdgp2vKiPnXxGpBHIuguS1jwO0p4gf51XVqoy/RzI6+vo//nb7gqgv2/1ayg6r/I755dSOqkJ8wlFPaDY4dlu3DE2eFoL7slEihRC0PqHM47S79Atn/jBjhGdqR4Cym27hlA632G1eI4smdGh3LiOD3a8sqP+h+RfZSvSGzOnUsiRDDhCq+zzQZPeXnNOUs4wIWSUJOBIAAT/pBlY6rhDlwaaj+JJr7S31U awilliams@ulysses"
      "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVA7DNxwXHoR5e87NgUGH/OWqoydIxqAno1AAWYyzvXymCn6PV80kKfRMFGrKpdw7Iu0cPLPQpz1PhoGM64YrkTsQDmtOGa7Qa2/+JB5qPdcs+iLvXjIWLy0IoSFtgsWa8E4bkuWuRpviKDm0uwGa1vOVA/0AqTBzUAm42KP3Wmu9zuchGRfQeiLcgOWk4FGjvp+XwFstD86oLW2LtvCWYDHcRCrcLokELERNg1Fm31XSRUumNmsMFaU/+Kck42TxomwtGzHXcYU7mTFCEmi9GO8IAN6IGot+rOAOLI4q8xLC3HcTGzOkhqM2n0Q8dSVI54UIWOw5BrWJOehN+0fHTNcA33M/sVSDvU5z8+xIraU8MnsfXrjLF+7v2Opc7xZc2AzZmGPLPkFoHxEeywa/lR2rIm62FnL1Mx1yVpmHK2EaL0CKrVHMUGUyH546k9DxzWhQIZKIL/IQ3CVeuma/kEVEu9ULrYNaC5yO/ouCInCGH5cGfetXXKTzm3ZeMSTIk5BPsMft2c+ekexzJcfbJxRMjgNnGz2gyz0kHJF9IjHqBFAGJUqsWRExydz7dnVeklbkitOMkU6iXGCFOj3noNo/BRTNLIGixymxO10QppdX30LoJMtHzbu+9uwf2O4xg3fCfEkF0c/EUkaUJViWYc11d8q1tIAeJCQT/iM+tVsozVK4f0VHDqeJr6KUX0h4pFo81fEw5soIcg7R21H2qFx26CGfpg2trRWlXa5Lj74BoCAf6Mrmo9ayZ1OnGHoZ2wJRqmsHFnn6+0ETaFdc1Yj0bRsiBz3bzan0kabrSRdJe2UALZB/A1Jb5p4t6ugUcdjEJO+28uiUAw9S8XYCpDRH5lsJWYnuWiDzF/htb4AC+o5+d0hSWc71RjN4abb7gdS0QWDWFK+7KwpLaR8nCf/nOQA6RTogvwZswUL2EBvmxkPNR3Hia6uOlNmMMohAB+6bbR+OiDek8yO/jAi5TOqWVS9IFAOOR2+YMNLuc3VVoiwdwtTbnbs+78BnHKYAiKV0VXrLHEyXfkUHgytXB4i+H0E8fDS4yQ2hVU37DWdIqb5QY/S7jWXdaT9qub9txR/twOC7cjKHcYvKVqa6WY8pxCOwhq8Ywtlbyr06gpFbB4ybExXGERUq/PwHSVgcrmmzNEpZSP1uNg1xYgWlG6iHYmRsjwrWSywC088hXBGg1PezlAY89PYqpf6U7EqYiqZ9dvgpJOkiIb02+9WUtyBPqnqZwsHBDxA0jv3vqaNNCpITpqoaH+kFXjzkoDjt7Hkcr2PCAwTzzQ2DK/JoDBdpH5KjHLPhwkMLSjwwLc8e3vTA357V3C6CmkGrAJg9i5upIDKNAcGJffpy9uuG7SYry/9ncUM3KHqKBb5rte6pohnVDfb+Yj/ai87PFJVkeMXvPmHubqNLWAu0jcRLTv6C3oK6O394XPVeFvW7Owpy7M07jwvQdrW4QFJZcIr8MKcuxBjY2ubF6jHzd6uP0BxgWA6av37CMUePS6rNkb4vYrq1oAPhz4Y+fLE2GjHsEiPk8YzXRAx82FG3TkpMaGxyxrbi5nxYrZd39+Oi4Qx9JweohhizMyAnsz9JGPtRWR4vCCxP7NVP9zfKRuMPZw7jyMhczTbjUVgJ+5vvDI/lHKs5+H9g9wm5w2iV0FpaP1cNaGsdc0ZajsshWtewXMR7nuLg9MvJKc3zGqhrzVtjPqtz5k0Uvf+ocbX2QOi89K1zgRt6PWl8liig4gbWtqwO2RdfJ3FUXbeqUHYpvbIN/Mb1bt6+zBtr90el/rpJ/7 awilliams@iserlohn"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFCm+qnsWUuTDU6IgvxPAkfe6dnwwomGQXlM9c2yUqlJ awilliams@hyperion"
      "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBLI5a9axsIGCRFLzb9lviLINzebCWV68O94WlXRnMkEKO8uqLAJHGy2aw8i/rB4TcLfqP5lBvOZn0nCNRTvZIRg= awilliams@ipad"
      "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIJcXA2Ai6aGNe5aPvgaoi4OrC9wVl8kykZgP0y++2mxkAAAABHNzaDo= alexis@typedr.at"
    ];

    cli.enable = true;
    cli.ai.context = ./awilliams/ai/context.md;
    cli.ai.rules = {
      no-find-root = ./awilliams/ai/rules/no-find-root.md;
    };
    cli.ai.skills.blood = pkgs.callPackage "${inputs.blood-nix}/pkgs/blood-skill/nix-managed.nix" {
      blood-skill = {
        inherit (pkgs.blood-lang) version;
        outPath = "${pkgs.blood-lang}/share/skills/blood-lang/blood";
      };
      readme = "${inputs.blood-nix}/README.md";
    };
    cli.ai.skills.research-sources = "${pkgs.research-sources}/share/research-sources/skill";
    cli.ai.skills.worktrunk = "${pkgs.worktrunk}/share/skills/worktrunk/worktrunk";
    cli.ai.skills.wt-switch-create = "${pkgs.worktrunk}/share/skills/worktrunk/wt-switch-create";
    cli.ai.opencode.settings.permissions = [
      {
        action = "external_directory";
        resource = "~/Development/vira/*";
        effect = "allow";
      }
    ];
    cli.ai.claude-code = {
      context = ./awilliams/claude/web-tools.md;
      # Renders for Claude's Artifact tool, which OpenCode doesn't have.
      skills.doc-artifact = ./awilliams/claude/skills/doc-artifact;
      settings = {
        env.CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1";
        editorMode = "normal";
        verbose = true;
        alwaysThinkingEnabled = true;
        showThinkingSummaries = true;
        permissions.defaultMode = "auto";
        skipAutoPermissionPrompt = true;
        skipWorkflowUsageWarning = true;
        remoteControlAtStartup = true;
        agentPushNotifEnabled = true;
        inputNeededNotifEnabled = true;
        preferredNotifChannel = "ghostty";
        statusLine = {
          type = "command";
          command = lib.getExe (pkgs.writeShellApplication {
            name = "claude-statusline";
            runtimeInputs = with pkgs; [git jq];
            # Every lookup is allowed to come up empty.
            bashOptions = [];
            text = builtins.readFile ./awilliams/claude/statusline.sh;
          });
        };
        trustedDirectories = ["/home/awilliams/Development/vira"];
        enabledPlugins = {
          "superpowers@superpowers-marketplace" = true;
          "cloudflare@cloudflare" = true;
          "cc-plugin-you-should-know@builtin" = true;
          "posthog@anthropic-plugin-directory" = true;
          "modern-web-guidance@googlechrome" = true;
          "synapdeck@synapdeck" = true;
          "frontend-design@claude-plugins-official" = false;
          "code-review@claude-plugins-official" = false;
          "productivity@synced" = false;
          "product-management@synced" = false;
          "engineering@synced" = false;
        };
        extraKnownMarketplaces =
          lib.mapAttrs (_: repo: {
            source = {
              source = "github";
              inherit repo;
            };
          }) {
            superpowers-marketplace = "obra/superpowers-marketplace";
            comfyui-mcp = "artokun/comfyui-mcp";
            cloudflare = "cloudflare/skills";
            googlechrome = "GoogleChrome/modern-web-guidance";
            reva = "cyberkaida/reverse-engineering-assistant";
            synapdeck = "synapdeck/skills";
          };
      };
    };
    cli.ai.peon-ping = {
      packs = [
        "glados"
        "ocarina_of_time"
        {
          name = "bender";
          src = pkgs.peon-ping-packs.bender;
        }
        {
          name = "solaire";
          src = pkgs.peon-ping-packs.solaire;
        }
        {
          name = "moira";
          src = pkgs.peon-ping-packs.overwatch.moira;
        }
      ];
      settings = {
        default_pack = "glados";
        pack_rotation = ["glados" "ocarina_of_time" "bender" "moira"];
        pack_rotation_mode = "random";
        # Claude Code posts its own notifications; peon-ping only plays sounds.
        desktop_notifications = false;
      };
    };
    theming.enable = true;

    # Desktop wallpaper, shared by the KDE desktop/lock screen and Hyprland.
    gui.wallpaper.image = "${inputs.wallpapers}/__ginga_eiyuu_densetsu_drawn_by_hatakaze171__085aa73d9a05ec09234d39f5921efb44.png";

    # Security key support (GPG with hardware key)
    securityKey.enable = true;

    # Skyscraper ROM scraper
    skyscraper = {
      enable = true;
      romsPath = "/home/awilliams/Games/retro/export/es-de/roms";
      frontend = "esde";
      region = "us";
    };

    # Git configuration
    git = {
      name = "Alexis Williams";
      email = "alexis@typedr.at";
      signing = {
        key = "~/.ssh/id_ed25519_sk";
        format = "ssh";
        signByDefault = false;
      };
    };

    # TODO: re-enable once anki builds again; nixpkgs' anki can't find tomlkit
    # for hatchling.
    gui.productivity.anki = {
      enable = false;
      sync.enable = true;
    };

    # Email accounts
    email.accounts = {
      Personal = {
        address = "alexis@typedr.at";
        realName = "Alexis Williams";
        primary = true;
        flavor = "gmail.com";
      };

      Backup = {
        address = "typedrat@gmail.com";
        realName = "Alexis Williams";
        flavor = "gmail.com";
      };

      Work = {
        address = "alexis@synapdeck.com";
        realName = "Alexis Williams";
        flavor = "gmail.com";
      };
    };

    # Rclone remotes
    rclone.remotes =
      {
        b2 = {
          type = "b2";
          config = {};
          secrets = {
            # Secret names that will be resolved to paths by the home-manager module
            account = "b2/keyId";
            key = "b2/applicationKey";
          };
        };

        workdrive = {
          type = "drive";
          config = {
            service_account_file = "work-gdrive/serviceAccount";
            impersonate = "alexis@synapdeck.com";
            scope = "drive";
          };
        };

        workdrive-shared = {
          type = "drive";
          config = {
            service_account_file = "work-gdrive/serviceAccount";
            impersonate = "alexis@synapdeck.com";
            scope = "drive";
            team_drive = "0AEjPQYC7XEWcUk9PVA";
          };
        };

        brick = {
          type = "sftp";
          config = {
            host = "brick.lan";
            user = "root";
            key_file = "id_ed25519";
          };
        };
      }
      // lib.optionalAttrs (hostname != "hyperion") {
        hyperion = {
          type = "sftp";
          config = {
            host = "hyperion.lan";
            user = "awilliams";
            key_file = "id_ed25519";
          };
        };
      }
      // lib.optionalAttrs (hostname != "ulysses") {
        ulysses = {
          type = "sftp";
          config = {
            host = "ulysses.lan";
            user = "awilliams";
            key_file = "id_ed25519";
          };
        };
      }
      // lib.optionalAttrs (hostname != "iserlohn") {
        iserlohn = {
          type = "sftp";
          config = {
            host = "iserlohn.lan";
            user = "awilliams";
            key_file = "id_ed25519";
          };
        };

        iserlohn-media = {
          type = "alias";
          config = {
            remote = "iserlohn:/mnt/media";
          };

          mount = {
            enable = true;
            path = "mnt/iserlohn-media";
          };
        };
      };

    mime = {
      enable = true;
      associations.added = lib.genAttrs [
        "image/jpeg"
        "image/png"
        "image/gif"
        "image/tiff"
        "image/webp"
        "image/heif"
        "image/heic"
        "image/jxl"
        "image/jp2"
        "image/svg+xml"
        "image/x-exr"
        "image/x-pcx"
        "image/x-portable-bitmap"
        "image/x-portable-graymap"
        "image/x-portable-pixmap"
      ] (_: "org.libvips.vipsdisp.desktop");
      defaultApplications = {
        "inode/directory" = "org.kde.dolphin.desktop";

        # Document formats
        "application/pdf" = "org.kde.okular.desktop";
        "application/postscript" = "org.kde.okular.desktop";
        "application/eps" = "org.kde.okular.desktop";
        "image/x-eps" = "org.kde.okular.desktop";
        "image/vnd.djvu" = "org.kde.okular.desktop";
        "image/x-djvu" = "org.kde.okular.desktop";
        "application/epub+zip" = "org.kde.okular.desktop";

        # Text and source code
        "text/plain" = "dev.zed.Zed.desktop";
        "text/x-log" = "dev.zed.Zed.desktop";
        "text/x-readme" = "dev.zed.Zed.desktop";
        "text/markdown" = "dev.zed.Zed.desktop";
        "text/x-markdown" = "dev.zed.Zed.desktop";

        # Web browser
        "text/html" = "zen-beta.desktop";
        "application/xhtml+xml" = "zen-beta.desktop";
        "x-scheme-handler/http" = "zen-beta.desktop";
        "x-scheme-handler/https" = "zen-beta.desktop";
        "x-scheme-handler/about" = "zen-beta.desktop";
        "x-scheme-handler/unknown" = "zen-beta.desktop";

        # Claude Code writes this desktop entry itself on startup, but can't
        # register it here while mimeapps.list is a read-only Nix store link.
        "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";

        # Web languages
        "text/css" = "dev.zed.Zed.desktop";
        "text/javascript" = "dev.zed.Zed.desktop";
        "application/javascript" = "dev.zed.Zed.desktop";
        "application/x-javascript" = "dev.zed.Zed.desktop";
        "application/typescript" = "dev.zed.Zed.desktop";
        "application/json" = "dev.zed.Zed.desktop";
        "application/x-json" = "dev.zed.Zed.desktop";

        # Programming languages
        "text/x-python" = "dev.zed.Zed.desktop";
        "text/x-python3" = "dev.zed.Zed.desktop";
        "application/x-python" = "dev.zed.Zed.desktop";
        "text/x-rust" = "dev.zed.Zed.desktop";
        "text/rust" = "dev.zed.Zed.desktop";
        "text/x-go" = "dev.zed.Zed.desktop";
        "text/x-java" = "dev.zed.Zed.desktop";
        "text/x-c" = "dev.zed.Zed.desktop";
        "text/x-c++" = "dev.zed.Zed.desktop";
        "text/x-c++hdr" = "dev.zed.Zed.desktop";
        "text/x-c++src" = "dev.zed.Zed.desktop";
        "text/x-chdr" = "dev.zed.Zed.desktop";
        "text/x-csrc" = "dev.zed.Zed.desktop";
        "text/x-ruby" = "dev.zed.Zed.desktop";
        "text/x-php" = "dev.zed.Zed.desktop";
        "text/x-csharp" = "dev.zed.Zed.desktop";
        "text/x-scala" = "dev.zed.Zed.desktop";
        "text/x-kotlin" = "dev.zed.Zed.desktop";
        "text/x-swift" = "dev.zed.Zed.desktop";

        # Shell scripts
        "text/x-sh" = "dev.zed.Zed.desktop";
        "text/x-shellscript" = "dev.zed.Zed.desktop";
        "application/x-sh" = "dev.zed.Zed.desktop";
        "application/x-shellscript" = "dev.zed.Zed.desktop";
        "text/x-bash" = "dev.zed.Zed.desktop";
        "text/x-zsh" = "dev.zed.Zed.desktop";

        # Configuration files
        "application/xml" = "dev.zed.Zed.desktop";
        "text/xml" = "dev.zed.Zed.desktop";
        "application/yaml" = "dev.zed.Zed.desktop";
        "application/x-yaml" = "dev.zed.Zed.desktop";
        "text/yaml" = "dev.zed.Zed.desktop";
        "text/x-yaml" = "dev.zed.Zed.desktop";
        "application/toml" = "dev.zed.Zed.desktop";
        "text/toml" = "dev.zed.Zed.desktop";
        "application/x-toml" = "dev.zed.Zed.desktop";
        "text/x-ini" = "dev.zed.Zed.desktop";
        "text/x-config" = "dev.zed.Zed.desktop";

        # Nix
        "text/x-nix" = "dev.zed.Zed.desktop";

        # Video formats
        "video/mp4" = "mpv.desktop";
        "video/x-matroska" = "mpv.desktop";
        "video/webm" = "mpv.desktop";
        "video/mpeg" = "mpv.desktop";
        "video/x-msvideo" = "mpv.desktop";
        "video/quicktime" = "mpv.desktop";
        "video/x-flv" = "mpv.desktop";
        "video/x-m4v" = "mpv.desktop";
        "video/3gpp" = "mpv.desktop";
        "video/3gpp2" = "mpv.desktop";
        "video/ogg" = "mpv.desktop";
        "video/x-ogm" = "mpv.desktop";
        "video/x-theora" = "mpv.desktop";
        "video/mp2t" = "mpv.desktop";
        "video/vnd.mpegurl" = "mpv.desktop";
        "video/x-ms-wmv" = "mpv.desktop";
        "video/x-ms-asf" = "mpv.desktop";
        "video/x-flc" = "mpv.desktop";
        "video/x-flic" = "mpv.desktop";
        "application/vnd.rn-realmedia" = "mpv.desktop";
        "application/x-matroska" = "mpv.desktop";

        # Audio formats
        "audio/mpeg" = "mpv.desktop";
        "audio/mp3" = "mpv.desktop";
        "audio/mp4" = "mpv.desktop";
        "audio/x-m4a" = "mpv.desktop";
        "audio/flac" = "mpv.desktop";
        "audio/x-flac" = "mpv.desktop";
        "audio/ogg" = "mpv.desktop";
        "audio/x-vorbis+ogg" = "mpv.desktop";
        "audio/x-opus+ogg" = "mpv.desktop";
        "audio/opus" = "mpv.desktop";
        "audio/x-wav" = "mpv.desktop";
        "audio/wav" = "mpv.desktop";
        "audio/aac" = "mpv.desktop";
        "audio/x-aac" = "mpv.desktop";
        "audio/webm" = "mpv.desktop";
        "audio/x-matroska" = "mpv.desktop";
        "audio/x-ape" = "mpv.desktop";
        "audio/x-wavpack" = "mpv.desktop";
        "audio/x-tta" = "mpv.desktop";
        "audio/x-ms-wma" = "mpv.desktop";
        "application/ogg" = "mpv.desktop";

        # Common raster formats
        "image/jpeg" = "org.nomacs.ImageLounge.desktop";
        "image/png" = "org.nomacs.ImageLounge.desktop";
        "image/gif" = "org.nomacs.ImageLounge.desktop";
        "image/bmp" = "org.nomacs.ImageLounge.desktop";
        "image/x-bmp" = "org.nomacs.ImageLounge.desktop";
        "image/x-ms-bmp" = "org.nomacs.ImageLounge.desktop";
        "image/tiff" = "org.nomacs.ImageLounge.desktop";
        "image/webp" = "org.nomacs.ImageLounge.desktop";
        "image/vnd.wap.wbmp" = "org.nomacs.ImageLounge.desktop";

        # Modern formats
        "image/avif" = "org.nomacs.ImageLounge.desktop";
        "image/heif" = "org.nomacs.ImageLounge.desktop";
        "image/heic" = "org.nomacs.ImageLounge.desktop";
        "image/jxl" = "org.nomacs.ImageLounge.desktop";

        # Vector formats
        "image/svg+xml" = "org.nomacs.ImageLounge.desktop";

        # Icon formats
        "image/vnd.microsoft.icon" = "org.nomacs.ImageLounge.desktop";
        "image/x-icon" = "org.nomacs.ImageLounge.desktop";
        "image/x-ico" = "org.nomacs.ImageLounge.desktop";
        "image/x-icns" = "org.nomacs.ImageLounge.desktop";

        # JPEG variants
        "image/jp2" = "org.nomacs.ImageLounge.desktop";
        "image/jpx" = "org.nomacs.ImageLounge.desktop";
        "image/jpm" = "org.nomacs.ImageLounge.desktop";

        # Portable formats
        "image/x-portable-bitmap" = "org.nomacs.ImageLounge.desktop";
        "image/x-portable-graymap" = "org.nomacs.ImageLounge.desktop";
        "image/x-portable-pixmap" = "org.nomacs.ImageLounge.desktop";
        "image/x-xbitmap" = "org.nomacs.ImageLounge.desktop";
        "image/x-xpixmap" = "org.nomacs.ImageLounge.desktop";

        # Other formats
        "image/x-tga" = "org.nomacs.ImageLounge.desktop";
        "image/x-pcx" = "org.nomacs.ImageLounge.desktop";
        "image/x-sgi" = "org.nomacs.ImageLounge.desktop";
        "image/vnd-ms.dds" = "org.nomacs.ImageLounge.desktop";
        "image/x-exr" = "org.nomacs.ImageLounge.desktop";
        "image/x-xcf" = "org.nomacs.ImageLounge.desktop";

        # Adobe and professional formats
        "image/vnd.adobe.photoshop" = "org.nomacs.ImageLounge.desktop";
        "image/x-psd" = "org.nomacs.ImageLounge.desktop";

        # Krita
        "application/x-krita" = "org.nomacs.ImageLounge.desktop";

        # RAW formats - Canon
        "image/x-canon-cr2" = "org.nomacs.ImageLounge.desktop";
        "image/x-canon-cr3" = "org.nomacs.ImageLounge.desktop";
        "image/x-canon-crw" = "org.nomacs.ImageLounge.desktop";

        # RAW formats - Nikon
        "image/x-nikon-nef" = "org.nomacs.ImageLounge.desktop";
        "image/x-nikon-nrw" = "org.nomacs.ImageLounge.desktop";

        # RAW formats - Sony
        "image/x-sony-arw" = "org.nomacs.ImageLounge.desktop";
        "image/x-sony-sr2" = "org.nomacs.ImageLounge.desktop";
        "image/x-sony-srf" = "org.nomacs.ImageLounge.desktop";

        # RAW formats - Olympus
        "image/x-olympus-orf" = "org.nomacs.ImageLounge.desktop";

        # RAW formats - Pentax
        "image/x-pentax-pef" = "org.nomacs.ImageLounge.desktop";

        # RAW formats - Panasonic
        "image/x-panasonic-raw" = "org.nomacs.ImageLounge.desktop";
        "image/x-panasonic-rw2" = "org.nomacs.ImageLounge.desktop";

        # RAW formats - Fujifilm
        "image/x-fuji-raf" = "org.nomacs.ImageLounge.desktop";

        # RAW formats - Other manufacturers
        "image/x-adobe-dng" = "org.nomacs.ImageLounge.desktop";
        "image/x-minolta-mrw" = "org.nomacs.ImageLounge.desktop";
        "image/x-samsung-srw" = "org.nomacs.ImageLounge.desktop";
        "image/x-sigma-x3f" = "org.nomacs.ImageLounge.desktop";
        "image/x-kodak-dcr" = "org.nomacs.ImageLounge.desktop";
        "image/x-kodak-k25" = "org.nomacs.ImageLounge.desktop";
        "image/x-kodak-kdc" = "org.nomacs.ImageLounge.desktop";
      };
    };
  };
}
