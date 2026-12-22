{
  config,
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

  config.flake.checks =
    config.systems
    |> lib.flip lib.getAttrs inputs.deploy-rs.lib
    |> builtins.mapAttrs (
      system: deployLib:
      deployLib.deployChecks {
        nodes = lib.filterAttrs (
          _: node: node.profiles.system.path.system == system
        ) inputs.self.deploy.nodes;
      }
    );
}
