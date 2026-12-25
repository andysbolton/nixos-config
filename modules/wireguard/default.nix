{ lib, inputs, ... }:
let
  peers = import ./_peers.nix { inherit lib; };
  ports = (inputs.self.lib.data "exposed").direct;
in
{
  flake.modules.nixos.wireguard = { config, ... }: {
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
            ports |> lib.mapAttrsToList (_: { port, ... }: port);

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
