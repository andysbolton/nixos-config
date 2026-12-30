{ lib, config, ... }:
{
  options.lemonade = {
    address = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = "127.0.0.1";
    };
    port = lib.mkOption {
      type = lib.types.port;
      readOnly = true;
      default = 2490;
    };
    defaultPort = lib.mkOption {
      type = lib.types.port;
      readOnly = true;
      default = 2489;
      description = "Port that lemonade clients use when given no --port.";
    };
  };

  config.flake.modules.homeManager.lemonade =
    { lib, pkgs, ... }:
    let
      # The server listens on all interfaces and allows any address by default.
      serverArgs = [
        "server"
        "--allow=${config.lemonade.address}"
        "--port=${toString config.lemonade.port}"
      ];
    in
    lib.mkMerge [
      { home.packages = [ pkgs.lemonade ]; }

      (lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        systemd.user.services.lemonade = {
          Unit = {
            Description = "Lemonade clipboard server";
            PartOf = [ "graphical-session.target" ];
            After = [ "graphical-session.target" ];
          };
          Service = {
            ExecStart = lib.escapeShellArgs ([ (lib.getExe pkgs.lemonade) ] ++ serverArgs);
            # wl-copy runs cat.
            Environment = [
              "PATH=${
                lib.makeBinPath [
                  pkgs.coreutils
                  pkgs.wl-clipboard
                ]
              }"
            ];
            Restart = "on-failure";
          };
          Install.WantedBy = [ "graphical-session.target" ];
        };
      })

      (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        launchd.agents.lemonade = {
          enable = true;
          config = {
            ProgramArguments = [ (lib.getExe pkgs.lemonade) ] ++ serverArgs;
            # pbcopy/pbpaste default to MacRoman without a UTF-8 locale (none under launchd).
            EnvironmentVariables.LC_CTYPE = "UTF-8";
            KeepAlive = true;
            RunAtLoad = true;
          };
        };
      })
    ];
}
