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
    ../../modules/_theme.nix
    ../../modules/_optnix.nix
    ../../modules/_desktop.nix
    ../../modules/_steam.nix
    ../../modules/_vpn.nix
    ../../modules/_wireless.nix
    inputs.sops-nix.nixosModules.sops
    inputs.self.modules.nixos.fleet
    inputs.self.modules.nixos.fleet-ssh
    inputs.self.modules.nixos.host-cert-signer
  ];

  monitors = {
    eDP-1.scale = 1.1;
    HDMI-A-1.rightOf = "eDP-1";
  };

  # i915 taking over the framebuffer resets the console font, so set the font after it loads.
  boot.initrd.kernelModules = [ "i915" ];
  boot.initrd.systemd.services.systemd-vconsole-setup.after = [ "systemd-modules-load.service" ];

  users.users.andy.extraGroups = [
    "wheel"
    "wpa_supplicant"
    "ydotool"
  ];

  programs.ydotool.enable = true;

  modules.wireless = {
    enable = true;
    secretsFile = config.sops.secrets."wireless.conf".path;
    networks = [
      # clay
      {
        ssid = "Fios-Xj7tG";
        pskRaw = "ext:psk_home";
      }
      # miller
      {
        ssid = "Verizon_S9K9SF";
        pskRaw = "ext:psk_sukh";
      }
      {
        ssid = "Verizon_S9K9SF 2GHz";
        pskRaw = "ext:psk_sukh";
      }
      {
        ssid = "Verizon_BL9V92";
        pskRaw = "ext:psk_sukh_ext";
      }
      # whisper
      {
        ssid = "Hammy 5 GHz";
        pskRaw = "ext:psk_parents";
      }
      # hobbs
      {
        ssid = "LDWP_5G";
        pskRaw = "ext:psk_dougie";
      }
      # gl (router)
      {
        ssid = "GL-MT3000-4f3-5G";
        pskRaw = "ext:psk_gl";
      }
      {
        ssid = "Unitedwifi.com";
      }
      {
        ssid = "Amtrak_WiFi";
      }
      {
        ssid = "RIC"; # RVA airport
      }
      {
        ssid = "- DEN Airport Free WiFi";
      }
      {
        ssid = "Fruita5663";
        pskRaw = "ext:psk_wrig";
      }
    ];
  };

  environment.systemPackages = with pkgs; [
    moonlight-qt
    nixos-anywhere
    waypipe
    (writeShellScriptBin "stream-main" ''
      exec ${moonlight-qt}/bin/moonlight stream \
        --video-codec HEVC \
        --video-decoder hardware \
        --fps 60 \
        main "Desktop"
    '')
  ];

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [ intel-media-driver ];
  };

  sops = {
    defaultSopsFile = ../../secrets/portable.yaml;
    defaultSopsFormat = "yaml";
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    gnupg.sshKeyPaths = [ ];
    secrets."wireless.conf" = {
      owner = "wpa_supplicant";
      group = "wpa_supplicant";
      mode = "0440";
    };
    secrets."proton-vpn.conf" = { };
  };

  modules.vpn = {
    enable = true;
    dns = "10.2.0.1";
    ip = "10.2.0.2/32";
    ip6 = "2a07:b944::2:2/128";
    netns = "vpn";
    wgConfPath = config.sops.secrets."proton-vpn.conf".path;
  };

  services.keyd = {
    enable = true;
    keyboards = {
      laptop_keyboard = {
        ids = [ "0001:0001" ];
        settings = {
          main = {
            capslock = "leftcontrol";
            leftcontrol = "capslock";
            sysrq = "leftmeta";
          };
        };
      };
    };
  };

  services.meshcentral = {
    enable = true;
    settings.settings = {
      cert = "portable.tail4b1b78.ts.net";
      mpsAliasHost = "portable.tail4b1b78.ts.net";
      mpsAliasPort = 10000;
    };
  };

  networking = {
    hostName = "portable";
  };

  system.stateVersion = "26.05";
}
