{ lib, ... }:
{
  options.internet = {
    domain = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = "andybolton.sh";
      description = "Public DNS domain.";
    };
    tailnet = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = "tail4b1b78.ts.net";
      description = "Tailscale tailnet name.";
    };
  };
}
