# Nimbra email client from its own Homebrew tap (not in homebrew/cask).
# Apple silicon only. The app auto-updates itself.
{
  den.aspects.nimbra.darwin.homebrew = {
    taps = [ "nimbra-mail/tap" ];
    casks = [ "nimbra-mail/tap/nimbra" ];
  };
}
