{ config, inputs, ... }:
{
  hosts.luggable = {
    sharedSecrets = true;
    ssh = { };
  };

  flake.nixosConfigurations.luggable = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit inputs; };
    modules = [
      inputs.disko.nixosModules.disko
      config.flake.modules.nixos.home-manager-base
      ./configuration.nix
    ];
  };

  flake.deploy.nodes.luggable = {
    hostname = "luggable";
    sshUser = inputs.self.nixosConfigurations.luggable.config.me.username;
    interactiveSudo = true;
    profiles.system = {
      user = "root";
      path = inputs.deploy-rs.lib.x86_64-linux.activate.nixos config.flake.nixosConfigurations.luggable;
    };
  };
}
