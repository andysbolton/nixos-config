{ config, lib, ... }:
let
  proxied = config.exposed |> lib.filterAttrs (_: e: e.via == "proxy");
  domain = config.internet.domain;
in
{
  flake.modules.nixos.proxy = { config, pkgs, ... }: {
    sops.templates."acme/.env".content = ''
      CLOUDFLARE_DNS_API_TOKEN=${config.sops.placeholder."cloudflare/api_token"}
    '';

    security.acme = {
      acceptTerms = true;
      defaults.email = "andy.s.bolton@gmail.com";
      certs =
        proxied
        |> lib.mapAttrs' (
          service:
          { sub, ... }:
          lib.nameValuePair "${sub}.${domain}" {
            dnsProvider = "cloudflare";
            group = "nginx";
            environmentFile = config.sops.templates."acme/.env".path;
          }
        );
    };

    services.nginx = {
      enable = true;
      recommendedProxySettings = true;
      recommendedTlsSettings = true;
      virtualHosts =
        (
          proxied
          |> lib.mapAttrs' (
            service:
            {
              sub,
              port,
              public,
              ...
            }:
            let
              url = "${sub}.${domain}";
            in
            (lib.nameValuePair url {
              listenAddresses = [
                "100.69.169.2"
              ]
              ++ lib.optional public "10.1.1.2";
              useACMEHost = url;
              forceSSL = true;
              locations."/" = {
                proxyPass = "http://127.0.0.1:${toString port}";
                proxyWebsockets = true;
              };
            })
          )
        )
        // {
          "_" = {
            default = true;
            rejectSSL = true;
            listenAddresses = [
              "100.69.169.2"
              "10.1.1.2"
            ];
            root = pkgs.writeTextDir "404.html" ''
              <!doctype html>
              <title>404</title>
              <h1>not found :3</h1>
            '';
            extraConfig = ''
              error_page 404 /404.html;
            '';
            locations."/".return = "404";
          };
        };
    };
    users.users.nginx.extraGroups = [ "acme" ];
  };
}
