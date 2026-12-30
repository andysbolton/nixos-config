{ lib, ... }:
with lib.types;
{
  options.hosts = lib.mkOption {
    type = attrsOf (submodule {
      options = {
        sharedSecrets = lib.mkOption {
          type = bool;
          default = false;
        };
        ssh = lib.mkOption {
          type = nullOr (submodule {
            options = {
              user = lib.mkOption {
                type = nullOr str;
                default = null;
              };
              lemonade = lib.mkOption {
                type = bool;
                default = false;
              };
            };
          });
          default = null;
        };
      };
    });
    description = "Flake-level host data.";
  };
}
