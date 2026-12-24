{ config, lib, ... }:
let
  tailnet = config.remoteAccess.tailnet;
in
{
  options.remoteAccess.tailnet = lib.mkOption {
    type = lib.types.str;
    description = "Tailnet name.";
  };

  config = {
    remoteAccess.tailnet = "tail4b1b78.ts.net";

    flake.modules = {
      nixos.remote-access = {
        services = {
          eternal-terminal = {
            enable = true;
          };
          openssh = {
            enable = true;
            settings.PasswordAuthentication = false;
          };
          tailscale = {
            enable = true;
            openFirewall = true;
          };
        };

        networking.firewall.trustedInterfaces = [ "tailscale0" ];

        systemd.services.tailscaled = {
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
        };
      };

      darwin.remote-access = {
        services = {
          eternal-terminal.enable = true;
          openssh = {
            enable = true;
            extraConfig = ''
              PasswordAuthentication no
            '';
          };
          tailscale.enable = true;
        };

        launchd.daemons.tailscaled.serviceConfig = {
          StandardOutPath = "/tmp/tailscaled.log";
          StandardErrorPath = "/tmp/tailscaled.err.log";
        };
      };

      homeManager.remote-access =
        let
          withTailnetHostname = (
            name: host:
            {
              hostname = "${name}.${tailnet}";
            }
            // host
          );
          lemonadeForward = {
            # 2490 on the remote side: the remote's own lemonade server holds 2489.
            RemoteForward = {
              bind.port = 2490;
              host.address = "127.0.0.1";
              host.port = 2489;
            };
          };
          hosts =
            {
              main = lemonadeForward;
              portable = lemonadeForward;
              luggable = lemonadeForward;
              work = lemonadeForward // {
                user = "andybolton";
              };
              jetkvm = {
                user = "root";
              };
            }
            |> lib.mapAttrs withTailnetHostname;
        in
        {
          programs.ssh = {
            enable = true;
            enableDefaultConfig = false;
            includes = [ "~/.ssh/config.local" ];
            extraConfig = ''
              ServerAliveInterval 15
              ServerAliveCountMax 4
              TCPKeepAlive yes
            '';
            settings = {
              "*" = {
                user = "andy";
                identityfile = "~/.ssh/id_ed25519";
              };
            }
            // hosts;
          };
        };
    };
  };
}
