{ config, inputs, ... }:
{
  hosts.home-gw.ssh = { };

  flake.nixosConfigurations.home-gw = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ./configuration.nix
      config.flake.modules.nixos.base
      config.flake.modules.nixos.router
      config.flake.modules.nixos.sops
      inputs.disko.nixosModules.disko
    ];
  };

  flake.deploy.nodes.home-gw = {
    hostname = "home-gw";
    sshUser = inputs.self.nixosConfigurations.home-gw.config.me.username;
    interactiveSudo = true;
    profiles.system = {
      user = "root";
      path = inputs.deploy-rs.lib.x86_64-linux.activate.nixos config.flake.nixosConfigurations.home-gw;
    };
  };
}
