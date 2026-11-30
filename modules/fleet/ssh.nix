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

  flake.modules.homeManager.fleet-ssh = {
    programs.ssh.settings = lib.mapAttrs (
      name: device:
      let
        isRouter = device.type == "router";
      in
      {
        hostname = if isRouter then "${name}.tail4b1b78.ts.net" else device.ip;
        proxyjump = if isRouter then "none" else "router";
      }
    ) config.fleet.devices;
  };
}
