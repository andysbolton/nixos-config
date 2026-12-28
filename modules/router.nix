{ lib, ... }:
with lib.types;
let
  networkLib = import ./_network.nix { inherit lib; };

  reservationType = (
    submodule {
      options = {
        mac = lib.mkOption {
          type = str;
          description = "Hardware address of the reservation.";
        };
        ipAddress = lib.mkOption {
          type = str;
          description = "IP address of the reservation.";
        };
        hostname = lib.mkOption {
          type = str;
          description = "Hostname of the reservation.";
        };
        optionData = lib.mkOption {
          type = attrsOf str;
          description = "Additional option data for the reservation.";
          default = { };
        };
      };
    }
  );

  routerModule =
    { config, ... }:
    {
      options = {
        dhcp = {
          enable = lib.mkEnableOption "DHCP on this network";

          pool = lib.mkOption {
            type = str;
            description = "DHCP pool for this network.";
            default = "${(config.subnet.nthHost 100).address} - ${(config.subnet.nthHost 254).address}";
          };

          reservations = lib.mkOption {
            type = listOf reservationType;
            description = "Reservations for the DHCP server.";
            default = [ ];
          };
        };

        dns = {
          enable = lib.mkEnableOption "DNS on this network";
          hosts = lib.mkOption {
            type = attrsOf str;
            description = "Addresses of the hosts in home.arpa, by name.";
            default = { };
          };
        };

        timeserver = {
          enable = lib.mkEnableOption "NTP via chrony on this network";
        };

        networkConfig = lib.mkOption {
          type = attrsOf anything;
          description = "Options to pass to the networkd unit.";
          default = { };
        };
      };
    };
