{ den, self, ... }:
{
  den.aspects.mbp.darwin = {
    system.defaults.controlcenter.BatteryShowPercentage = true;
    homebrew.casks = [
      "batfi"
      "dbx"
    ];
  };

  # Weekly Nix cleanup. Regular Nix only.
  den.aspects.mbp.provides.to-users.includes = [ den.aspects.nix-gc ];

  # Host-specific dotfiles: home.file at host scope is inert, so this must
  # go through provides.to-users to actually reach the user's HM eval.
  den.aspects.mbp.provides.to-users.homeManager =
    { config, ... }:
    {
      home.file = {
        ".config/flashspace/profiles.json" = self.lib.dotfileWritable config "mbp/flashspace/profiles.json";
        ".config/flashspace/settings.json" = self.lib.dotfileWritable config "mbp/flashspace/settings.json";
        ".config/kickapp/config.json" = self.lib.dotfileWritable config "mbp/kickapp/config.json";
      };

      programs.fish.shellAbbrs = {
        nixmbp = "sudo darwin-rebuild switch --flake .#mbp";
      };
    };
}
