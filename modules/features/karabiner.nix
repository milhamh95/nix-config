_:
{
  den.aspects.karabiner.darwin.homebrew.casks = [ "karabiner-elements" ];

  den.aspects.karabiner.homeManager =
    { config, lib, ... }:
    {
      # Karabiner rewrites karabiner.json itself, so it can't be a read-only
      # /nix/store symlink. Link to the repo file instead (writable, and GUI
      # edits land in git).
      home.file.".config/karabiner/karabiner.json".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nix/nix-config/dotfiles/karabiner/karabiner.json";

      home.activation.configureKarabiner = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
        if [ -f "$HOME/.config/karabiner/karabiner.json.backup" ]; then
          echo "Removing existing Karabiner backup file..."
          $DRY_RUN_CMD rm -f "$HOME/.config/karabiner/karabiner.json.backup"
          echo "Karabiner backup file removed ✅"
        fi
      '';
    };
}
