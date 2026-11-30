{ lib, ... }:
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
    };
  };
}
