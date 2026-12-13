# den.default applies to ALL hosts, users, and homes — global settings only.
{ den, inputs, ... }:
{
  den.default.darwin =
    { pkgs, ... }:
    {
      system.stateVersion = 6;
      # Newest Nix in nixpkgs; the default (stable) lags behind.
      nix.package = pkgs.nixVersions.latest;
      nix.settings.experimental-features = "nix-command flakes";
      nixpkgs.config.allowUnfree = true;

      nixpkgs.overlays = [
        # Expose llm-agents packages as pkgs.<name> (e.g. pkgs.claude-code).
        (final: prev: inputs.llm-agents.packages.${prev.stdenv.hostPlatform.system})

        # Amp CLI from llm-agents (the desktop app is the Homebrew cask).
        (final: prev: { amp-cli = prev.amp; })

        # Override fish package to disable tests (they fail on darwin)
        (final: prev: {
          fish = prev.fish.overrideAttrs (oldAttrs: {
            doCheck = false;
          });
        })
      ];

      programs.zsh.enable = true;
    };

  den.default.homeManager = {
    home.stateVersion = "25.05";
    home.sessionPath = [
      "$HOME/go/bin"
    ];
    xdg.enable = true;
  };

  den.default.includes = [ den.batteries.hostname ];
}
