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

  hostSettings =
    host:
    let
      path = ../hosts/${host}/data.nix;
    in
    if builtins.pathExists path then import path else { };

  personalKey = readKey ../keys/andy.age;

  access =
    (hostKeys |> lib.mapAttrs' (host: _: lib.nameValuePair "hosts/${host}/secrets.yaml" [ host ]))
    // {
      "secrets.yaml" =
        hostKeys |> lib.attrNames |> lib.filter (host: (hostSettings host).sharedSecrets or false);
    };

  keysFor = hosts: [ personalKey ] ++ map (host: hostKeys.${host}) hosts;

  createRule = path: hosts: {
    path_regex = "${lib.escapeRegex path}$";
    key_groups = [ { age = keysFor hosts; } ];
  };

  rules = lib.mapAttrsToList createRule access;

  sopsConfig = pkgs: (pkgs.formats.yaml { }).generate "sops-config.yaml" { creation_rules = rules; };

  terraform = { config, ... }: {
    options.sops.withTerraform = lib.mkEnableOption "the Terraform env file secret";

    config.sops = lib.mkIf config.sops.withTerraform {
      secrets = {
        "cloudflare/api_token".sopsFile = ../secrets.yaml;
        "digitalocean/api_token".sopsFile = ../secrets.yaml;
        "tailscale/oauth/terraform/id".sopsFile = ../secrets.yaml;
        "tailscale/oauth/terraform/secret".sopsFile = ../secrets.yaml;
        "terraform/state_passphrase".sopsFile = ../secrets.yaml;
      };
      templates."terraform/.env" = {
        content = ''
          CLOUDFLARE_API_TOKEN=${config.sops.placeholder."cloudflare/api_token"}
          DIGITALOCEAN_TOKEN=${config.sops.placeholder."digitalocean/api_token"}
          TAILSCALE_OAUTH_CLIENT_ID=${config.sops.placeholder."tailscale/oauth/terraform/id"}
          TAILSCALE_OAUTH_CLIENT_SECRET=${config.sops.placeholder."tailscale/oauth/terraform/secret"}
          TF_VAR_passphrase=${config.sops.placeholder."terraform/state_passphrase"}
        '';
        owner = config.me.username;
        path = terraformPath;
      };
    };
  };
in
{
  options.sops = {
    terraformPath = lib.mkOption {
      type = lib.types.str;
      default = "/run/secrets/terraform/.env";
    };
  };

  config.flake.sopsAccess = access;

  config.flake.modules = {
    nixos.sops = { config, ... }: {
      imports = [
        inputs.sops-nix.nixosModules.sops
        terraform
      ];

      config.sops = {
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
  };

  config.perSystem =
    { pkgs, ... }:
    let
      sops-updatekeys = pkgs.writeShellApplication {
        name = "sops-updatekeys";
        runtimeInputs = [
          pkgs.git
          pkgs.sops
        ];
        text = ''
          cd "$(git rev-parse --show-toplevel)"
        ''
        + (
          access
          |> lib.attrNames
          |> map (path: "sops --config ${sopsConfig pkgs} updatekeys -y ${lib.escapeShellArg path}")
          |> lib.concatLines
        );
      };
    in
    {
      devShells.default = pkgs.mkShellNoCC {
        packages = [
          pkgs.sops
          sops-updatekeys
        ];
        SOPS_CONFIG = sopsConfig pkgs;
      };

      apps.sops-updatekeys.program = lib.getExe sops-updatekeys;

      checks.sops-recipients = pkgs.runCommand "sops-recipients" { nativeBuildInputs = [ pkgs.yq-go ]; } (
        (
          access
          |> lib.mapAttrsToList (
            path: hosts: ''
              diff -u --color=always <(yq '.sops.age[].recipient' ${../. + "/${path}"} | sort) \
                   <(printf '%s\n' ${lib.escapeShellArgs (keysFor hosts)} | sort) \
                || { echo "Recipients differ: ${path}. Run nix flake .#sops-updatekeys to update recipients."; failed=1; }
            ''
          )
          |> lib.concatLines
          |> (checks: "failed=0\n" + checks)
        )
        + ''
          [ "$failed" = 0 ] && touch $out
        ''
      );
    };
}
