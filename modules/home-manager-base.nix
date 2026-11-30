{ config, inputs, ... }:
let
  me = config.me.username;

  shared = {
    home-manager = {
      extraSpecialArgs = { inherit inputs; };
      useGlobalPkgs = true;
      useUserPackages = false;
      sharedModules = [
        inputs.opnix.homeManagerModules.default
        inputs.stylix.homeModules.stylix
      ];
    };
  };
in
{
  flake.modules.nixos.home-manager-base = {
    imports = [
      inputs.home-manager.nixosModules.home-manager
      inputs.optnix.nixosModules.optnix
      inputs.stylix.nixosModules.stylix
      shared
    ];

    home-manager.users.${me} = ../home-manager/linux.nix;
  };

  flake.modules.darwin.home-manager-base =
    { config, ... }:
    {
      imports = [
        inputs.home-manager.darwinModules.home-manager
        inputs.optnix.darwinModules.optnix
        inputs.stylix.darwinModules.stylix
        shared
      ];

      home-manager.users.${config.system.primaryUser} = ../home-manager/darwin.nix;
    };
}
