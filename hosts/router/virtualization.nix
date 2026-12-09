{ lib, config, ... }:
{
  virtualisation.vmVariant = {
    networking.usePredictableInterfaceNames = lib.mkForce true;
    virtualisation = {
      graphics = false;
      qemu.networkingOptions = lib.mkForce [
        # WAN: user-mode NAT with internet access → eno1
        ''-netdev user,id=wan,hostfwd=tcp:127.0.0.1:2222-:22,"$QEMU_NET_OPTS"''
        "-device virtio-net-pci,netdev=wan,acpi-index=1"

        # LAN trunk: NIC behind a PCIe root port → enp1s0
        "-device pcie-root-port,id=rp1,chassis=1"
        "-netdev socket,id=lan,mcast=230.0.0.1:1234,localaddr=127.0.0.1"
        "-device virtio-net-pci,netdev=lan,bus=rp1,mac=${config.fleet.device.mac}"
      ];
    };
  };
}
