{
  config,
  lib,
  inputs,
  pkgs,
  ...
}:
let
  fleetNetworks = import ../../modules/fleet/_networks.nix { inherit lib; };
  trunk = "enp1s0";
  createNetworks = fleetNetworks.forHost trunk;
  networks = config.router.networks;
  router = config.fleet.router;
  tftpAddress = (networks.management.subnet.nthHost 2).address;
  switchCfg = pkgs.writeTextDir "switch.cfg" ''
    !SG2008

    system-time ntp UTC-05:00 ${router.addresses.management} 162.159.200.1 12

    system-time dst predefined USA

    user name admin privilege admin secret 5 $1$F4M9B7B7I3G8K<F;N7A1O<E:C5N1@8F1)/--(

    no service reset-disable

    ip ssh server

    snmp-server

    boot autoinstall retry-count 3

    no controller cloud-based privacy-policy

    interface vlan 1
      ip address-alloc dhcp
      ipv6 enable
    #

    ${
      networks
      |> lib.filterAttrs (_: network: network.link ? vlan)
      |> lib.mapAttrsToList (
        name: network: ''
          vlan ${toString network.id}
            name "${name}"
          #''
      )
      |> lib.concatStringsSep "\n\n"
    }

    interface gigabitEthernet 1/0/1
      switchport general allowed vlan 20,30 tagged
    #

    interface gigabitEthernet 1/0/2
      switchport general allowed vlan 20,30 tagged
    #

    interface gigabitEthernet 1/0/3
      switchport general allowed vlan 20,30 tagged
    #

    interface gigabitEthernet 1/0/4
      switchport general allowed vlan 20,30 tagged
    #

    interface gigabitEthernet 1/0/5
    #

    interface gigabitEthernet 1/0/6
    #

    interface gigabitEthernet 1/0/7
    #

    interface gigabitEthernet 1/0/8
    #

    end
  '';
in
{
  imports = [
    ./disko.nix
    ./hardware-configuration.nix
    ./virtualization.nix
    inputs.self.modules.nixos.base
    inputs.self.modules.nixos.fleet
    inputs.self.modules.nixos.headless
    inputs.self.modules.nixos.host-cert
    inputs.self.modules.nixos.host-cert-signer
    inputs.self.modules.nixos.pxe
    inputs.self.modules.nixos.router
    inputs.self.modules.nixos.sops
    inputs.self.modules.nixos.tailscale-key-minter
    inputs.self.modules.nixos.virtualization
  ];

  networking = {
    hostName = "router";
    firewall.interfaces.${trunk} = {
      allowedTCPPorts = [
        22 # SSH
        5000 # harmonia
      ];
      allowedUDPPorts = [
        69 # TFTP
      ];
    };
  };

  fleet = {
    hostCertSigner = {
      firewallInterfaces = [ trunk ];
    };
    tailscaleKeyMinter = {
      firewallInterfaces = [ trunk ];
    };
  };

  router = {
    wan.port = "eno1";
    nat.internalInterfaces = [ trunk ];
    networks = lib.recursiveUpdate (createNetworks router.host) {
      management = {
        dns = {
          enable = true;
          hosts = config.fleet.devices |> lib.mapAttrs (name: device: device.addresses.management);
        };

        timeserver.enable = true;

        dhcp =
          let
            reservations =
              config.fleet.devices
              |> lib.mapAttrsToList (
                _: device:
                {
                  inherit (device) mac;
                  ipAddress = device.addresses.management;
                  hostname = device.name;
                }
                // lib.optionalAttrs (device.type == "switch") {
                  optionData = {
                    tftp-server-name = tftpAddress;
                    boot-file-name = "switch.cfg";
                    tftp-server-address = tftpAddress;
                  };
                }
              );
          in
          {
            enable = true;

            pool = "${(networks.management.subnet.nthHost 150).address} - ${(networks.management.subnet.nthHost 240).address}";

            inherit reservations;
          };

        networkConfig = {
          address = [
            "${tftpAddress}/${toString networks.management.subnet.prefix}"
          ];

          dns = [ router.addresses.management ];
          domains = [
            "home.arpa"
            "~10.in-addr.arpa"
          ];
        };
      };
    };
  };

  services.meshcentral.enable = true;

  systemd.services.switch-web = {
    description = "Forward the switch web UI to the tailnet";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.socat}/bin/socat TCP-LISTEN:8100,fork,reuseaddr TCP:${config.fleet.switch.addresses.management}:80";
      DynamicUser = true;
      Restart = "on-failure";
    };
  };

  services.atftpd = {
    enable = true;
    root = switchCfg;
    extraOptions = [
      "--bind-address"
      tftpAddress
    ];
  };

  systemd.services.atftpd = rec {
    wants = [ "systemd-networkd-wait-online@${trunk}.service" ];
    after = wants;
  };

  pxe = {
    enable = false;
    firewallInterfaces = [ trunk ];
    kernelParams = [ "fleet.wipe" ];
    system = inputs.self.nixosConfigurations.fleet-netboot.config;
  };

  services.pixiecore = {
    dhcpNoBind = true;
    listen = router.addresses.management;
  };

  services.harmonia.cache.enable = true;

  sops =
    let
      tailscaleOnboarder = "tailscale/oauth/onboarder";
    in
    {
      secrets."host_ca" = { };
      secrets."${tailscaleOnboarder}/id" = { };
      secrets."${tailscaleOnboarder}/secret" = { };
    };

  system.extraDependencies =
    config.fleet.nodes
    |> builtins.attrNames
    |> lib.concatMap (
      name:
      let
        nodeBuild = inputs.self.nixosConfigurations.${name}.config.system.build;
      in
      [
        nodeBuild.toplevel
        nodeBuild.diskoScript
      ]
    );

  system.stateVersion = "26.05";
}
