{ config, lib, ... }:

let
  domain = config.internet.domain;
in
{
  flake.modules.nixos.filebrowser-quantum =
    { pkgs, config, ... }:
    {
      options.services.filebrowser-quantum.addToGroup = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Users to add to the filebrowser group.";
      };

      config =
        let
          cfg = config.services.filebrowser-quantum;
        in
        {
          users = {
            groups = {
              filebrowser = { };
            };
            users =
              (lib.genAttrs cfg.addToGroup (_: {
                extraGroups = [ "filebrowser" ];
              }))
              // {
                filebrowser = {
                  isSystemUser = true;
                  group = "filebrowser";
                };
              };
          };

          systemd.tmpfiles.rules = [
            "Z /mnt/Media/Music/sufifi 2770 filebrowser filebrowser -"
          ];

          systemd.services.filebrowser-quantum =
            let
              fbConfig = (pkgs.formats.yaml { }).generate "filebrowser.yaml" {
                http = {
                  port = 8772;
                  listen = "127.0.0.1";
                  externalUrl = "https://upload.${domain}";
                  trustProxyHeaders = true;
                };
                server = {
                  database.path = "./filebrowser.sqlite";
                  sources = [
                    {
                      path = "/mnt/Media/Music/sufifi";
                      config = {
                        defaultPermissions = {
                          view = true;
                          download = true;
                        };
                      };
                    }
                  ];
                };
              };
            in
            {
              enable = true;
              description = "Filebrowser Quantum";
              wantedBy = [ "multi-user.target" ];
              path = [ pkgs.ffmpeg ];
              serviceConfig = {
                StateDirectory = "filebrowser";
                WorkingDirectory = "/var/lib/filebrowser";
                ExecStart = "${pkgs.filebrowser-quantum}/bin/filebrowser-quantum -c ${fbConfig}";
                User = "filebrowser";
                Group = "filebrowser";
                Restart = "on-failure";
                IPAddressDeny = "any";
                IPAddressAllow = "localhost";
              };
            };
        };
    };
}
