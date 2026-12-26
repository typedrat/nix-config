{
  config,
  inputs,
  pkgs,
  ...
}: let
  # The flake's own `packages` output does not evaluate against current nixpkgs:
  # its ffmpeg-audio passes `withGnutls`, an argument that ffmpeg no longer has.
  synapdeckModules = "${inputs.synapdeck}/nix/modules";
in {
  imports = [
    inputs.synapdeck.nixosModules.authentik-agent
    inputs.synapdeck.nixosModules.npm-cache
  ];

  sops.secrets."authentik-agent/enrollment-token" = {
    sopsFile = ../../secrets/authentik-agent.yaml;
    key = "enrollment_token";
    restartUnits = ["ak-sysd.service"];
  };

  services.authentik-agent = {
    enable = true;
    package = pkgs.callPackage "${synapdeckModules}/authentik-agent/package.nix" {
      osquery = pkgs.callPackage "${synapdeckModules}/authentik-agent/osquery.nix" {};
    };
    authentikUrl = "https://auth.synapdeck.com";
    enrollment = {
      enable = true;
      tokenFile = config.sops.secrets."authentik-agent/enrollment-token".path;
    };
  };

  services.npm-cache = {
    enable = true;
    package = pkgs.callPackage "${synapdeckModules}/npm-cache/server.nix" {};
  };
}
