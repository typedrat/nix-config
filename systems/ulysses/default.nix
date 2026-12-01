{
  lib,
  config,
  pkgs,
  ...
}: let
  zfsModule = config.rat.zfs.package.kernelModuleAttribute;

  # The MT7927 needs 7.2 or newer, which rules out xanmod's LTS line, and no
  # ZFS release supports 7.3 yet. These are Ubuntu's backports of the 7.3
  # compat commits on OpenZFS master to 2.4.4 (openzfs/zfs#19032), taken from
  # zfs-linux 2.4.4-1ubuntu4. META's Linux-Maximum is left alone because the
  # nixpkgs build asserts it; --enable-linux-experimental lifts the cap instead.
  # The guard drops the override once nixpkgs moves past 2.4.4.
  zfsLinux73Compat = _: prev: {
    ${zfsModule} =
      if prev.${zfsModule}.version == "2.4.4" && lib.versions.majorMinor prev.kernel.version == "7.3"
      then
        prev.${zfsModule}.overrideAttrs (old: {
          patches =
            old.patches
            ++ [
              ./zfs-linux-7.3/linux-7.3-iops-create-no-flag.patch
              ./zfs-linux-7.3/linux-7.3-bvec-iter-bi-offset.patch
              ./zfs-linux-7.3/linux-cpu-feature-enabled.patch
              ./zfs-linux-7.3/linux-7.3-kthread-init-fs.patch
            ];
          configureFlags = old.configureFlags ++ ["--enable-linux-experimental"];
          meta = old.meta // {broken = false;};
        })
      else prev.${zfsModule};
  };