in
{
  flake.modules.nixos.router = { config, lib, ... }: {
    options = {
      router = {
        wan.port = lib.mkOption {
          type = str;
          description = "Physical interface of the WAN uplink. It gets its address by DHCP";
        };

        nat.internalInterfaces = lib.mkOption {
          type = listOf str;
          description = "Interfaces whose traffic the router sends to the WAN with NAT.";
        };

        networks = lib.mkOption {
          type = attrsOf (submodule [
            routerModule
            networkLib.networkModule
          ]);
          default = { };
          description = "Networks that this host connects to.";
        };
      };
    };

    config =
      let
        networks = config.router.networks;

        vlans = networks |> lib.filterAttrs (_: network: network.link ? vlan);

        bridges = networks |> lib.filterAttrs (_: network: network.link ? bridge);

        bridgePorts =
          bridges
          |> lib.concatMapAttrs (
            _: bridge:
            lib.genAttrs' bridge.link.bridge.ports (
              port:
              lib.nameValuePair "${bridge.interface}-${port}" {
                name = port;
                bridge = [ bridge.interface ];
              }
            )
          );

        generatedNetworks =
          networks
          |> lib.mapAttrs (
            name:
            {
              interface,
              ip,
              networkConfig,
              ...
            }:
            lib.mkMerge [
              {
                name = interface;
                address = lib.mkBefore [ ip.withPrefix ];
                vlan =
                  vlans
                  |> lib.filterAttrs (_: n: n.link.vlan.parent == interface)
                  |> lib.mapAttrsToList (_: n: n.interface);

                linkConfig.RequiredForOnline = "no";
              }
              networkConfig
            ]
          );
      in
      lib.mkMerge [
        {
          networking = {
            nftables.enable = true;
            useDHCP = false;
            useNetworkd = true;
            nat = {
              enable = true;
              externalInterface = config.router.wan.port;
              internalInterfaces = config.router.nat.internalInterfaces;
            };
          };

          systemd.network = {
            networks = lib.mkMerge [
              generatedNetworks
              bridgePorts
              {
                wan = {
                  name = config.router.wan.port;
                  DHCP = "yes";
                };
              }
            ];
            netdevs =
              (
                vlans
                |> lib.mapAttrs (
                  name:
                  { id, interface, ... }:
                  {
                    netdevConfig = {
                      Name = interface;
                      Kind = "vlan";
                    };
                    vlanConfig.Id = id;
                  }
                )
              )
              // (
                bridges
                |> lib.mapAttrs (
                  _:
                  { interface, ... }:
                  {
                    netdevConfig = {
                      Name = interface;
                      Kind = "bridge";
                    };
                  }
                )
              );
          };

          services.chrony =
            let
              timerserverNetworks = networks |> lib.filterAttrs (_: network: network.timeserver.enable);
            in
            {
              enable = (lib.lists.length (lib.attrNames timerserverNetworks)) > 0;
              servers = [
                "0.north-america.pool.ntp.org"
                "1.north-america.pool.ntp.org"
              ];
              extraConfig =
                timerserverNetworks
                |> lib.mapAttrsToList (_: network: "allow ${network.subnet.network}")
                |> lib.strings.concatLines;
            };
        }
        (
          let
            dhcpNetworks = networks |> lib.filterAttrs (_: network: network.dhcp.enable);
            dhcpInterfaces =
              dhcpNetworks |> lib.mapAttrsToList (_: network: network.interface) |> lib.lists.uniqueStrings;
          in
          {
            services.kea.dhcp4 = {
              enable = lib.lists.length (builtins.attrNames dhcpNetworks) > 0;
              settings = {
                interfaces-config = {
                  interfaces = dhcpInterfaces;
                };

                match-client-id = false;

                option-def = [
                  {
                    name = "tftp-server-address";
                    code = 150;
                    type = "ipv4-address";
                    array = true;
                    space = "dhcp4";
                  }
                ];

                subnet4 =
                  dhcpNetworks
                  |> lib.mapAttrsToList (
                    name:
                    {
                      dhcp,
                      ip,
                      subnet,
                      timeserver,
                      ...
                    }:
                    {
                      id = subnet.networkInt;

                      subnet = subnet.network;

                      pools = [
                        { pool = dhcp.pool; }
                      ];

                      reservations =
                        dhcp.reservations
                        |> lib.map (
                          {
                            mac,
                            ipAddress,
                            hostname,
                            optionData,
                          }:
                          {
                            inherit hostname;

                            hw-address = mac;
                            ip-address = ipAddress;
                            option-data = optionData |> lib.mapAttrsToList (name: data: { inherit name data; });
                          }
                        );

                      option-data = [
                        {
                          name = "routers";
                          data = ip.address;
                        }
                        {
                          name = "domain-name-servers";
                          data = ip.address;
                        }
                        {
                          name = "domain-search";
                          data = "home.arpa";
                        }
                      ]
                      ++ lib.optional timeserver.enable {
                        name = "ntp-servers";
                        data = ip.address;
                      };
                    }
                  );

                valid-lifetime = 3600;
              };
            };

            networking.firewall.interfaces = lib.genAttrs dhcpInterfaces (interface: {
              allowedUDPPorts = [
                67
              ];
            });
          }
        )
        (
          let
            dnsNetworks = networks |> lib.filterAttrs (_: network: network.dns.enable);
            dnsNetworkHosts = dnsNetworks |> lib.concatMapAttrs (_: network: network.dns.hosts);
            dnsInterfaces =
              dnsNetworks |> lib.mapAttrsToList (_: network: network.interface) |> lib.lists.uniqueStrings;
          in
          {
            services.unbound = {
              enable = (lib.lists.length (lib.attrNames dnsNetworks)) > 0;
              checkconf = true;
              settings = {
                server = {
                  interface = [
                    "127.0.0.1"
                  ]
                  ++ (dnsNetworks |> lib.mapAttrsToList (_: network: network.ip.address));

                  access-control = [
                    "127.0.0.0/8 allow"
                  ]
                  ++ (dnsNetworks |> lib.mapAttrsToList (_: { subnet, ... }: "${subnet.network} allow"));

                  local-zone = ''"home.arpa." static'';

                  local-data =
                    dnsNetworkHosts
                    |> lib.mapAttrsToList (name: address: ''"${name}.home.arpa. 3600 IN A ${address}"'');

                  local-data-ptr =
                    dnsNetworkHosts |> lib.mapAttrsToList (name: address: ''"${address} 3600 ${name}.home.arpa."'');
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

            networking.firewall.interfaces = lib.genAttrs dnsInterfaces (interface: {
              allowedTCPPorts = [
                53
              ];
              allowedUDPPorts = [
                53
              ];
            });
          }
        )
      ];
  };
}
