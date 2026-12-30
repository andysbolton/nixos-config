{ config, lib, ... }:
let
  tailnet = config.internet.tailnet;
  knownHosts = {
    fleet-ca = {
      certAuthority = true;
      hostNames = [
        "10.0.10.*"
        "*.home.arpa"
      ]
      ++ lib.attrNames config.fleet.devices
      ++ lib.mapAttrsToList (name: _: "${name}.${tailnet}") config.fleet.devices;
      publicKeyFile = ../../keys/host_ca.pub;
    };
  };
in
{
  flake.modules.nixos.fleet-ssh = {
    programs.ssh.knownHosts = knownHosts;
  };

  flake.modules.darwin.fleet-ssh = {
    programs.ssh.knownHosts = knownHosts;
  };

  flake.modules.homeManager.fleet-ssh =
    let
      fleet = config.fleet;
      router = fleet.router;
    in
    {
      programs.ssh.settings = {
        router.HostName = "${router.name}.${tailnet}";
        switch = {
          HostName = fleet.switch.addresses.management;
          ProxyJump = router.name;
          User = "admin";
          IdentityFile = "~/.ssh/id_rsa";
          PubkeyAcceptedAlgorithms = "ssh-rsa";
        };
      }
      // (
        fleet.nodes
        |> lib.mapAttrs (
          _: device: {
            HostName = device.addresses.management;
            ProxyJump = router.name;
          }
        )
      );
    };
}
