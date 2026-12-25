{ lib, ... }:
let
  forwarding = {
    plex = 32400;
    mps = 4433;
  };
  option = lib.mkOption {
    type = lib.types.attrsOf lib.types.int;
    readOnly = true;
    default = forwarding;
  };
in
{
  options.forwarding = option;

  config.flake.modules.nixos.forwarding = {
    options.forwarding = option;
  };
}
