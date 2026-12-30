{ config, lib, ... }:
let
  tailnet = config.internet.tailnet;
in
{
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
        hosts =
          (
            config.hosts
            |> lib.filterAttrs (_: value: value.ssh != null)
            |> lib.mapAttrs (
              host:
              { ssh, ... }:
              (
                {
                  HostName = "${host}.${tailnet}";
                }
                // lib.optionalAttrs (ssh.user != null) { User = ssh.user; }
                // lib.optionalAttrs ssh.lemonade {
                  RemoteForward = {
                    bind.port = config.lemonade.defaultPort;
                    host = {
                      inherit (config.lemonade) address port;
                    };
                  };
                }
              )
            )
          )
          // {
            jetkvm = {
              HostName = "jetkvm.${tailnet}";
              User = "root";
            };
          };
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
              User = "andy";
              IdentityFile = "~/.ssh/id_ed25519";
            };
          }
          // hosts;
        };
      };
  };
}
