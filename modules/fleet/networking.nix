{ config, lib, ... }:
let
  vlans = {
    management = {
      id = 10;
      tagged = false;
    };
    cluster = {
      id = 20;
    };
    storage = {
      id = 30;
    };
  };

  vlanType = lib.types.submodule (
    { config, ... }:
    let
      idString = toString config.id;
    in
    {
      options = {
        id = lib.mkOption {
          type = lib.types.int;
        };
        tagged = lib.mkOption {
          type = lib.types.bool;
          default = true;
        };
        subnet = lib.mkOption {
          type = lib.types.str;
          default = "${config.prefix}.0/24";
        };
        prefix = lib.mkOption {
          type = lib.types.str;
          default = "10.0.${idString}";
        };
      };
    }
  );

  vlansType = lib.types.submodule {
    options = lib.genAttrs (lib.attrNames vlans) (_: lib.mkOption { type = vlanType; });
  };

  options = {
    vlans = lib.mkOption {
      type = vlansType;
      readOnly = true;
      description = "VLAN configurations.";
    };
    taggedVlans = lib.mkOption {
      type = lib.types.attrsOf vlanType;
      readOnly = true;
      description = "Tagged VLAN configurations.";
    };
  };
in
{
  options.fleet.networking = options;

  config.fleet.networking = {
    vlans = vlans;
    taggedVlans = lib.filterAttrs (_: vlan: vlan.tagged) config.fleet.networking.vlans;
  };

  config.flake.modules.nixos.fleet = {
    options.fleet.networking = options;

    config.fleet.networking = config.fleet.networking;
  };
}
