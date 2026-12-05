{ config, lib, ... }:
let
  knownHosts = {
    fleet-ca = {
      certAuthority = true;
      hostNames = [
        "10.0.10.*"
        "*.home.arpa"
      ]
      ++ lib.attrNames config.fleet.devices
      ++ lib.mapAttrsToList (name: _: "${name}.${config.remoteAccess.tailnet}") config.fleet.devices;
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
      devices = config.fleet.devices;
      routerName = lib.head (lib.attrNames (lib.filterAttrs (_: d: d.type == "router") devices));
    in
    {
      programs.ssh.settings = lib.mapAttrs (
        name: device:
        if device.type == "router" then
          { hostname = "${name}.${config.remoteAccess.tailnet}"; }
        else
          {
            hostname = device.ip;
            proxyjump = routerName;
          }
          // lib.optionalAttrs (device.type == "switch") {
            user = "admin";
            identityfile = "~/.ssh/id_rsa";
            pubkeyacceptedalgorithms = "ssh-rsa";
          }
      ) devices;
    };
}
