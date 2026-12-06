# `nix run .#write-diagrams` → docs/diagrams/den/scope-topology.md.
{
  den,
  lib,
  inputs,
  ...
}:
let
  diagram = inputs.den-diagram.lib;
in
{
  perSystem =
    { pkgs, ... }:
    let
      rc = diagram.renderContext { inherit pkgs; };
      cap = den.lib.capture.captureFleet { };
      entry = view: ext: drv: {
        name = "den";
        inherit view ext drv;
        dir = "den";
        tool = null;
      };
      # Drop %%{init}%% theme line so GitHub applies its own light/dark mermaid theme.
      stripInit =
        src: lib.concatStringsSep "\n" (lib.filter (l: !lib.hasPrefix "%%{init:" l) (lib.splitString "\n" src));
      fence = src: "```mermaid\n${stripInit src}\n```\n";
      scopeTopology = fence (rc.render.toScopeTopologyMermaid cap);
      writeFiles = diagram.export.mkWriteScript pkgs {
        entries = [
          (entry "scope-topology" "md" (pkgs.writeText "scope-topology.md" scopeTopology))
        ];
        destExpr = ''"$(${pkgs.git}/bin/git rev-parse --show-toplevel)/docs"'';
        scriptName = "write-diagram-files";
      };
    in
    {
      packages.write-diagrams = pkgs.writeShellScriptBin "write-diagrams" ''
        set -euo pipefail
        ${writeFiles}/bin/write-diagram-files
        echo "Updated docs/diagrams/den"
      '';
    };
}
