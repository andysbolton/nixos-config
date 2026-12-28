{
  inputs,
  lib,
  modulesPath,
  ...
}:
{
  imports = [
    "${modulesPath}/installer/netboot/netboot-minimal.nix"
  ];

  users.users.root.openssh.authorizedKeys.keyFiles = [ ../../keys/andy-ed25519.pub ];

  nixpkgs.hostPlatform = "x86_64-linux";

  boot.supportedFilesystems.zfs = lib.mkForce false;

  system.stateVersion = "26.05";
}
