{ lib, ... }:
let
  subnet = ipv4.parseCidr "10.1.1.0/24";

  ipv4 = import ../_ipv4.nix { inherit lib; };

  readKey = path: lib.trim (builtins.readFile path);

  machines = {
    relay = {
      role = "hub";
      ip = subnet.nthHost 1;
      endpoint = "relay.andybolton.sh";
    };
    main = {
      role = "spoke";
      ip = subnet.nthHost 2;
    };
  };

in
machines
|> lib.mapAttrs (
  name: peer:
  peer
  // {
    publicKey = readKey ../../hosts/${name}/keys/wg.pub;
  }
)
