{ config, inputs, ... }:
{
  hosts.work = {
    sharedSecrets = true;
    ssh = {
      user = "andybolton";
      lemonade = true;
    };
  };

  flake.darwinConfigurations.work = inputs.nix-darwin.lib.darwinSystem {
    specialArgs = { inherit inputs; };
    modules = [
      config.flake.modules.darwin.home-manager-base
      inputs.nix-homebrew.darwinModules.nix-homebrew
      {
        nix-homebrew = {
          enable = true;
          enableRosetta = false;
          user = "andybolton";
        };
      }
      ./configuration.nix
    ];
  };

  flake.deploy.nodes.work = {
    hostname = "work";
    sshUser = inputs.self.darwinConfigurations.work.config.me.username;
    interactiveSudo = true;
    remoteBuild = true;
    # deploy-rs de-activates confirmed darwin deploys and can't re-activate them.
    magicRollback = false;
    profiles.system = {
      user = "root";
      path = inputs.deploy-rs.lib.aarch64-darwin.activate.darwin config.flake.darwinConfigurations.work;
    };
  };
}
