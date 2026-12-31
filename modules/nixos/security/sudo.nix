{
  config,
  lib,
  ...
}: let
  inherit (lib.modules) mkIf mkMerge;
  inherit (lib.options) mkEnableOption;
  cfg = config.rat.security.sudo;
in {
  options.rat.security.sudo = {
    extendedTimeout.enable = mkEnableOption "extended sudo credential timeout";
    sshAgentAuth.enable = mkEnableOption "SSH agent authentication for sudo";
  };

  config = mkMerge [
    (mkIf cfg.extendedTimeout.enable {
      security.sudo.extraConfig = ''
        Defaults        timestamp_timeout=30
      '';
    })
    (mkIf cfg.sshAgentAuth.enable {
      # Releases before 1.2.4 cannot verify ssh-mldsa44-ed25519 signatures.
      # TODO: remove once nixpkgs has pam_rssh 1.2.4 or newer.
      nixpkgs.overlays = [
        (final: prev: {
          pam_rssh = prev.pam_rssh.overrideAttrs (finalAttrs: old: {
            version = "1.2.4-rc1";
            src = final.fetchFromGitHub {
              owner = "z4yx";
              repo = "pam_rssh";
              tag = "v${finalAttrs.version}";
              hash = "sha256-+RIAryn073zG8fCZvBH96Lk5JqnPkIPpuu+J48bF7/k=";
              fetchSubmodules = true;
            };
            cargoHash = "sha256-5oIokagRUQaiXZ/EBVyiw1Dpb8EEf9nanKJWNoI2iS0=";
            # libsyslog-sys generates its bindings with bindgen.
            nativeBuildInputs = old.nativeBuildInputs ++ [final.rustPlatform.bindgenHook];
          });
        })
      ];

      security.pam = {
        rssh.enable = true;
        services.sudo.rssh = true;
      };
    })
  ];
}
