{ config, ... }:
let
  domain = config.internet.domain;
in
{
  flake.modules.nixos.dyndns = { config, ... }: {
    services.cloudflare-dyndns = {
      enable = true;
      apiTokenFile = config.sops.secrets."cloudflare/api_token".path;
      domains = [ "mps.${domain}" ];
    };
  };
}
