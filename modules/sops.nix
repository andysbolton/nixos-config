{
  config,
  inputs,
  lib,
  ...
}:
let
  terraformPath = config.sops.terraformPath;

  readKey = path: lib.trim (builtins.readFile path);

  hostKeys =
    ../hosts
    |> builtins.readDir
    |> builtins.attrNames
    |> builtins.filter (host: builtins.pathExists ../hosts/${host}/keys/age.pub)
    |> lib.flip lib.genAttrs (host: readKey ../hosts/${host}/keys/age.pub);

  personalKey = readKey ../keys/andy.age;

  createRule = path: keys: {
    path_regex = path;
    key_groups = [
      {
        age = [
          personalKey
        ]
        ++ keys;
      }
    ];
  };

  rules =
    lib.mapAttrsToList (host: key: createRule "hosts/${host}/secrets\\.yaml$" [ key ]) hostKeys
    ++ [
      (createRule "secrets.yaml" (lib.attrValues hostKeys))
    ];

  terraform = { config, ... }: {
    options.sops.withTerraform = lib.mkEnableOption "the Terraform env file secret";

    config.sops = lib.mkIf config.sops.withTerraform {
      secrets = {
        "cloudflare/api_token".sopsFile = ../secrets.yaml;
        "digitalocean/api_token".sopsFile = ../secrets.yaml;
        "terraform/state_passphrase".sopsFile = ../secrets.yaml;
      };
      templates."terraform/.env" = {
        content = ''
          CLOUDFLARE_API_TOKEN=${config.sops.placeholder."cloudflare/api_token"}
          TF_VAR_passphrase=${config.sops.placeholder."terraform/state_passphrase"}
          DIGITALOCEAN_TOKEN=${config.sops.placeholder."digitalocean/api_token"}
        '';
        owner = config.me.username;
        path = terraformPath;
      };
    };
  };
in
{
  options.sops.terraformPath = lib.mkOption {
    type = lib.types.str;
    default = "/run/secrets/terraform/.env";
  };

  config.flake.modules = {
    nixos.sops = { config, ... }: {
      imports = [
        inputs.sops-nix.nixosModules.sops
        terraform
      ];

      sops = {
        useSystemdActivation = true;
        defaultSopsFile = ../hosts/${config.networking.hostName}/secrets.yaml;
      };
    };

    darwin.sops = { config, ... }: {
      imports = [
        inputs.sops-nix.darwinModules.sops
        terraform
      ];

      sops.defaultSopsFile = ../hosts/${config.networking.hostName}/secrets.yaml;
    };

    homeManager.sops-config =
      { pkgs, ... }:
      let
        file = (pkgs.formats.yaml { }).generate "sops-config.yaml" { creation_rules = rules; };
      in
      {
        home.file.".sops.yaml".source = file;
      };
  };
}
