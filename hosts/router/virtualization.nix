{ lib, ... }:
{
  virtualisation.vmVariant = {
    users.users.andy = {
      initialHashedPassword = lib.mkForce null;
      initialPassword = "vm";
    };

    networking.usePredictableInterfaceNames = lib.mkForce true;
    virtualisation = {
      memorySize = 1024 * 8;
      cores = 6;
      msize = 524288;
      # useNixStoreImage = true;
      qemu.networkingOptions = lib.mkForce [
        # WAN: user-mode NAT with internet access → eno1
        ''-netdev user,id=wan,"$QEMU_NET_OPTS"''
        "-device virtio-net-pci,netdev=wan,acpi-index=1"

        # LAN trunk: NIC behind a PCIe root port → enp1s0
        "-device pcie-root-port,id=rp1,chassis=1"
        "-netdev socket,id=lan,mcast=230.0.0.1:1234"
        "-device virtio-net-pci,netdev=lan,bus=rp1"
      ];
    };
  };
}
