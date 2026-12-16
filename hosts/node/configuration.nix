{
  config,
  inputs,
  pkgs,
  lib,
  ...
}:
let
  fleetNetworks = import ../../modules/fleet/_networks.nix { inherit lib; };
  fleet = config.fleet;
  device = fleet.device;
  trunk = "eno1";
  vlans = config.node.networks |> lib.filterAttrs (_: network: network.link ? vlan);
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
    inputs.self.modules.nixos.node
    inputs.self.modules.nixos.tailscale-enroll
    inputs.self.modules.nixos.virtualization
  ];

  virtualisation.vmVariant.boot.resumeDevice = lib.mkForce "";

  boot.initrd.systemd.contents."/etc/hostname".enable = false;

  node.networks = fleetNetworks.forHost trunk device.host;

  networking = {
    hostName = device.name;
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
        vlan = vlans |> lib.mapAttrsToList (_: network: network.interface);
        dhcpV4Config.UseHostname = false;
      };
    }
    // (
      vlans
      |> lib.mapAttrs (
        _:
        { interface, interfaceAddress, ... }:
        {
          name = interface;
          address = [ interfaceAddress ];
        }
      )
    );

    netdevs =
      vlans
      |> lib.mapAttrs (
        _:
        { id, interface, ... }:
        {
          netdevConfig = {
            Name = interface;
            Kind = "vlan";
          };
          vlanConfig.Id = id;
        }
      );
  };

  systemd.services.nic-guard = {
    description = "Reboot when ${trunk} returns from a long link loss or passes no traffic";
    wantedBy = [ "multi-user.target" ];
    path = [
      pkgs.iputils
      pkgs.systemd
    ];
    script = ''
      last_ok=$SECONDS
      down_since=""
      while sleep 5; do
        if [ "$(cat /sys/class/net/${trunk}/carrier 2>/dev/null)" != 1 ]; then
          down_since=''${down_since:-$SECONDS}
          continue
        fi
        if [ -n "$down_since" ] && (( SECONDS - down_since >= 60 )); then
          echo "<2>${trunk} back after $(( SECONDS - down_since )) s down, rebooting"
          systemctl reboot
        fi
        down_since=""
        if ping -c1 -W2 ${fleet.router.addresses.management} >/dev/null || ping -c1 -W2 ${fleet.switch.addresses.management} >/dev/null; then
          last_ok=$SECONDS
        elif (( SECONDS - last_ok >= 120 )); then
          echo "<2>${trunk} up, no traffic for $(( SECONDS - last_ok )) s, rebooting"
          systemctl reboot
        fi
      done
    '';
  };

  networking.timeServers = [ ];

  system.stateVersion = "26.05";
}
