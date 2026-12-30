{ lib, ... }:
with lib.types;
{
  options.exposed = lib.mkOption {
    description = "Services on main that are reachable through relay.";
    type = attrsOf (submodule {
      options = {
        port = lib.mkOption {
          type = port;
        };
        via = lib.mkOption {
          type = enum [
            "proxy"
            "direct"
          ];
          description = ''
            proxy: relay :443 → nginx on main → service.
            direct: relay forwards the port to main over WireGuard.
          '';
        };
        sub = lib.mkOption {
          type = nullOr str;
          default = null;
          description = "Subdomain of `internet.domain`. null: no DNS record.";
        };
        public = lib.mkOption {
          type = bool;
          default = false;
          description = "proxy only: DNS points at relay. Otherwise it points at main's tailnet address.";
        };
      };
    });
  };

  config.exposed = {
    bazarr = {
      via = "proxy";
      port = 6767;
      sub = "baz.arr";
    };
    prowlarr = {
      via = "proxy";
      port = 9696;
      sub = "prowl.arr";
    };
    radarr = {
      via = "proxy";
      port = 7878;
      sub = "rad.arr";
    };
    sonarr = {
      via = "proxy";
      port = 8989;
      sub = "son.arr";
    };
    filebrowser = {
      via = "proxy";
      port = 8772;
      sub = "upload";
    };
    meshcentral = {
      via = "proxy";
      port = 1025;
      sub = "mesh";
    };
    mps = {
      via = "direct";
      port = 4433;
      sub = "mps";
    };
    plex = {
      via = "direct";
      port = 32400;
      sub = "plex";
    };
  };
}
