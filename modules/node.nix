{ lib, ... }:
let
  networkLib = import ./_network.nix { inherit lib; };
in
{
  flake.modules.nixos.node.options.node.networks = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule networkLib.networkModule);
    default = { };
    description = "Networks that this node connects to.";
  };
}
