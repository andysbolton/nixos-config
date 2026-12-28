{ config, inputs, ... }:
{
  flake.nixosConfigurations.home-gw = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ./configuration.nix
      config.flake.modules.nixos.base
      config.flake.modules.nixos.router
      config.flake.modules.nixos.sops
      inputs.disko.nixosModules.disko
    ];
  };
}
