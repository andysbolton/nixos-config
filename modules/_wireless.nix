{ config, lib, ... }:
{
  options.modules.wireless = with lib; {
    enable = mkEnableOption "wireless networking";
    secretsFile = mkOption {
      type = types.nullOr types.str;
      description = "Secrets file with PSK passphrase.";
      default = null;
    };
    networks = mkOption {
      type = types.listOf (
        types.submodule {
          options = {
            ssid = mkOption {
              type = types.str;
              description = "SSID of the network.";
            };
            pskSecret = mkOption {
              type = types.nullOr types.str;
              description = "PSK secret name.";
              default = null;
            };
          };
        }
      );
      default = [ ];
      description = "List of networks.";
    };
  };

  config = lib.mkIf config.modules.wireless.enable {
    networking.wireless = {
      enable = true;
      userControlled = true;
      fallbackToWPA2 = false;
      secretsFile =
        if config.modules.wireless.secretsFile != null then
          config.modules.wireless.secretsFile
        else
          config.sops.secrets.wifi.path or null;
      networks = lib.genAttrs' config.modules.wireless.networks (
        { ssid, pskSecret }:
        lib.nameValuePair ssid (lib.optionalAttrs (pskSecret != null) { pskRaw = "ext:${pskSecret}"; })
      );
    };
  };
}
