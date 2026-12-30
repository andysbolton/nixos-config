{ config, inputs, ... }:
{
  hosts.main = {
    sharedSecrets = true;
    ssh.lemonade = true;
    wireguard = {
      role = "spoke";
      host = 2;
    };
  };

  flake.nixosConfigurations.main = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {
      inherit inputs;
    };
    modules = [
      inputs.disko.nixosModules.disko
      config.flake.modules.nixos.home-manager-base
      ./configuration.nix
    ];
  };

  flake.deploy.nodes.main = {
    hostname = "main";
    sshUser = inputs.self.nixosConfigurations.luggable.config.me.username;
    interactiveSudo = true;
    remoteBuild = true;
    profiles.system = {
      user = "root";
      path = inputs.deploy-rs.lib.x86_64-linux.activate.nixos config.flake.nixosConfigurations.main;
    };
  };
}
