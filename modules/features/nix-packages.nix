{ ... }:
{
  den.aspects.nix-packages.darwin =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        # From llm-agents.nix (via the overlay in defaults.nix)
        pkgs.amp-cli
        pkgs.claude-code
        pkgs.herdr
        pkgs.pi

        # From nixpkgs
        pkgs.age
        pkgs.coreutils
        pkgs.curl
        pkgs.fastfetch
        pkgs.fd
        pkgs.fishPlugins.tide
        pkgs.fishPlugins.sponge
        pkgs.fishPlugins.z
        pkgs.fishPlugins.done
        pkgs.fishPlugins.forgit
        pkgs.fishPlugins.colored-man-pages
        pkgs.fzf
        pkgs.lazygit
        pkgs.lite
        pkgs.lsd
        pkgs.openssl
        pkgs.px0
        pkgs.sops
        pkgs.ripgrep
        pkgs.vim
        pkgs.wget
        pkgs.yarn-berry_4
      ];

      fonts.packages = with pkgs; [
        nerd-fonts.im-writing
        nerd-fonts.hack
        nerd-fonts.blex-mono
        nerd-fonts.jetbrains-mono
      ];
    };
}
