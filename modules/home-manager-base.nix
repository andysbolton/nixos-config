{ inputs, ... }:
let
  shared = {
    home-manager = {
      extraSpecialArgs = { inherit inputs; };
      useGlobalPkgs = true;
      useUserPackages = true;
      sharedModules = [
        inputs.stylix.homeModules.stylix
      ];
    };
  };
in
{
  flake.modules.nixos.home-manager-base = { config, ... }: {
    imports = [
      inputs.home-manager.nixosModules.home-manager
      inputs.optnix.nixosModules.optnix
      inputs.stylix.nixosModules.stylix
      shared
    ];

    home-manager.users.${config.me.username} = ../home-manager/linux.nix;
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

      home-manager.users.${config.me.username} = ../home-manager/darwin.nix;
    };
}
