{
  flake.modules.nixos.pxe = { config, lib, ... }: {
    options.pxe = {
      enable = lib.mkEnableOption "PXE";

      port = lib.mkOption {
        type = lib.types.port;
        default = 80;
      };

      firewallInterfaces = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        description = "Interfaces for which to open firewall ports.";
        default = [ ];
      };

      kernelParams = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        description = "Additional Linux kernel params.";
        default = [ ];
      };

      system = lib.mkOption {
        type = lib.types.raw;
        description = "Evaluated NixOS config to serve over PXE.";
      };
    };

    config =
      let
        netboot = config.pxe.system;
        build = netboot.system.build;
      in
      {
        services.pixiecore = {
          enable = config.pxe.enable;
          port = config.pxe.port;
          statusPort = config.pxe.port;
          openFirewall = false; # open it ourselves below so we can specify the interface
          kernel = "${build.kernel}/bzImage";
          cmdLine = "init=${build.toplevel}/init ${
            toString (netboot.boot.kernelParams ++ config.pxe.kernelParams)
          }";
          initrd = "${build.netbootRamdisk}/initrd";
        };

        networking.firewall.interfaces = lib.mkIf config.pxe.enable (
          lib.genAttrs config.pxe.firewallInterfaces (i: {
            allowedTCPPorts = [
              config.pxe.port
            ];
            allowedUDPPorts = [
              67
              69
              4011
            ];
          })
        );
      };
  };
}
