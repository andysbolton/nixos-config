{
  flake-parts-lib,
  inputs,
  lib,
  ...
}:
{
  options.flake = flake-parts-lib.mkSubmoduleOptions {
    deploy.nodes = lib.mkOption {
      type = lib.types.lazyAttrsOf lib.types.raw;
      default = { };
    };
  };

  config.flake.checks = builtins.mapAttrs (
    system: deployLib: removeAttrs (deployLib.deployChecks inputs.self.deploy) [ "deploy-activate" ]
  ) inputs.deploy-rs.lib;
}
