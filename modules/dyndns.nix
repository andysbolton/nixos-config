{
  flake.modules.nixos.dyndns = { config, ... }: {
    services.cloudflare-dyndns = {
      enable = true;
      apiTokenFile = config.sops.secrets."cloudfare_api_key".path;
      domains = [ "mps.andybolton.sh" ];
    };
  };
}
