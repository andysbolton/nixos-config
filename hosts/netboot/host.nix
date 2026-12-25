{ inputs, ... }:
{
  flake.nixosConfigurations.netboot = inputs.nixpkgs.lib.nixosSystem {
    modules = [ ./base.nix ];
  };

  flake.nixosConfigurations.fleet-netboot = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit inputs; };
    modules = [ ./fleet.nix ];
  };
}
