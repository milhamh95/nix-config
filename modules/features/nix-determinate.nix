# For laptops with Determinate Nix: its own daemon manages Nix, so nix-darwin
# must not. Not in any layer by default. Plug in per host.
{
  den.aspects.nix-determinate.darwin.nix.enable = false;
}
