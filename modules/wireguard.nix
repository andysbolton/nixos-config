{ config, lib, ... }:
let
  ipv4 = import ./_ipv4.nix { inherit lib; };

  peers = config.hosts |> lib.mapAttrs (_: h: h.wireguard) |> lib.filterAttrs (_: w: w != null);

  exposedServices = config.exposed |> lib.filterAttrs (_: e: e.via == "direct");

  subnet = ipv4.parseCidr "10.1.1.0/24";

  domain = config.internet.domain;
in
with lib.types;
{
  options.hosts = lib.mkOption {
    type = attrsOf (
      submodule (
        { name, ... }: {
          options.wireguard = lib.mkOption {
            type = nullOr (
              submodule (
                { config, ... }: {
                  options = {
                    role = lib.mkOption {
                      type = enum [
                        "hub"
                        "spoke"
                      ];
                    };

                    host = lib.mkOption { type = int; };

                    publicKey = lib.mkOption {
                      type = str;
                      readOnly = true;
                      default = (builtins.readFile ../hosts/${name}/keys/wg.pub) |> lib.trim;
                    };

                    endpoint = lib.mkOption {
                      type = nullOr str;
                      readOnly = true;
                      default = if config.role == "hub" then "${name}.${domain}" else null;
                    };

                    ip = lib.mkOption {
                      type = raw; # _ipv4.nix
                      readOnly = true;
                      default = subnet.nthHost config.host;
                    };
                  };
                }
              )
            );
            default = null;
          };
        }
      )
    );
  };

  config.flake.modules.nixos.wireguard = { config, ... }: {
    config =
      let
        hostName = config.networking.hostName;
        this = peers.${hostName};
        hub = lib.findFirst (p: p.role == "hub") (throw "no hub") (lib.attrValues peers);
        thisIsHub = this.role == "hub";
        other = removeAttrs peers [ hostName ];
        listenPort = 51820;
      in
      lib.mkMerge [
        {
          sops.secrets."wireguard/key" = { };

          networking.wireguard = {
            useNetworkd = true;
            interfaces.wg0 = {
              ips = [ this.ip.withPrefix ];
              privateKeyFile = config.sops.secrets."wireguard/key".path;
            };
          };

          assertions = [
            {
              assertion = config.networking.useNetworkd;
              message = "Networkd is required for this module, you appear to have it disabled.";
            }
          ];
        }

        (lib.mkIf thisIsHub {
          networking.firewall = {
            allowedUDPPorts = [ listenPort ];
          };

          networking.nat = {
            internalInterfaces = [ "wg0" ];
            forwardPorts =
              lib.mapCartesianProduct
                ({ service, peer }: {
                  sourcePort = service.port;
                  destination = "${peer.ip.address}:${toString service.port}";
                  proto = "tcp";
                })
                {
                  service = exposedServices |> lib.mapAttrsToList (_: v: v);
                  peer = other |> lib.mapAttrsToList (_: v: v);
                };
          };

          networking.wireguard.interfaces.wg0 = {
            inherit listenPort;
            peers =
              other
              |> lib.mapAttrsToList (
                _: peer: {
                  inherit (peer) publicKey;
                  allowedIPs = [
                    "${peer.ip.address}/32"
                  ];
                }
              );
          };

          assertions = [
            {
              assertion = config.networking.nat.enable && config.networking.nat.externalInterface != null;
              message = "wireguard hub: networking.nat must be enabled with an externalInterface.";
            }
          ];
        })

        (lib.mkIf (!thisIsHub) {
          systemd.network.config.routeTables.relay = 100;

          systemd.network.networks."40-wg0".routingPolicyRules = [
            {
              Table = "relay";
              Priority = 100;
              From = this.ip.address;
            }
          ];

          networking.firewall.interfaces.wg0.allowedTCPPorts =
            exposedServices |> lib.mapAttrsToList (_: { port, ... }: port);

          networking.wireguard.interfaces.wg0 = {
            table = "relay";
            peers = [
              {
                inherit (hub) publicKey;
                allowedIPs = [
                  "0.0.0.0/0"
                ];
                endpoint = "${hub.endpoint}:${toString listenPort}";
                persistentKeepalive = 25;
              }
            ];
          };
        })
      ];
  };
}
