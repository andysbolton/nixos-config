{ config, ... }:
let
  domain = config.internet.domain;
  meshcentral = config.exposed.meshcentral;
in
{
  flake.modules.nixos.meshcentral = {

    services.meshcentral =
      let
        meshUrl = "${meshcentral.sub}.${domain}";
      in
      {
        enable = true;
        settings.settings = {
          cert = meshUrl;
          exactPorts = true;
          mpsAliasHost = "mps.${domain}";
          port = meshcentral.port;
          redirPort = 0;
          portBind = "127.0.0.1";
          tlsOffload = "127.0.0.1";
        };
        settings.domains."" = {
          allowedOrigin = [
            meshUrl
          ];
          certUrl = "https://${meshUrl}";
          newAccounts = false;
          passwordRequirements.force2factor = true;
        };
      };
  };
}
