{
  config,
  lib,
  inputs,
  pkgs,
  ...
}:
let
  mkVlan =
    {
      id,
      tagged ? true,
    }:
    let
      idString = toString id;
    in
    {
      inherit id tagged;
      name = if tagged then "${internalInterface}.${idString}" else internalInterface;
      gateway = "10.0.${idString}.1";
      subnet = "10.0.${idString}.0/24";
    };

  vlans = {
    management = mkVlan {
      id = 10;
      tagged = false;
    };
    cluster = mkVlan {
      id = 20;
    };
    storage = mkVlan {
      id = 30;
    };
  };

  taggedVlans = vlans |> lib.filterAttrs (_: vlan: vlan.tagged);

  internalInterface = "enp1s0";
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
    firewall.interfaces.enp1s0 = {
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
        address = [ "${vlans.management.gateway}/24" ];
        linkConfig.RequiredForOnline = "no";
        dns = [ vlans.management.gateway ];
        domains = [
          "home.arpa"
          "~10.in-addr.arpa"
        ];
        vlan = lib.attrNames taggedVlans;
      };
    }
    // lib.mapAttrs (_: { name, gateway, ... }: {
      inherit name;
      address = [ "${gateway}/24" ];
    }) taggedVlans;

    netdevs = lib.mapAttrs' (
      _:
      { name, id, ... }:
      lib.nameValuePair "${name}" {
        netdevConfig = {
          Name = name;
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
          id = 1;
          subnet = vlans.management.subnet;
          pools = [
            { pool = "10.0.10.150 - 10.0.10.240"; }
          ];
          reservations = lib.mapAttrsToList (_: d: {
            hw-address = d.mac;
            ip-address = d.ip;
            hostname = d.name;
          }) config.fleet.devices;
          option-data = [
            {
              name = "routers";
              data = vlans.management.gateway;
            }
            {
              name = "domain-name-servers";
              data = vlans.management.gateway;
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
          vlans.management.gateway
          "127.0.0.1"
        ];
        access-control = [
          "${vlans.management.subnet} allow"
          "127.0.0.0/8 allow"
        ];
        local-zone = ''"home.arpa." static'';
        local-data = lib.mapAttrsToList (
          _: d: ''"${d.name}.home.arpa. 3600 IN A ${d.ip}"''
        ) config.fleet.devices;
        local-data-ptr = lib.mapAttrsToList (
          _: d: ''"${d.ip} 3600 ${d.name}.home.arpa."''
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
    listen = config.fleet.router.ip;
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
