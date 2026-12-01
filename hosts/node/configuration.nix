{
  inputs,
  lib,
  ...
}:
{
  imports = [
    ./disko.nix
    ./hardware-configuration.nix
    inputs.self.modules.nixos.base
    inputs.self.modules.nixos.fleet
    inputs.self.modules.nixos.fleet-ssh
    inputs.self.modules.nixos.headless
    inputs.self.modules.nixos.host-cert
    inputs.self.modules.nixos.tailscale-enroll
  ];

  virtualisation.vmVariant.boot.resumeDevice = lib.mkForce "";

  networking = {
    hostName = "";
    useNetworkd = true;
    useDHCP = false;
  };

  systemd.network = {
    enable = true;
    config.networkConfig.UseDomains = true;
    networks.lan = {
      DHCP = "yes";
      matchConfig = {
        Type = "ether";
      };
    };
  };

  system.stateVersion = "26.05";
}
