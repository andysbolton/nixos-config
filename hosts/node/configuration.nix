{
  config,
  inputs,
  lib,
  ...
}:
let
  device = config.fleet.device;
  taggedVlans = config.fleet.networking.taggedVlans;
in
{
  imports = [
    ./disko.nix
    ./hardware-configuration.nix
    ./virtualization.nix
    inputs.self.modules.nixos.base
    inputs.self.modules.nixos.fleet
    inputs.self.modules.nixos.fleet-ssh
    inputs.self.modules.nixos.headless
    inputs.self.modules.nixos.host-cert
    inputs.self.modules.nixos.tailscale-enroll
    inputs.self.modules.nixos.virtualization
  ];

  virtualisation.vmVariant.boot.resumeDevice = lib.mkForce "";

  system.name = "node";

  networking = {
    hostName = "";
    useNetworkd = true;
    useDHCP = false;
  };

  systemd.network = {
    enable = true;
    config.networkConfig.UseDomains = true;
    networks = {
      lan = {
        DHCP = "yes";
        matchConfig = {
          Type = "ether";
        };
        vlan = lib.attrNames taggedVlans;
      };
    }
    // lib.mapAttrs (vlan: _: {
      name = vlan;
      address = [ "${device.addresses.${vlan}}/24" ];
    }) taggedVlans;

    netdevs = lib.mapAttrs (
      vlan:
      { id, ... }:
      {
        netdevConfig = {
          Name = vlan;
          Kind = "vlan";
        };
        vlanConfig.Id = id;
      }
    ) taggedVlans;
  };

  system.stateVersion = "26.05";
}
