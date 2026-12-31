{
  config,
  pkgs,
  lib,
  ...
}: {
  imports = [
    ./backup-target.nix
    ./disko-config.nix
    ./hardware-configuration.nix
    ./home-assistant.nix
    ./service-user.nix
    ./sillytavern.nix
    ./sr-iov.nix
    ./zfspv-pool.nix
  ];

  boot.kernelPackages = pkgs.linuxPackages;

  # Serial console over the BMC's IPMI Serial-over-LAN. The board's graphical KVM
  # is broken, so SOL is the working remote console. BIOS console redirection
  # already carries the firmware/bootloader; these hand the kernel off to serial
  # too. The BMC bridges SOL to an on-board UART — both are wired up so it works
  # whichever one it is. Baud must match the BMC SOL rate (`ipmitool ... sol
  # info`) and the BIOS redirection setting; 115200 is the AMI default.
  boot.kernelParams = [
    "console=tty0"
    "console=ttyS0,115200n8"
    "console=ttyS1,115200n8"
  ];

  # Login prompt on whichever UART the BMC actually uses for SOL (the kernel
  # console= only auto-spawns a getty on the primary console).
  systemd.services."serial-getty@ttyS0".enable = true;
  systemd.services."serial-getty@ttyS1".enable = true;

  disko.devices.disk.main.device = "/dev/disk/by-id/ata-ADATA_SU800_2L412L2HHEK9";

  networking.hostName = "iserlohn";
  networking.hostId = "8425e349";

  # The SSH port is reachable from the internet and every login uses a key, so
  # do not offer password guessers a PAM prompt.
  services.openssh.settings.KbdInteractiveAuthentication = false;

  rat = {
    # Xeon Gold 6132
    hardware.cpu = {
      cores = 14;
      threads = 28;
    };

    # Quadro P1000
    hardware.gpu = {
      vendor = "nvidia";
      vram = 4;
      # GP107, compute capability 6.1.
      cudaArchitectures = ["61"];
    };

    boot.loader = "lanzaboote";

    hardware.nvidia = {
      enable = true;
      open = false;
      powerManagement.enable = false;
      cuda.enable = true;
      package = "legacy_580";
      # Headless: the card is here to transcode, and nothing renders a console
      # on it. Keeping the driver out of the initrd cuts it from ~203MB to
      # ~120MB, which is what the 1GB ESP has to hold a copy of per generation.
      earlyKms = false;
    };

    impermanence = {
      enable = true;
      zfs.enable = true;
    };

    # CI builds the systems here and queues each result for upload.
    nix-cache.push = {
      enable = true;
      queueGroup = "github-runner";
    };

    security = {
      fail2ban.enable = true;

      sudo.sshAgentAuth.enable = true;

      tpm2 = {
        enable = true;

        systemIdentity = {
          enable = true;
          #pcr15 = "46e1efcabe7f172870f1931d9106f02b37a5eae44f213d4d012d881985ea84c4";
        };
      };
    };

    virtualisation.libvirt.enable = true;

    serviceMonitor.enable = true;
    deployment = {
      enable = true;
      flakeRef = "typedrat/nix-config/0.1";
      operation = "switch";
      webhook.enable = true;
      polling.enable = true;
      rollback.enable = true;
    };

    services = {
      domainName = "thisratis.gay";

      authentik = {
        enable = true;
        ldap.enable = true;
      };

      grafana.enable = true;
      librespeed.enable = true;
      loki.enable = true;
      jellyfin.enable = true;
      mysql.enable = true;

      traefik.enable = true;

      postgres.enable = true;

      prometheus = {
        enable = true;
        exporters.ipmi.enable = true;

        remoteWrite = {
          enable = true;
          allowFrom = config.rat.networking.lanRanges;
        };
      };

      remoteSyslog.receiver = {
        enable = true;
        allowFrom = config.rat.networking.lanRanges;
      };

      netconsole.receiver = {
        enable = true;
        allowFrom = config.rat.networking.lanRanges;
      };

      github-runner = {
        enable = true;

        runners = {
          typedrat-nix-config-iserlohn = {
            url = "https://github.com/typedrat/nix-config";
          };
        };
      };

      # autobrr.enable = true;
      configarr.enable = true;
      spoolman.enable = true;
      jellarr = {
        enable = true;

        libraries = [
          {
            name = "Movies";
            collectionType = "movies";
            paths = ["/mnt/media/movies"];
          }
          {
            name = "TV Shows";
            collectionType = "tvshows";
            paths = ["/mnt/media/tv-shows"];
          }
          {
            name = "TV Slop";
            collectionType = "tvshows";
            paths = ["/mnt/media/tv-slop"];
          }
          {
            name = "Anime";
            collectionType = "tvshows";
            paths = [
              "/mnt/media/anime"
              "/mnt/media/anime-movies"
            ];
            shokofin = true;
          }
          {
            name = "Music";
            collectionType = "music";
            paths = ["/mnt/media/music"];
          }
        ];

        plugins = {
          ldap = {
            enable = true;
            adminFilter = "(memberOf=cn=Discord Sysops,ou=groups,OU=jellyfin,DC=ldap,DC=goauthentik,DC=io)";
          };
          sso = {
            enable = true;
            providers.authentik = {
              oidEndpoint = "https://auth.thisratis.gay/application/o/jellyfin/.well-known/openid-configuration";
              adminRoles = ["Discord Sysops"];
            };
            loginButton = "authentik";
          };
          shokofin = {
            enable = true;
            # Shoko's file events are how new downloads reach the VFS.
            signalR.autoConnectEnabled = true;
          };
        };
      };
      cross-seed.enable = false;
      dispatcharr.enable = false;
      lidarr.enable = true;
      prowlarr.enable = true;
      radarr.enable = true;
      radarr.anime.enable = true;
      chaptarr.enable = true;

      romm = {
        enable = true;
        storageDir = "/mnt/media/games/library";
        resourcesDir = "/mnt/media/games/romm-resources";

        metadataProviders = {
          hasheous.enable = true;
          igdb.enable = true;
          launchbox.enable = true;
          mobygames.enable = true;
          screenscraper.enable = true;
          steamgriddb.enable = true;
          retroachievements.enable = true;

          flashpoint.enable = true;
          hltb.enable = true;
        };
      };

      shoko = {
        enable = true;
        adminUser = "typedrat";
        # Path-based matching guesses wrong often enough that it only runs
        # when asked for, as a suggestion for files AniDB doesn't know.
        releaseProviders."Offline Importer".enable = false;
      };
      sonarr.enable = true;
      #style-search.enable = true;
      sonarr.anime.enable = true;
      zipline.enable = true;
      torrents = {
        enable = true;
        downloadDir = "/mnt/media/torrents";
        categories = {
          lidarr.savePath = "music";
          lidarr-imported.savePath = "music";

          sonarr.savePath = "tv-shows";
          sonarr-imported.savePath = "tv-shows";
          sonarr-anime.savePath = "anime";
          sonarr-anime-imported.savePath = "anime";

          radarr.savePath = "movies";
          radarr-imported.savePath = "movies";
          radarr-anime.savePath = "anime-movies";
          radarr-anime-imported.savePath = "anime-movies";

          chaptarr.savePath = "books";
          chaptarr-imported.savePath = "books";

          cross-seed.savePath = "cross-seed";
          games.savePath = "games";
          software.savePath = "software";
        };
      };
      qui = {
        enable = true;
        instanceName = "Iserlohn";
        instance = {
          hasLocalFilesystemAccess = true;
          useHardlinks = false;
          useReflinks = true;
          hardlinkBaseDir = "/mnt/media/cross-seed";
          hardlinkDirPreset = "by-tracker";
          fallbackToRegularMode = false;
        };

        indexers = {
          AnimeBytes = {};
          BroadcasTheNet = {};
          PassThePopcorn = {};
          Redacted = {};
        };

        crossSeed = {
          indexers = ["AnimeBytes" "BroadcasTheNet" "PassThePopcorn" "Redacted"];
          settings = {
            enabled = true;
            # Out of Sonarr's categories, so it never tries to import them.
            # qui allows only one category mode at a time.
            useCategoryFromIndexer = false;
            useCrossCategoryAffix = false;
            useCustomCategory = true;
            customCategory = "cross-seed";
            # AnimeBytes replaces a finished seasonal's episodes with a batch;
            # this builds the batch from the episodes already here.
            seasonPackAutomationEnabled = true;
            seasonPackCategory = "cross-seed";
          };
        };

        # Dry run: AnimeBytes unregisters a seasonal's episodes as the batch
        # goes up, and deleting them before qui assembles the batch from
        # them would mean downloading it whole.
        automations."Remove unregistered AnimeBytes torrents" = {
          trackerPattern = "tracker.animebytes.tv";
          enabled = true;
          dryRun = true;
          conditions = {
            schemaVersion = "1";
            delete = {
              enabled = true;
              mode = "delete";
              condition = {
                field = "IS_UNREGISTERED";
                operator = "EQUAL";
                value = "true";
              };
            };
          };
        };
      };

      matrix-synapse.enable = true;
      element.enable = true;
      soju.enable = true;
    };

    zfs = {
      enable = true;
      rootPool = "rpool";
      rootDataset = "local/root";
    };

    # User configuration (system-specific overrides)
    users.awilliams = {
      enable = true;
      extraGroups = lib.mkAfter ["libvirtd"];
      gui.enable = false;
      cli.development.python.cad.enable = false;
    };

    users.boldingd = {
      enable = true;
      gui.enable = false;
    };

    users.sioned = {
      enable = true;
      gui.enable = false;
    };
  };

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "26.05";
}
