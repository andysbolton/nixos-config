{ lib, ... }:
let
  ipv4 = import ../_ipv4.nix { inherit lib; };

  network = ipv4.parseCidr "10.0.0.0/16";

  subnetBits = 8;

  mkNetwork = id: {
    inherit id;
    subnet = network.subnet subnetBits id;
  };
in
rec {
  untagged.management = mkNetwork 10;

  tagged = {
    cluster = mkNetwork 20;

    storage = mkNetwork 30;
  };

  all =
    let
      shared = lib.intersectAttrs tagged untagged |> lib.attrNames;
    in
    lib.throwIf (shared != [ ])
      "These networks are both tagged and untagged: ${lib.concatStringsSep ", " shared}"
      (tagged // untagged);

  maxHost = (network.subnet subnetBits 0).size - 2;

  forHost =
    trunk: host:
    all
    |> lib.mapAttrs (
      name: network:
      network
      // {
        inherit host;
        link = if tagged ? ${name} then { vlan.parent = trunk; } else { port = trunk; };
      }
    );
}
