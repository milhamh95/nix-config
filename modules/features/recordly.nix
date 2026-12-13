{
  den.aspects.recordly.darwin.homebrew.casks = [ "recordly" ];

  den.aspects.recordly.homeManager =
    { lib, ... }:
    {
      home.activation = {
        configureRecordly = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          if [ ! -d "$HOME/Documents/recordly" ]; then
            echo "Creating Recordly directory... ⚙️"
            $DRY_RUN_CMD mkdir -p "$HOME/Documents/recordly"
            echo "Recordly directory created at $HOME/Documents/recordly ✅"
          fi
        '';
      };
    };
}
