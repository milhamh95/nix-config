{ inputs, den, self, ... }:
{
  den.aspects.mac-desktop.darwin = { lib, ... }: {
    system.defaults.controlcenter.BatteryShowPercentage = false;
    # Bigger than the shared 1.5 default (system-defaults.nix).
    system.defaults.universalaccess.mouseDriverCursorSize = lib.mkForce 2.0;
    homebrew.casks = [
      "bettermouse"
      "bettertouchtool"
      "betterdisplay"
      "rectangle-pro"
    ];
  };

  den.aspects.mac-desktop.provides.to-users.includes = [
    den.aspects.nix-gc # weekly Nix cleanup, regular Nix only
    den.aspects.work # PLUG: work layer. Delete this line to unplug.
  ];

  # Host-specific dotfiles: home.file at host scope is inert, so this must
  # go through provides.to-users to actually reach the user's HM eval.
  # This whole block is a function so `lib` resolves to home-manager's own
  # lib (with `.hm.dag`), not the outer flake-parts lib.
  den.aspects.mac-desktop.provides.to-users.homeManager =
    { config, lib, ... }:
    {
      home.file = {
        ".config/flashspace/profiles.json" = self.lib.dotfileWritable config "mac-desktop/flashspace/profiles.json";
        ".config/flashspace/settings.json" = self.lib.dotfileWritable config "mac-desktop/flashspace/settings.json";
        ".config/kickapp/config.json" = self.lib.dotfileWritable config "mac-desktop/kickapp/config.json";
        ".config/switor/config.json" = self.lib.dotfileWritable config "mac-desktop/switor/config.json";
      };

      programs.fish.shellAbbrs = {
        nixmd = "sudo darwin-rebuild switch --flake .#mac-desktop";
      };

      home.activation.installSwitor = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        echo "Checking Switor installation..."
        SWITOR_APP="/Applications/Switor.app"
        SOURCE_APP="${inputs.self}/dotfiles/mac-desktop/switor/Switor.app"

        if [ -d "$SWITOR_APP" ]; then
          echo "Switor is already installed ✅"
        else
          echo "Installing Switor to /Applications..."
          $DRY_RUN_CMD cp -R "$SOURCE_APP" /Applications/
          echo "Switor installed successfully ✅"
        fi
      '';
    };
}
