{ config, lib, ... }:
let
  me = config.me.username;
in
{
  options.me.username = lib.mkOption {
    type = lib.types.str;
    description = "My username.";
  };

  config = {
    me.username = "andy";

    flake.modules.nixos.me = {
      users.users.${me} = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
        openssh.authorizedKeys.keyFiles = [
          ../keys/${me}-ed25519.pub
        ];
        initialHashedPassword = "$y$j9T$cPhQ60emoTpQq2I30.bZR1$uVsrdUShDZItkDZHkX48r297JmlCWmIuIAxRkJqvNM1";
      };

      nix.settings.trusted-users = [ "@wheel" ];
    };
  };

}
