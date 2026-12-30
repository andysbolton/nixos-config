{ lib, ... }:
let
  ipv4 = import ../../modules/_ipv4.nix { inherit lib; };
  subnet = ipv4.parseCidr "192.168.1.1/24";
  bridgePorts = [
    "enp3s0"
    "enp4s0"
    "enp5s0"
  ];
in
{
  imports = [
    ./disko.nix
    ./hardware-configuration.nix
  ];

  networking.hostName = "home-gw";

  router = {
    wan.port = "enp2s0";
    nat.internalInterfaces = bridgePorts;
    networks.bridge = {
      id = 10;
      inherit subnet;
      host = 1;
      link.bridge.ports = bridgePorts;
    };
  };

  zramSwap.enable = true;

  system.stateVersion = "26.05";
}
