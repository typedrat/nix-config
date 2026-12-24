{lib, ...}: let
  inherit (import ./umport.nix {inherit lib;}) umport;
  inherit (import ./from-yaml.nix {inherit lib;}) fromYAML;
in {
  imports = umport {
    path = ./.;
    exclude = [
      ./default.nix
      ./from-yaml.nix
      ./umport.nix
    ];
  };

  inherit fromYAML umport;
}
