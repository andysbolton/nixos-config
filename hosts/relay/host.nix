{ config, inputs, ... }:
{
  flake.nixosConfigurations.relay = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit inputs; };
    modules = [
      ./configuration.nix
      config.flake.modules.nixos.base
      config.flake.modules.nixos.sops
      config.flake.modules.nixos.wireguard
      inputs.disko.nixosModules.disko
    ];
  };

  perSystem =
    { lib, pkgs, ... }:
    let
      region = "sfo3";
      flake = "\${abspath(\"\${path.root}/..\")}";
      exposed = (inputs.self.lib.data "exposed");
      extraFilesScript = pkgs.writeShellApplication {
        name = "copy-host-ssh";
        runtimeInputs = [ pkgs.sops ];
        text = ''
          mkdir -p etc/ssh
          sops -d --extract '["ssh_host_key"]["ed25519"]' ${./secrets.yaml} > etc/ssh/ssh_host_ed25519_key
          chmod 600 etc/ssh/ssh_host_ed25519_key
        '';
      };
    in
    {
      terranix.terranixConfigurations.infra = {
        modules = [
          {
            resource.digitalocean_ssh_key.andy = {
              name = "andy";
              public_key = builtins.readFile ../../keys/andy-ed25519.pub;
            };

            resource.digitalocean_droplet.relay = {
              name = "relay";
              inherit region;
              size = "s-1vcpu-2gb";
              image = "debian-13-x64";
              ssh_keys = [ "\${digitalocean_ssh_key.andy.fingerprint}" ];
            };

            module.nixos = {
              source = "github.com/nix-community/nixos-anywhere/terraform/all-in-one";
              nixos_system_attr = "${flake}#nixosConfigurations.relay.config.system.build.toplevel";
              nixos_partitioner_attr = "${flake}#nixosConfigurations.relay.config.system.build.diskoScript";
              extra_files_script = lib.getExe extraFilesScript;
              target_host = "\${digitalocean_droplet.relay.ipv4_address}";
              instance_id = "\${digitalocean_droplet.relay.id}";
            };

            resource.cloudflare_dns_record = lib.mkMerge [
              {
                relay = {
                  name = "relay.andybolton.sh";
                  zone_id = "\${data.cloudflare_zone.zone.zone_id}";
                  ttl = 1;
                  type = "A";
                  content = "\${digitalocean_droplet.relay.ipv4_address}";
                };
              }
              (
                exposed.proxied
                |> lib.mapAttrs (
                  name:
                  { sub, public, ... }:
                  {
                    name = "${sub}.andybolton.sh";
                    zone_id = "\${data.cloudflare_zone.zone.zone_id}";
                    ttl = 1;
                    type = "CNAME";
                    content = "\${cloudflare_dns_record.relay.name}";
                  }
                  // (
                    if public then
                      {
                        type = "CNAME";
                        content = "\${cloudflare_dns_record.relay.name}";
                      }
                    else
                      {
                        type = "A";
                        content = "\${data.tailscale_device.main.addresses[0]}";
                      }
                  )
                )
              )
              (
                exposed.direct
                |> lib.filterAttrs (_: value: value.sub)
                |> lib.mapAttrs (
                  name: _: {
                    name = "${name}.andybolton.sh";
                    zone_id = "\${data.cloudflare_zone.zone.zone_id}";
                    ttl = 1;
                    type = "CNAME";
                    content = "\${cloudflare_dns_record.relay.name}";
                  }
                )
              )
            ];

            output.ipv4.value = "\${digitalocean_droplet.relay.ipv4_address}";
          }
        ];
      };
    };
}
