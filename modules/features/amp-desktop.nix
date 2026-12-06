# Amp desktop app (beta channel) from Amp's own Homebrew tap.
# Requires Apple silicon and macOS 26+. The app auto-updates itself.
{
  den.aspects.amp-desktop.darwin.homebrew = {
    taps = [ "ampcode/tap" ];
    casks = [ "ampcode/tap/amp@beta" ];
  };
}