in {
  imports = [
    ./dell-no-audio
    ./disko-config.nix
    ./superio.nix
    ./synapdeck.nix
    ./tank.nix
  ];

  # --- Networking ---

  networking.hostName = "ulysses";
  networking.hostId = "7e104ef9";

  # --- Boot ---

  boot.kernelPackages = let
    # 7.3 already carries the 128-bit integer types patch, so applying it
    # again fails, but nixpkgs still lists it for xanmod's main line.
    alreadyApplied = p:
      p.name
      == "tools-add-128-bit-integer-types-for-aarch64"
      && lib.versionAtLeast pkgs.linux_xanmod_latest.version "7.3";
    kernel = pkgs.linux_xanmod_latest.override {
      kernelPatches = lib.filter (p: !alreadyApplied p) pkgs.linux_xanmod_latest.kernelPatches;
    };
  in
    (pkgs.linuxPackagesFor kernel).extend zfsLinux73Compat;
  # The VMM7100 in the USB-C to HDMI adapter feeding the AVR reports CEC
  # events without ever setting DP_CEC_IRQ, so without this every CEC
  # transmit times out and no logical address is ever claimed.
  boot.kernelPatches = [
    {
      name = "dp-cec-irq-without-esi1";
      patch = ./kernel/dp-cec-irq-without-esi1.patch;
    }
  ];
  boot.binfmt.emulatedSystems = ["aarch64-linux"];
  boot.supportedFilesystems = ["ntfs"];
  # Prevent hwinfo/nixos-facter from misdetecting as laptop (battery module loaded = laptop heuristic)
  boot.blacklistedKernelModules = ["battery"];

  # Stop the NVMe layer parking drives in deep autonomous power states.
  #
  # The Corsair MP700 PRO XT holding zpool stopped answering while cool (32C)
  # and near idle, failed its controller reset with CSTS=0x1, and came back
  # perfectly on a power cycle with SMART reporting zero media errors and zero
  # error-log entries. That is a controller that went to sleep and did not wake,
  # not a disk that is wearing out. Since swap and the root pool both live on
  # that device, one dropout suspends the pool and every task touching swap
  # blocks forever, which is what the lock-ups actually were.
  #
  # The cost is idle power. Revisit if Corsair ships firmware past ESFM10.1.
  boot.kernelParams = ["nvme_core.default_ps_max_latency_us=0"];

  # Cap the ARC. Left unset, OpenZFS on Linux sizes arc_c_max at RAM minus 1GiB,
  # so on this box the cache is free to reach ~122GiB and in practice peaked at
  # 85GiB, squeezing MemAvailable to a 15GiB floor.
  #
  # That squeeze does not show up as cache pressure. ARC lives in SPL slab and
  # is accounted unreclaimable, so `free` files it under used with no
  # attribution, and the kernel will not count it as reclaimable when deciding
  # what to evict. Under a burst allocation ARC cannot shrink synchronously —
  # dnode and dbuf eviction is asynchronous and rate-limited — so the only fast
  # lever left is paging anon out, which fills the 8G swap and then leaves an
  # ordinary order-0 fault nowhere to go. The kills that follow are global OOM
  # (constraint=CONSTRAINT_NONE), not a cgroup limit, and the victims are
  # whichever process happened to fault, not whatever grew.
  #
  # Swappiness is not the lever it looks like. xanmod already patches the
  # in-tree default down to 10, and swap still filled, because swappiness only
  # biases the anon-vs-file reclaim ratio — it cannot stop anon reclaim when
  # slab is what is holding the memory and will not give it back in time.
  #
  # 32GiB holds nearly all of the MFU working set, and misses land on NVMe.
  # sys_free is the headroom ARC leaves before it stops growing; the default is
  # 1/64 of RAM, which is far too thin to absorb a burst at this scale.
  boot.extraModprobeConfig = let
    gib = n: n * 1024 * 1024 * 1024;
  in ''
    options zfs zfs_arc_max=${toString (gib 32)} zfs_arc_sys_free=${toString (gib 8)}
  '';

  # --- Hardware ---

  # Don't pin __EGL_VENDOR_LIBRARY_FILENAMES to NVIDIA's vendor library: the
  # monitors on the iGPU's outputs need Hyprland to blit across GPUs, and that
  # renderer is found through Mesa's EGL. Without it every frame retries and
  # fails, dragging the whole session down to a few FPS. GLVND's default order
  # still puts NVIDIA's vendor first.

  hardware.facter.reportPath = ./facter.json;
  # Don't load amdgpu in initrd - it changes monitor enumeration order
  hardware.facter.detected.boot.graphics.kernelModules = lib.mkForce ["nvidia"];

  # --- Extra filesystems ---

  # Hyperion home backup (ZFS dataset received from old system)
  fileSystems."/mnt/hyperion-home" = {
    device = "zpool/safe/hyperion-home";
    fsType = "zfs";
    options = ["nofail"];
  };

  fileSystems."/home/awilliams/mnt/hyperion-home" = {
    device = "/mnt/hyperion-home/awilliams";
    fsType = "none";
    options = [
      "bind"
      "nofail"
    ];
  };

  # Windows drive
  fileSystems."/mnt/windows" = {
    device = "/dev/disk/by-id/nvme-Samsung_SSD_990_EVO_Plus_4TB_S7U8NU0YA00669D-part3";
    fsType = "ntfs-3g";
    options = [
      "rw"
      "uid=${toString config.users.users.awilliams.uid}"
      "nofail"
      "x-gvfs-show"
      "x-gvfs-name=Windows"
      "x-gvfs-icon=drive-harddisk"
    ];
  };

  # --- TLS certificates ---

  # Vast.ai Jupyter CA — signs the per-instance TLS certs used to reach a
  # rented instance's Jupyter/console over HTTPS. Trusting the root lets
  # browsers and curl validate those connections.
  security.pki.certificateFiles = [
    (pkgs.fetchurl {
      url = "https://console.vast.ai/static/jvastai_root.cer";
      hash = "sha256-QGjq6SSC8EWhFZtStgQULMLH5Cena/jPIHDneZeOlQc=";
    })
  ];

  # --- udev rules ---

  # Mionix Naos PRO - grant user access to hidraw devices
  services.udev.extraRules = ''
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="22d4", ATTRS{idProduct}=="132b", MODE="0666"
  '';

  # --- rat.* configuration ---

  # --- Telemetry ---

  # Extra node_exporter collectors aimed at the lock-ups this machine has been
  # having. `processes` surfaces tasks piling up in uninterruptible sleep,
  # `interrupts` catches an IRQ storm, and `buddyinfo`/`zoneinfo` show memory
  # fragmenting to the point where allocations start stalling. hwmon and edac
  # are on by default and cover thermals and ECC.
  services.prometheus.exporters.node.enabledCollectors = [
    "pressure"
    "processes"
    "interrupts"
    "buddyinfo"
    "zoneinfo"
  ];

  # Turn a lock-up into a panic. A wedged machine is already unrecoverable, so
  # there is nothing left to protect by staying up, and a panic buys a stack
  # trace: netpoll runs in polling mode and keeps working in panic context, so
  # the trace goes out over netconsole, and the EFI pstore backend keeps a copy
  # that systemd-pstore archives on the way back up.
  #
  # hung_task_panic and panic_on_rcu_stall stay off. Both fire on conditions
  # this machine can plausibly survive under heavy IO, and a false panic costs
  # more than the trace is worth.
  boot.kernel.sysctl = {
    "kernel.panic_on_oops" = 1;
    "kernel.hardlockup_panic" = 1;
    # The one to back out first if this machine starts panicking under load
    # rather than at the moment it would have hung.
    "kernel.softlockup_panic" = 1;

    # Dump every CPU, not just the stuck one: a lock-up is usually about what
    # some *other* core is holding.
    "kernel.hardlockup_all_cpu_backtrace" = 1;
    "kernel.softlockup_all_cpu_backtrace" = 1;

    # Task states and memory info alongside the trace, which is the difference
    # between knowing a task blocked and knowing what it blocked on.
    "kernel.panic_print" = 3;

    "kernel.panic" = 30;

    # Plymouth drops console_loglevel to 0 for a clean splash, which silences
    # every console — netconsole included. panic() calls console_verbose() and
    # so gets through regardless, but the warnings leading up to a hang would
    # not, and those are the ones worth reading. Overriding only the sysctl
    # leaves the boot-time `loglevel=` parameter alone, so the splash stays
    # clean and the console only turns verbose once userspace is up.
    "kernel.printk" = 7;

    # SheepShaver maps the emulated Mac's low-memory globals at address 0, so it
    # refuses to start unless the kernel allows mapping the NULL page. The cost
    # is that a kernel NULL-pointer dereference becomes exploitable instead of
    # just an oops.
    "vm.mmap_min_addr" = 0;
  };

  # Recovery only, not diagnosis: the SP5100 TCO timer exposes no pretimeout
  # governor, so it resets without a chance to panic first. It earns its place
  # for the hangs that trip none of the detectors above.
  systemd.settings.Manager.RuntimeWatchdogSec = "60s";

  # The onboard RTL8126 sits behind the chipset switch, so its PCI bus number,
  # and with it the predictable enpXs0 name, shifts whenever an NVMe drive is
  # added to or removed from a chipset-attached M.2 slot. The bridge port
  # profile matches by name, so the name is pinned to the MAC instead.
  systemd.network.links."10-lan0" = {
    matchConfig.PermanentMACAddress = "fc:9d:05:24:df:fd";
    linkConfig.Name = "lan0";
  };

  rat = {
    # Networking
    networking = {
      networkManager.enable = true;
      # For 86Box's TAP networking. The MAC is the wired port's own, so the
      # router keeps handing out the same addresses.
      bridge = {
        enable = true;
        interface = "lan0";
        macAddress = "fc:9d:05:24:df:fd";
      };
      tailscale = {
        enable = true;
        operator = "awilliams";
      };
    };
    # Boot
    boot = {
      loader = "limine";
      limine.secureBoot = {
        enable = true;
        validateChecksums = true;
        enrollConfig = true;
      };
      windows = {
        enable = true;
        title = "Windows 11";
      };
    };

    # Hardware
    hardware = {
      # Ryzen 9 9950X3D
      cpu = {
        cores = 16;
        threads = 32;
      };

      # NVIDIA RTX 5090
      gpu = {
        vendor = "nvidia";
        vram = 32;
        # GB202, compute capability 12.0.
        cudaArchitectures = ["120"];
      };

      # MediaTek MT7927 / MT6639 (Filogic 380) WiFi 7 + Bluetooth combo card.
      # Both drivers are in-tree; this only supplies the BT firmware that
      # linux-firmware lacks. disableAspm fixes a PCIe ASPM "stuck upload" issue.
      mt7927 = {
        enable = true;
        disableAspm = true;
      };

      nvidia = {
        enable = true;
        package = "latest";
        cuda.enable = true;
        profiling.enable = true;
      };

      openrgb.enable = true;
      topping-e2x2.enable = true;
      denon-avr = {
        enable = true;
        alsaDevice = "alsa_card.pci-0000_01_00.1";
        pcInput = "BD";
      };
      cec.enable = true;
      securityKey.enable = true;
      usbmuxd.enable = true;
      omnircm.enable = true;
      esp32Dev.enable = true;
      sigrok.enable = true;
    };

    # Audio
    audio.midi.enable = true;

    # Storage
    zfs = {
      enable = true;
      rootPool = "zpool";
      rootDataset = "local/root";
    };
    impermanence = {
      enable = true;
      home.enable = true;
      cache.enable = true;
      zfs.enable = true;
      zfs.homeDataset = "local/home";
    };
    backup = {
      enable = true;
      datasets = [
        "zpool/safe/persist"
        "zpool/safe/hyperion-home"
      ];
    };

    # Deployment
    deployment = {
      enable = true;
      flakeRef = "typedrat/nix-config/0.1";
      operation = "boot"; # Safer for workstation - applies on next reboot
      webhook.enable = true;
      polling.enable = true;
      rollback.enable = true;
      tunnel.enable = true;
    };

    # GUI
    gui = {
      enable = true;
      browsers.chromium.enable = true;
      kde.enable = true;
      hyprland = {
        primaryMonitor = "DP-1";
        tvMonitor = "DP-4";
        monitors = [
          # vrr=2: VRR only for fullscreen windows. The S2725QS (48-120Hz
          # VRR range) flickers and shows black frames under always-on VRR
          # whenever a windowed XWayland Vulkan client drives the refresh
          # rate. Games wanting VRR in a window should run under gamescope
          # with --adaptive-sync instead.
          "DP-1,3840x2160@120.0,0x1080,1.0,vrr,2"
          "DP-4,1920x1080@60.0,960x0,1.0"
        ];
        workspaces = [
          "1, monitor:DP-1, persistent=true"
          "2, monitor:DP-1, persistent=true"
          "3, monitor:DP-1, persistent=true"
          "4, monitor:DP-1, persistent=true"
          "5, monitor:DP-1, persistent=true"
          "6, monitor:DP-1, persistent=true"
          "name:tv, monitor:DP-4, persistent=true"
        ];
      };
    };
    theming.fonts.enableGoogleFonts = false;

    # Gaming
    gaming = {
      enable = true;
      animeGameLaunchers.enable = true;
      steam.enable = true;
      sunshine = {
        enable = true;
        users = ["awilliams"];
        encoder = "nvenc"; # RTX 5090
        # Streams a dedicated headless display (default name "sunshine") so the
        # physical monitors stay on your work while you game remotely.
      };
    };

    # Telemetry, collected by iserlohn
    services = {
      prometheus.push.target = "iserlohn.lan";
      remoteSyslog.forwardTo = "iserlohn.lan";
      netconsole.forwardTo = "iserlohn.lan";
    };

    # While gaming, games get the V-Cache CCD and agents get the other one.
    agentSlice = {
      enable = true;
      pinnedCpus = "8-15,24-31";
      gameCpus = "0-7,16-23";
    };

    # Software
    flatpak.enable = true;
    java.enable = true;
    nix-ld.enable = true;
    virtualisation.docker = {
      enable = true;
      nvidia.enable = true; # RTX 5090 GPU access in containers (CDI)
    };

    # Security
    polkit.unprivilegedPowerManagement = true;
    security.sudo.extendedTimeout.enable = true;
    security.perf.enable = true;

    # User configuration
    users.awilliams = {
      enable = true;
      extraGroups = ["ydotool"];
      cli = {
        enable = true;
        ai.peon-ping.enable = true;
        # volnutt is shared in from a friend's tailnet for League Pass.
        networking.tailsocks.nba = {
          exitNode = "100.105.121.67";
          socksPort = 5040;
          browser.enable = true;
        };
      };
      gui = {
        enable = true;
        gaming.eden.enable = true;
        gaming.lichii.enable = true;
        gaming.longshot.enable = true;
        gaming.bloodborne.enable = true;
        gaming.classicMac.enable = true;
        gaming.classicPC.enable = true;
        development.wireshark.enable = true;
        gaming.dosboxX.enable = true;
        hyprland = {
          launcher.variant = "vicinae";
          idle.mediaInhibit = true;
          wallpaper.enable = true;
          logout.enable = true;
          blur.enable = true;
          hyprbars.enable = false;
          kde.enable = true;
          pyprland.enable = true;
          smartGaps.enable = true;
        };
        media.doubletake.enable = true;
        productivity.handy.enable = true;
        productivity.krita = {
          enable = true;
          aiDiffusion.enable = true;
        };
        terminals.ghostty.enable = true;
        easyeffects.enable = true;
      };
    };
  };

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "26.05";
}
