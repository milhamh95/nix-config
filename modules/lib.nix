# Small helper to cut the repeated `source + onChange echo (+ optional
# force)` boilerplate on home.file entries that track one dotfile.
{ self, ... }:
{
  flake.lib.dotfile =
    {
      path,
      label,
      force ? false,
    }:
    {
      source = self + "/dotfiles/${path}";
      onChange = ''
        echo "${label} changed"
      '';
    }
    // (if force then { force = true; } else { });

  # For files an app rewrites itself (Karabiner, FlashSpace, ...). Links
  # straight to the repo checkout instead of the read-only /nix/store, so GUI
  # edits land in git. `config` is the home-manager config. Requires the repo
  # at ~/nix/nix-config.
  flake.lib.dotfileWritable =
    config: path:
    {
      source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nix/nix-config/dotfiles/${path}";
      force = true;
    };
}
