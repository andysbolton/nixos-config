{
  ...
}:
{
  imports = [
    ./disko.nix
    # ./hardware-configuration.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux"; # remove after hardware-config.nix exists

  router = {
    wan.port = "eno1";
  };

  zramSwap.enable = true;

  system.stateVersion = "26.05";
}
