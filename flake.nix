{
  description = "@typedrat's NixOS configuration.";

  inputs = {
    #region Core
    nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1";

    nix.follows = "determinate/nix";
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/*";

    disko = {
      url = "https://flakehub.com/f/nix-community/disko/*";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-std.url = "github:chessai/nix-std";

    # qBittorrent comes from here, not from nixpkgs, because private trackers
    # only accept client versions they have approved; AnimeBytes rejected
    # 5.3.0 on release. Move the revision forward by hand once they approve
    # a newer one.
    nixpkgs-qbittorrent.url = "github:NixOS/nixpkgs/02c087f3fe673c9e317f206a627cb6b910336dbe";

    #endregion

    #region nixpkgs patches
    # Add patches by creating inputs prefixed with "nixpkgs-patch-"

    # claude-code: 2.1.347 -> 2.1.351 (NixOS/nixpkgs#603529)
    nixpkgs-patch-603529 = {
      url = "https://github.com/NixOS/nixpkgs/pull/603529.diff?full_index=1";
      flake = false;
    };

    # claude-code: 2.1.351 -> 2.1.352 (NixOS/nixpkgs#604080)
    nixpkgs-patch-604080 = {
      url = "https://github.com/NixOS/nixpkgs/pull/604080.diff?full_index=1";
      flake = false;
    };

    # claude-code: 2.1.352 -> 2.1.353 (NixOS/nixpkgs#605051)
    nixpkgs-patch-605051 = {
      url = "https://github.com/NixOS/nixpkgs/pull/605051.diff?full_index=1";
      flake = false;
    };

    # claude-code: 2.1.353 -> 2.1.354 (NixOS/nixpkgs#605669)
    nixpkgs-patch-605669 = {
      url = "https://github.com/NixOS/nixpkgs/pull/605669.diff?full_index=1";
      flake = false;
    };

    # claude-code: 2.1.354 -> 2.1.355 (NixOS/nixpkgs#605939)
    nixpkgs-patch-605939 = {
      url = "https://github.com/NixOS/nixpkgs/pull/605939.diff?full_index=1";
      flake = false;
    };

    #endregion

    #region home-manager patches
    # Add patches by creating inputs prefixed with "home-manager-patch-"

    #endregion

    #region `flake-parts`
    flake-compat.url = "https://flakehub.com/f/edolstra/flake-compat/*";

    flake-parts.url = "https://flakehub.com/f/hercules-ci/flake-parts/*";

    flake-root.url = "https://flakehub.com/f/srid/flake-root/*";

    files.url = "github:mightyiam/files/3039848";

    github-actions-nix.url = "https://flakehub.com/f/synapdeck/github-actions-nix/*";

    terranix.url = "github:terranix/terranix";

    treefmt-nix = {
      url = "https://flakehub.com/f/numtide/treefmt-nix/*";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #endregion

    #region NixOS Extensions
    lanzaboote = {
      url = "https://flakehub.com/f/nix-community/lanzaboote/*";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote-rust-overlay = {
      url = "https://flakehub.com/f/oxalica/rust-overlay/*";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence.url = "https://flakehub.com/f/nix-community/impermanence/*";

    flakehub-deploy = {
      url = "https://flakehub.com/f/typedrat/flakehub-deploy/*";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    microvm = {
      url = "github:astro/microvm.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl.url = "github:nix-community/NixOS-WSL/main";

    nixvirt = {
      url = "https://flakehub.com/f/AshleyYakeley/NixVirt/*";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixcord = {
      url = "github:FlameFlag/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #endregion

    #region Theming
    apple-fonts = {
      url = "github:Lyndeno/apple-fonts.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    bentu404-cursors = {
      url = "github:typedrat/bentu404-cursors";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    catppuccin = {
      url = "github:catppuccin/nix";
    };

    catppuccin-element = {
      url = "github:catppuccin/element";
      flake = false;
    };

    catppuccin-imhex = {
      url = "github:catppuccin/imhex";
      flake = false;
    };

    catppuccin-process-compose = {
      url = "github:catppuccin/process-compose";
      flake = false;
    };

    catppuccin-shoko-webui = {
      url = "github:typedrat/catppuccin-shoko-webui";
      flake = false;
    };

    catppuccin-tauon-music-box = {
      url = "github:typedrat/catppuccin-tauon-music-box";
      flake = false;
    };

    catppuccin-zen = {
      url = "github:catppuccin/zen-browser";
      flake = false;
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    typedrat-fonts = {
      url = "https://flakehub.com/f/typedrat/nix-fonts/*";
    };
    #endregion

    #region Hyprland
    hyprland.url = "github:hyprwm/Hyprland";

    # hyprlock dlopens the system's PAM modules, so it must link the same glibc
    # they were built against or every auth attempt fails.
    hyprlock = {
      url = "github:hyprwm/hyprlock";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins";
      inputs.hyprland.follows = "hyprland";
    };

    pyprland = {
      url = "github:hyprland-community/pyprland";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    wayland-pipewire-idle-inhibit = {
      url = "github:rafaelrc7/wayland-pipewire-idle-inhibit";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #endregion

    #region Software Outside of Nixpkgs
    anime-game-launcher = {
      url = "github:ezKEa/aagl-gtk-on-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.rust-overlay.follows = "lanzaboote-rust-overlay";
    };

    denon-pipewire-audio-control = {
      url = "github:typedrat/denon-pipewire-audio-control";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-parts.follows = "flake-parts";
        treefmt-nix.follows = "treefmt-nix";
      };
    };

    claude-desktop-debian = {
      url = "github:aaddrick/claude-desktop-debian";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    # OpenAI Codex/ChatGPT desktop app for Linux. nixpkgs is intentionally left
    # un-followed: overriding it would change the derivation's store paths and
    # miss the codex-desktop-linux.cachix.org binary cache (see cachix/).
    codex-desktop-linux.url = "github:ilysenko/codex-desktop-linux";

    # Coding agent harnesses other than Claude Code, which stays on the local
    # tweakcc-patched build. nixpkgs is left un-followed so packages come from
    # cache.numtide.com (see cachix/) instead of building against ours.
    llm-agents.url = "github:numtide/llm-agents.nix";

    authentik-nix = {
      url = "github:nix-community/authentik-nix";
    };

    # Linux-only system set for bun2nix (below). nixpkgs 26.11 dropped
    # x86_64-darwin, and bun2nix defaults its flake-parts `systems` to
    # nix-systems/default (all four platforms). flake-parts' `flake.formatter`
    # eagerly instantiates every system's treefmt, so merely reading bun2nix's
    # `self'` drags in an x86_64-darwin nixpkgs and aborts. Constrain it to
    # Linux, which is all we build.
    systems-linux.url = "github:nix-systems/default-linux";

    fenix = {
      url = "https://flakehub.com/f/nix-community/fenix/*";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Handy: free, offline, extensible speech-to-text
    handy = {
      url = "github:cjpais/Handy";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.bun2nix.inputs.systems.follows = "systems-linux";
    };

    hunk = {
      url = "github:modem-dev/hunk";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.bun2nix.inputs.systems.follows = "systems-linux";
    };

    jellarr = {
      url = "github:typedrat/jellarr";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Konnect: AI-assisted PCB design for KiCAD over MCP
    konnect = {
      url = "github:mixelpixx/Konnect";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mediatek-mt7927-dkms = {
      url = "github:jetm/mediatek-mt7927-dkms";
      flake = false;
    };

    mlnx-ofed-nixos = {
      url = "github:codgician/mlnx-ofed-nixos";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # No `nixpkgs.follows`: this pins its own nixpkgs so that the prebuilt
    # output already published to FlakeHub keeps matching what we consume,
    # instead of drifting (and forcing a local rebuild) every time our own
    # nixpkgs input moves.
    orca-slicer-nanashi = {
      url = "https://flakehub.com/f/typedrat/orca-slicer-nanashi-nix/*";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    send-to-qui = {
      url = "github:typedrat/send-to-qui-firefox";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    peon-ping = {
      url = "github:PeonPing/peon-ping";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    style-search = {
      url = "github:typedrat/style-search";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.bun2nix.inputs.systems.follows = "systems-linux";
    };

    synapdeck = {
      url = "https://flakehub.com/f/synapdeck/synapdeck/*";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.determinate.follows = "determinate";
    };

    # Home Manager module, editor support and project builder for Blood; the
    # compiler itself is packages/blood-lang.
    # TODO(grisetio/blood-nix#10): return to grisetio/blood-nix once its Zed
    # support is merged.
    blood-nix = {
      url = "github:typedrat/blood-nix?ref=typedrat/zed-editor-support";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Personal wallpaper collection (private repo). Consumed as raw files so the
    # images live in the store rather than being copied into ~/Pictures by hand.
    wallpapers = {
      url = "github:typedrat/wallpapers";
      flake = false;
    };

    # Exa's Claude Code plugin (web search/fetch MCP plus skills); the repo
    # root is the plugin.
    exa-mcp-server = {
      url = "github:exa-labs/exa-mcp-server";
      flake = false;
    };

    # Chrome's modern-web-guidance agent skills; its skills/ directory is
    # handed to OpenCode as a skill source.
    modern-web-guidance = {
      url = "github:GoogleChrome/modern-web-guidance";
      flake = false;
    };
    #endregion

    #region Extension Repositories
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    #endregion
  };

  outputs = {flake-parts, ...} @ inputs:
    flake-parts.lib.mkFlake {inherit inputs;} {
      imports = [./flake];

      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
    };
}
