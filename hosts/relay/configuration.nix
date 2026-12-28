{
  inputs,
  lib,
  modulesPath,
  ...
}:
let
  exposed = inputs.self.lib.data "exposed";
in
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
      internalInterfaces = [ "wg0" ];
      forwardPorts =
        exposed.direct
        |> lib.mapAttrsToList (
          _: { port, ... }: {
            sourcePort = port;
            destination = "10.1.1.2:${toString port}"; # TODO: IP in config (_peers.nix as of writing)
            proto = "tcp";
          }
        );
    };
  };

  boot.loader.limine = {
    biosDevice = "/dev/vda";
    efiSupport = false;
  };

  boot.loader.efi.canTouchEfiVariables = lib.mkForce false;

  system.stateVersion = "26.05";
}
