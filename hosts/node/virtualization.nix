{ lib, config, ... }:
{
  virtualisation.vmVariant = {
    networking.usePredictableInterfaceNames = lib.mkForce true;
    virtualisation = {
      graphics = false;
      qemu.networkingOptions = lib.mkForce [
        "-netdev socket,id=lan,mcast=230.0.0.1:1234,localaddr=127.0.0.1"
        "-device virtio-net-pci,netdev=lan,mac=${config.fleet.device.mac},acpi-index=1"
      ];
    };
  };
}
