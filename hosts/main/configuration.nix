{
  config,
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ../../modules/_claude-mem-sync
    ../../modules/_desktop.nix
    ../../modules/_monitoring
    ../../modules/_nvidia4070.nix
    ../../modules/_optnix.nix
    ../../modules/_recyclarr.nix
    ../../modules/_steam.nix
    ../../modules/_tailnet-bridge.nix
    ../../modules/_theme.nix
    ../../modules/_torrenting.nix
    ../../modules/_uplink-shaping.nix
    ../../modules/_vpn.nix
    inputs.self.modules.nixos.arrs
    inputs.self.modules.nixos.filebrowser-quantum
    inputs.self.modules.nixos.meshcentral
    inputs.self.modules.nixos.opnix
    inputs.self.modules.nixos.proxy
    inputs.self.modules.nixos.pxe
    inputs.self.modules.nixos.sops
    inputs.self.modules.nixos.wireguard
  ];

  boot = {
    kernelPackages = pkgs.linuxPackages_6_18;
    kernelModules = [ "nct6687" ];
    kernelParams = [ "acpi_enforce_resources=lax" ];
    kernel.sysctl = {
      "net.core.default_qdisc" = "fq";
      "net.ipv4.conf.all.arp_announce" = 2;
      "net.ipv4.conf.all.arp_ignore" = 1;
      "net.ipv4.ip_nonlocal_bind" = 1;
      "net.ipv4.tcp_congestion_control" = "bbr";
    };
  };

  networking = {
    hostName = "main";
    nftables.enable = true;
    useNetworkd = true;
    firewall = {
      allowedTCPPorts = [
        32400 # Plex Media Server
      ];
      allowedUDPPorts = [
        4242 # lan-mouse
        32400 # Plex Media Server
      ];
    };
    interfaces.enp12s0.wakeOnLan.enable = true;
  };

  networking.nftables.tables.wg0-no-forward = {
    family = "inet";
    content = ''
      chain forward {
        type filter hook forward priority filter; policy accept;
        iifname "wg0" drop
      }
    '';
  };

  users.users.andy.extraGroups = [
    "docker"
    "uinput" # virtual mouse/keyboard
    "wheel"
  ];

  sops = {
    withTerraform = true;
    secrets."proton-vpn.conf" = { };
    secrets.radarr_api_key = { };
    secrets.sonarr_api_key = { };
  };

  environment.systemPackages = with pkgs; [
    # TODO: move or remove this.
    (retroarch.withCores (
      cores: with cores; [
        genesis-plus-gx
        snes9x
      ]
    ))
  ];

  modules.arrs = {
    bazarr.enable = true;
    prowlarr = {
      enable = true;
      addUserToMediaGroup = false;
    };
    radarr.enable = true;
    sonarr.enable = true;
  };

  modules.recyclarr.enable = true;

  modules.monitoring.enable = true;

  modules.claude-mem-sync = {
    enable = true;
    userId = "andy";
  };

  modules.uplinkShaping = {
    enable = false;
    interface = "enp12s0";
    bandwidth = "34mbit"; # ~92% of measured 36.9 Mb/s upload at paren'ts house.
  };

  modules.vpn = {
    enable = true;
    dns = "10.2.0.1";
    ip = "10.2.0.2/32";
    netns = "vpn";
    fwmark = 1; # Bulk tin in uplink shaping
    wgConfPath = config.sops.secrets."proton-vpn.conf".path;
  };

  # Disabled for now due to the cursed Oct. 7th and Oct. 18th cycle that created an orphaned graphical-session.target.

  # services.sunshine = {
  #   enable = true;
  #   openFirewall = true;
  #   settings = {
  #     capture = "wlr";
  #     encoder = "nvenc";
  #   };
  #   applications.apps = [
  #     {
  #       name = "Desktop";
  #     }
  #     {
  #       name = "Steam Big Picture";
  #       cmd = "${config.programs.steam.package}/bin/steam steam://open/bigpicture";
  #       "auto-detach" = "true";
  #     }
  #   ];
  # };

  services.filebrowser-quantum.addToGroup = [ "andy" ]; # TODO: maybe move to filebrowser module

  services.printing.enable = true;
  # Arkscan/Zebra usually works with standard CUPS drivers,
  # but gutenprint provides extra compatibility if needed.
  services.printing.drivers = [ pkgs.gutenprint ];

  systemd.settings.Manager = {
    ShowStatus = "Yes";
  };

  pxe = {
    enable = true;
    port = 8000;
    firewallInterfaces = [ "enp12s0" ];
    system = inputs.self.nixosConfigurations.netboot.config;
  };

  system.stateVersion = "24.11"; # TODO: change me (jk)
}
