{
  config,
  inputs,
  pkgs,
  lib,
  ...
}: let
  inherit (lib.options) mkEnableOption;
  inherit (lib.modules) mkIf;
  cfg = config.rat.sops;
in {
  imports = [
    inputs.sops-nix.nixosModules.sops
  ];

  options.rat.sops = {
    enable = mkEnableOption "SOPS support" // {default = true;};
  };

  config = mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      sops
    ];

    sops = {
      defaultSopsFile = ../../secrets/default.yaml;
      age = {
        # SSH keys cannot serve as post-quantum age identities, so each host has
        # its own, generated on it with `age-keygen -pq`. Activation fails if
        # the file is missing.
        keyFile = "${config.rat.impermanence.persistDir}/var/lib/sops-nix/key.txt";
        sshKeyPaths = [];
      };
      gnupg.sshKeyPaths = [];

      secrets = {
        "users/awilliams/hashedPassword" = {
          neededForUsers = true;
        };
        "users/root/hashedPassword" = {
          neededForUsers = true;
        };
      };
    };
  };
}
