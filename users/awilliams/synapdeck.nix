{
  config,
  lib,
  self,
  ...
}: let
  sopsFile = builtins.readFile (config.rat.userSecretsDir + "/synapdeck.yaml");

  # SOPS leaves keys in plain text. Its own metadata comes last, and is nested,
  # which fromYAML can't parse.
  secrets = self.lib.fromYAML (builtins.head (lib.splitString "\nsops:\n" sopsFile));
in {
  # Every key in synapdeck.yaml becomes a file in ~/.config/synapdeck.
  rat.userSecrets.synapdeck =
    lib.mapAttrs (name: _: {
      path = "${config.xdg.configHome}/synapdeck/${name}";
      mode = "0600";
    })
    secrets;
}
