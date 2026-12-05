{
  config,
  pkgs,
  inputs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ../../modules/_theme.nix
    ../../modules/_optnix.nix
    ../../modules/_desktop.nix
    ../../modules/_nvidia4070.nix
    ../../modules/_arrs.nix
    ../../modules/_recyclarr.nix
    ../../modules/_tailnet-bridge.nix
    ../../modules/_torrenting.nix
    ../../modules/_steam.nix
    ../../modules/_vpn.nix
    ../../modules/_wireless.nix
    ../../modules/_monitoring
    ../../modules/_uplink-shaping.nix
    inputs.sops-nix.nixosModules.sops
    inputs.self.modules.nixos.dyndns
    # inputs.wayland-pipewire-idle-inhibit.nixosModules.default
  ];

  boot.kernelPackages = pkgs.linuxPackages_zen;
  boot.extraModulePackages = [
    # This kernel's <linux/string.h> dropped strncpy() entirely (replaced by
    # strscpy()); upstream still calls strncpy(), so swap it for the
    # drop-in-safe replacement.
    (pkgs.linuxPackages_zen.nct6687d.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        sed -i 's/strncpy(valcp, val, 16);/strscpy(valcp, val, 16);/' nct6687.c
      '';
    }))
  ];
  boot.kernelModules = [ "nct6687" ];
  boot.kernelParams = [ "acpi_enforce_resources=lax" ];
  boot.kernel.sysctl = {
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.ipv4.conf.all.arp_ignore" = 1;
    "net.ipv4.conf.all.arp_announce" = 2;
  };

  networking.hostName = "main";
  networking.interfaces.enp12s0.wakeOnLan.enable = true;
  networking.dhcpcd.extraConfig = "clientid";

  modules.wireless = {
    enable = true;
    secretsFile = config.sops.secrets."wireless.conf".path;
    networks = [
      {
        ssid = "Hammy 5 GHz";
        pskRaw = "ext:psk_parents";
      }
    ];
  };

  users.users.andy.extraGroups = [
    "docker"
    "uinput" # virtual mouse/keyboard
    "wheel"
    "wpa_supplicant"
  ];

  sops = {
    defaultSopsFile = ../../secrets/main.yaml;
    defaultSopsFormat = "yaml";
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    secrets."wireless.conf" = {
      owner = "wpa_supplicant";
      group = "wpa_supplicant";
      mode = "0440";
    };
    secrets."proton-vpn.conf" = { };
    secrets."radarr_api_key" = { };
    secrets."sonarr_api_key" = { };
    secrets."cloudfare_api_key" = { };
  };

  networking.firewall.allowedUDPPorts = [
    4242 # lan-mouse
    32400 # Plex Media Server
  ];
  networking.firewall.allowedTCPPorts = [
    4433
    32400 # Plex Media Server
  ];

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 32400 ]; # Plex Media Server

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

  modules.uplinkShaping = {
    enable = true;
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

  services.filebrowser = {
    enable = true;
    settings = {
      port = 8782;
    };
    root = "/mnt/Media/Music/sufifi";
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

  services.printing.enable = true;
  # Arkscan/Zebra usually works with standard CUPS drivers,
  # but gutenprint provides extra compatibility if needed.
  services.printing.drivers = [ pkgs.gutenprint ];

  systemd.settings.Manager = {
    ShowStatus = "Yes";
  };

  # services.wayland-pipewire-idle-inhibit = {
  #   enable = true;
  #   systemdTarget = "river-session.target";
  #   settings = {
  #     verbosity = "INFO";
  #     media_minimum_duration = 10;
  #     idle_inhibitor = "wayland";
  #     sink_whitelist = [ ];
  #     node_blacklist = [ ];
  #   };
  # };

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "24.11"; # Did you read the comment?
}
