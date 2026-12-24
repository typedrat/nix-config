# This function is adapted from:
# https://github.com/arcnmx/nixexprs/blob/b25eb62c9e15ff2578658555cae20376ab10c694/lib/from-yaml.nix
#
# It parses flat `key: value` mappings only. Nested mappings, lists and block
# scalars throw.
{lib, ...}: let
  fromYAML = yaml:
    with lib;
    let
      stripLine = line: elemAt (builtins.match "([^#]*)(#.*|)" line) 0;
      usefulLine = line: builtins.match "[ \\t]*" line == null;
      parseString = token: let
        match = builtins.match ''([^"]+|"([^"]*)" *)'' token;
      in
        if match == null
        then throw ''YAML string parse failed: "${token}"''
        else if elemAt match 1 != null
        then elemAt match 1
        else elemAt match 0;
      attrLine = line: let
        match = builtins.match "([^ :]+): *(.*?) *" line;
      in
        if match == null
        then throw ''YAML parse failed: "${line}"''
        else nameValuePair (elemAt match 0) (parseString (elemAt match 1));
      lines = splitString "\n" yaml;
      lines' = map stripLine lines;
      lines'' = filter usefulLine lines';
    in
      listToAttrs (map attrLine lines'');
in {
  inherit fromYAML;
}
