{ inputs, den, lib, ... }:
{
  imports = [ inputs.den.flakeModule ];

  den.schema.user.classes = lib.mkDefault [ "homeManager" ];

  # Hosts accept darwin content (casks, system settings) written by aspects
  # included on the user. Without this it stays with the user and is dropped.
  # https://github.com/denful/den/issues/694
  den.schema.host.includes = [ den.batteries.user-aspects ];
}
