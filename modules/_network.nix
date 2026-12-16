{ lib, ... }:
with lib.types;
let
  vlanType = submodule {
    options.parent = lib.mkOption { type = str; };
  };

  bridgeType = submodule {
    options.ports = lib.mkOption { type = listOf str; };
  };
in
{
  networkModule = { name, config, ... }: {
    options = {
      id = lib.mkOption {
        type = nullOr (ints.between 1 4094);
        default = null;
        description = "VLAN ID of the network.";
        apply =
          id:
          lib.throwIf (
            config.link ? vlan && id == null
          ) "The network '${name}' has a VLAN link, so it must have an id." id;
      };

      subnet = lib.mkOption {
        type = raw;
      };

      host = lib.mkOption {
        type = int;
        description = "Host number of this host on the network.";
      };

      address = lib.mkOption {
        type = str;
        description = "Address of this host on the network.";
        readOnly = true;
        default = config.subnet.nthHost config.host;
      };

      interfaceAddress = lib.mkOption {
        type = str;
        description = "Address of this host on the network, with the prefix length.";
        readOnly = true;
        default = "${config.address}/${toString config.subnet.prefix}";
      };

      link = lib.mkOption {
        type = attrTag {
          port = lib.mkOption { type = str; };
          vlan = lib.mkOption { type = vlanType; };
          bridge = lib.mkOption { type = bridgeType; };
        };
      };

      interface = lib.mkOption {
        type = str;
        readOnly = true;
        default =
          if config.link ? port then
            config.link.port
          else if config.link ? vlan then
            "vl-${name}"
          else
            "br-${name}";
      };
    };
  };
}
