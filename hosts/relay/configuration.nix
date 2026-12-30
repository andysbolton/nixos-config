{
  lib,
  modulesPath,
  ...
}:
{
  imports = [
    "${modulesPath}/profiles/minimal.nix"
    ./digitalocean.nix
    ./disko.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";

  networking = {
    nftables.enable = true;
    hostName = "relay";
    useNetworkd = true;
    nat = {
      enable = true;
      externalInterface = "ens3";
    };
  };

  boot.loader.limine = {
    biosDevice = "/dev/vda";
    efiSupport = false;
  };

  boot.loader.efi.canTouchEfiVariables = lib.mkForce false;

  system.stateVersion = "26.05";
}
