{ config, lib, ... }:
let
  username = config.me.username;
  usernamelong = config.me.usernamelong;
in
{
  options.me = {
    username = lib.mkOption {
      type = lib.types.str;
      description = "My username.";
      readOnly = true;
    };
    usernamelong = lib.mkOption {
      type = lib.types.str;
      description = "My long username.";
      readOnly = true;
    };
  };

  config = {
    me.username = "andy";
    me.usernamelong = "andybolton";

    flake.modules = {
      nixos.me = {
        users.users.${username} = {
          isNormalUser = true;
          extraGroups = [ "wheel" ];
          openssh.authorizedKeys.keyFiles = [
            ../keys/${usernamelong}-ed25519.pub
          ];
          initialHashedPassword = "$y$j9T$cPhQ60emoTpQq2I30.bZR1$uVsrdUShDZItkDZHkX48r297JmlCWmIuIAxRkJqvNM1";
        };

        nix.settings.trusted-users = [ "@wheel" ];
      };

      darwin.me = {
        users.users.${usernamelong} = {
          home = "/Users/${usernamelong}";
        };

        system.primaryUser = usernamelong;
      };
    };
  };
}
