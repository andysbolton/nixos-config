{ config, inputs, ... }:
{
  hosts.portable = {
    sharedSecrets = true;
    ssh = { };
  };

  flake.nixosConfigurations.portable = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit inputs; };
    modules = [
      inputs.disko.nixosModules.disko
      config.flake.modules.nixos.home-manager-base
      ./configuration.nix
    ];
  };

  flake.deploy.nodes.portable = {
    hostname = "portable";
    sshUser = inputs.self.nixosConfigurations.portable.config.me.username;
    interactiveSudo = true;
    profiles.system = {
      user = "root";
      path = inputs.deploy-rs.lib.x86_64-linux.activate.nixos config.flake.nixosConfigurations.portable;
    };
  };
}
