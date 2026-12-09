{
  config,
  lib,
  inputs,
  pkgs,
  ...
}:
let
  networking = config.fleet.networking;
  vlans = networking.vlans;
  router = config.fleet.router;
  internalInterface = "enp1s0";
  taggedVlans = networking.taggedVlans;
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
    inputs.self.modules.nixos.sops
    inputs.self.modules.nixos.tailscale-key-minter
    inputs.self.modules.nixos.virtualization
  ];

  environment.systemPackages = with pkgs; [
    arp-scan
    dig
    nmap
    tcpdump
  ];

  networking = {
    hostName = "router";
    nat = {
      enable = true;
      externalInterface = "eno1";
      internalInterfaces = [ internalInterface ];
    };
    nftables.enable = true;
    useDHCP = false;
    useNetworkd = true;
    firewall.interfaces.${internalInterface} = {
      allowedTCPPorts = [
        22 # SSH
        53 # DNS
        5000 # harmonia
      ];
      allowedUDPPorts = [
        53 # DNS
        67 # DHCP
      ];
    };
  };

  fleet.hostCertSigner.firewallInterfaces = [ internalInterface ];
  fleet.tailscaleKeyMinter.firewallInterfaces = [ internalInterface ];

  systemd.network = {
    enable = true;
    networks = {
      wan = {
        name = "eno1";
        DHCP = "yes";
        dhcpV4Config.RequestAddress = "192.168.1.155";
      };
      management = {
        name = internalInterface;
        address = [ "${router.addresses.management}/24" ];
        linkConfig.RequiredForOnline = "no";
        dns = [ router.addresses.management ];
        domains = [
          "home.arpa"
          "~10.in-addr.arpa"
        ];
        vlan = lib.attrNames taggedVlans;
      };
    }
    // lib.mapAttrs (vlan: _: {
      name = vlan;
      address = [ "${router.addresses.${vlan}}/24" ];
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

  services.meshcentral.enable = true;

  services.kea.dhcp4 = {
    enable = true;
    settings = {
      interfaces-config = {
        interfaces = [ internalInterface ];
      };
      match-client-id = false;
      subnet4 = [
        {
          id = vlans.management.id;
          subnet = vlans.management.subnet;
          pools = [
            { pool = "${vlans.management.prefix}.150 - ${vlans.management.prefix}.240"; }
          ];
          reservations = lib.mapAttrsToList (_: device: {
            hw-address = device.mac;
            ip-address = device.addresses.management;
            hostname = device.name;
          }) config.fleet.devices;
          option-data = [
            {
              name = "routers";
              data = router.addresses.management;
            }
            {
              name = "domain-name-servers";
              data = router.addresses.management;
            }
            {
              name = "domain-search";
              data = "home.arpa";
            }
          ];
        }
      ];
      valid-lifetime = 3600;
    };
  };

  services.unbound = {
    enable = true;
    checkconf = true;
    settings = {
      server = {
        interface = [
          router.addresses.management
          "127.0.0.1"
        ];
        access-control = [
          "${vlans.management.subnet} allow"
          "127.0.0.0/8 allow"
        ];
        local-zone = ''"home.arpa." static'';
        local-data = lib.mapAttrsToList (
          _: device: ''"${device.name}.home.arpa. 3600 IN A ${device.addresses.management}"''
        ) config.fleet.devices;
        local-data-ptr = lib.mapAttrsToList (
          _: device: ''"${device.addresses.management} 3600 ${device.name}.home.arpa."''
        ) config.fleet.devices;
      };
      forward-zone = [
        {
          name = ".";
          forward-addr = [
            "1.1.1.1@853#cloudflare-dns.com"
            "1.0.0.1@853#cloudflare-dns.com"
          ];
          forward-tls-upstream = "yes";
        }
      ];
    };
  };

  pxe = {
    firewallInterfaces = [ internalInterface ];
    wipe = true;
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
