{ inputs, ... }:
{
  flake.modules =
    let
      opnix = { config, ... }: {
        sops.secrets."onepassword/token" = {
          sopsFile = ../secrets.yaml;
          owner = config.me.username;
        };

        home-manager.users.${config.me.username}.programs.onepassword-secrets.tokenFile =
          "${config.sops.secrets."onepassword/token".path}";
      };
    in
    {
      nixos.opnix = opnix;

      darwin.opnix = opnix;

      homeManager.opnix = {
        imports = [ inputs.opnix.homeManagerModules.default ];

        programs.onepassword-secrets = {
          enable = true;
          service.enable = true;
        };
      };
    };
}
