{ config, lib, ... }:
let
  fleetNetworks = import ./_networks.nix { inherit lib; };

  deviceModule =
    { name, config, ... }:
    {
      options = {
        name = lib.mkOption {
          type = lib.types.str;
          default = name;
        };
        mac = lib.mkOption { type = lib.types.str; };
        type = lib.mkOption { type = lib.types.str; };
        host = lib.mkOption { type = lib.types.ints.between 1 fleetNetworks.maxHost; };
        addresses = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default =
            fleetNetworks.all |> lib.mapAttrs (_: { subnet, ... }: (subnet.nthHost config.host).address);
        };
      };
    };

  deviceType = lib.types.submodule deviceModule;

  deviceOfType =
    type:
    lib.types.submodule [
      deviceModule
      { type = type; }
    ];

  options = {
    router = lib.mkOption {
      type = deviceOfType "router";
      readOnly = true;
    };
    switch = lib.mkOption {
      type = deviceOfType "switch";
      readOnly = true;
    };
    nodes = lib.mkOption {
      type = lib.types.attrsOf (deviceOfType "node");
      readOnly = true;
    };
    devices = lib.mkOption {
      type = lib.types.attrsOf deviceType;
      readOnly = true;
      description = "All devices in my homelab.";
    };
    devicesByAddress = lib.mkOption {
      default =
        config.fleet.nodes // { inherit (config.fleet) router; }
        |> lib.mapAttrs' (name: device: lib.nameValuePair device.addresses.management device);
      readOnly = true;
      description = "Devices by address.";
    };
  };
in
{
  options.fleet = options;

  config = {
    fleet = {
      router = {
        mac = "00:a0:c9:a1:1e:5c";
        host = 1;
      };
      switch = {
        mac = "e0:d3:62:56:01:40";
        host = 100;
      };
      nodes = {
        node1 = {
          mac = "e8:6a:64:ef:2c:8b";
          host = 101;
        };
        node2 = {
          mac = "e8:6a:64:ff:ee:f8";
          host = 102;
        };
        node3 = {
          mac = "98:fa:9b:00:29:c6";
          host = 103;
        };
      };
      devices = {
        router = config.fleet.router;
        switch = config.fleet.switch;
      }
      // config.fleet.nodes;
    };

    flake.modules.nixos.fleet = { pkgs, ... }: {
      options.fleet = options // {
        device = lib.mkOption {
          type = deviceType;
          readOnly = true;
          description = "The current device.";
        };
      };

      config = {
        fleet = {
          inherit (config.fleet)
            router
            switch
            nodes
            devices
            ;
        };
        time.timeZone = "America/New_York";

        networking.firewall.allowedTCPPorts = [ 2022 ];

        environment.systemPackages = with pkgs; [
          arp-scan
          dig
          ethtool
          nmap
          tcpdump
        ];
      };
    };
  };
}
