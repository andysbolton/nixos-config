{
  config,
  inputs,
  lib,
  ...
}:
let
  terraformPath = config.sops.terraformPath;
  tailnet = (inputs.self.lib.data "internet").tailnet;
in
{
  imports = [ inputs.terranix.flakeModule ];

  perSystem = { pkgs, ... }: {
    options.terranix.terranixConfigurations = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          workdir = "./infra";

          modules = [
            {
              variable.passphrase = {
                type = "string";
                sensitive = true;
              };

              terraform = {
                required_providers = {
                  cloudflare.source = "cloudflare/cloudflare";
                  digitalocean.source = "digitalocean/digitalocean";
                  tailscale.source = "tailscale/tailscale";
                };

                # In JSON, these encryption references must be bare strings, not "${...}".
                encryption = {
                  key_provider.pbkdf2.main.passphrase = "\${var.passphrase}";
                  method.aes_gcm.main.keys = "key_provider.pbkdf2.main";
                  state = {
                    method = "method.aes_gcm.main";
                    enforced = true;
                  };
                  plan = {
                    method = "method.aes_gcm.main";
                    enforced = true;
                  };
                };
              };

              provider.tailscale = {
                inherit tailnet;
              };
            }
          ];

          terraformWrapper = {
            package = pkgs.opentofu;
            prefixText = ''
              set -a
              # shellcheck source=/dev/null
              source ${terraformPath}
              set +a
            '';
          };
        }
      );
    };
  };
}
