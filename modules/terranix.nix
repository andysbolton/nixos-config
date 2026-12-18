{ inputs, ... }:
{
  imports = [ inputs.terranix.flakeModule ];

  perSystem =
    { pkgs, ... }:
    {
      terranix.terranixConfigurations.relay = {
        terraformWrapper.package = pkgs.opentofu;
        workdir = "infra";
        modules = [ ../infra/relay.nix ];
      };
    };
}
