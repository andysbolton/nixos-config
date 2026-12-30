{ config, ... }:
let
  domain = config.internet.domain;
in
{
  perSystem = { lib, ... }: {
    terranix.terranixConfigurations.infra = {
      modules = [
        {
          data.cloudflare_zone.zone = {
            filter = {
              name = domain;
            };
          };

          resource.cloudflare_dns_record =
            {
              github_pages_1 = "185.199.108.153";
              github_pages_2 = "185.199.109.153";
              github_pages_3 = "185.199.110.153";
              github_pages_4 = "185.199.111.153";
            }
            |> lib.mapAttrs (
              _: value: {
                name = domain;
                zone_id = "\${data.cloudflare_zone.zone.zone_id}";
                ttl = 1;
                type = "A";
                content = value;
              }
            );
        }
      ];
    };
  };
}
