{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  exposed = inputs.self.lib.data "exposed";
in
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ../../modules/_arrs.nix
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
    inputs.self.modules.nixos.filebrowser-quantum
    inputs.self.modules.nixos.opnix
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

  sops.templates."acme/.env".content = ''
    CLOUDFLARE_DNS_API_TOKEN=${config.sops.placeholder."cloudflare/api_token"}
  '';

  security.acme = {
    acceptTerms = true;
    defaults.email = "andy.s.bolton@gmail.com";
    certs =
      exposed.proxied
      |> lib.mapAttrs' (
        service:
        { sub, ... }:
        lib.nameValuePair "${sub}.andybolton.sh" {
          dnsProvider = "cloudflare";
          group = "nginx";
          environmentFile = config.sops.templates."acme/.env".path;
        }
      );
  };

  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;
    virtualHosts =
      (
        exposed.proxied
        |> lib.mapAttrs' (
          service:
          {
            sub,
            port,
            public,
          }:
          let
            url = "${sub}.andybolton.sh";
          in
          (lib.nameValuePair url {
            listenAddresses = [
              "100.69.169.2"
            ]
            ++ lib.optional public "10.1.1.2";
            useACMEHost = url;
            forceSSL = true;
            locations."/" = {
              proxyPass = "http://127.0.0.1:${toString port}";
              proxyWebsockets = true;
            };
          })
        )
      )
      // {
        "_" = {
          default = true;
          rejectSSL = true;
          listenAddresses = [
            "100.69.169.2"
            "10.1.1.2"
          ];
          root = pkgs.writeTextDir "404.html" ''
            <!doctype html>
            <title>404</title>
            <h1>not found :3</h1>
          '';
          extraConfig = ''
            error_page 404 /404.html;
          '';
          locations."/".return = "404";
        };
      };
  };
  users.users.nginx.extraGroups = [ "acme" ];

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

  services.filebrowser-quantum.addToGroup = [ "andy" ];

  services.meshcentral =
    let
      mesh = exposed.proxied.meshcentral;
      meshUrl = "${mesh.sub}.andybolton.sh";
    in
    {
      enable = true;
      settings.settings = {
        cert = meshUrl;
        exactPorts = true;
        mpsAliasHost = "mps.andybolton.sh";
        port = mesh.port;
        redirPort = 0;
        portBind = "127.0.0.1";
        tlsOffload = "127.0.0.1";
      };
      settings.domains."" = {
        allowedOrigin = [
          meshUrl
        ];
        certUrl = "https://${meshUrl}";
        newAccounts = false;
        passwordRequirements.force2factor = true;
      };
    };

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
