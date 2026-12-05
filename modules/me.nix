{ lib, ... }:
{
  flake.modules =
    let
      option = lib.mkOption {
        type = lib.types.str;
        description = "My username.";
        default = "andy";
      };
    in
    {
      nixos.me = { config, ... }: {
        options.me.username = option;

        config =
          let
            username = config.me.username;
          in
          {
            users.users.${username} = {
              isNormalUser = true;
              extraGroups = [ "wheel" ];
              openssh.authorizedKeys.keyFiles = [
                ../keys/${username}-ed25519.pub
              ];
              initialHashedPassword = "$y$j9T$cPhQ60emoTpQq2I30.bZR1$uVsrdUShDZItkDZHkX48r297JmlCWmIuIAxRkJqvNM1";
            };

            nix.settings.trusted-users = [ "@wheel" ];
          };
      };

      darwin.me =
        { config, ... }:
        let
          username = config.me.username;
        in
        {
          options.me.username = option;

          config = {
            users.users.${username} = {
              home = "/Users/${username}";
            };

            system.primaryUser = username;
          };
        };
    };
}
