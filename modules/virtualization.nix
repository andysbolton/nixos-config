{
  flake.modules.nixos.virtualization = { config, lib, ... }: {
    virtualisation.vmVariant = {
      virtualisation = {
        memorySize = 1024 * 8;
        cores = 6;
      };
      users.users.${config.me.username} = {
        initialHashedPassword = lib.mkForce null;
        initialPassword = "vm";
      };
    };
  };
}
