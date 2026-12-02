{ inputs, lib, ... }:
let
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
in
{
  flake.modules = {
    nixos.sops = { config, ... }: {
      imports = [ inputs.sops-nix.nixosModules.sops ];

      sops = {
        defaultSopsFile = ../hosts/${config.networking.hostName}/secrets.yaml;
        secrets."onepassword/token" = {
          sopsFile = ../secrets.yaml;
          owner = config.me.username;
        };
      };
    };

    darwin.sops = { config, ... }: {
      imports = [ inputs.sops-nix.darwinModules.sops ];

      sops = {
        defaultSopsFile = ../hosts/${config.networking.hostName}/secrets.yaml;
        secrets."onepassword/token" = {
          sopsFile = ../secrets.yaml;
          owner = config.me.username;
        };
      };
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
