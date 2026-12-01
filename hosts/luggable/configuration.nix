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
  ];

  monitors = {
    eDP-1.scale = 1.1;
    HDMI-A-1.rightOf = "eDP-1";
  };

  # # i915 taking over the framebuffer resets the console font, so set the font after it loads.
  # boot.initrd.kernelModules = [ "i915" ];
  # boot.initrd.systemd.services.systemd-vconsole-setup.after = [ "systemd-modules-load.service" ];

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
      # whisper
      {
        ssid = "Hammy 5 GHz";
        pskRaw = "ext:psk_parents";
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

  # hardware.graphics = {
  #   enable = true;
  #   extraPackages = with pkgs; [ intel-media-driver ];
  # };

  sops = {
    defaultSopsFile = ../../secrets/luggable.yaml;
    defaultSopsFormat = "yaml";
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    gnupg.sshKeyPaths = [ ];
    secrets."wireless.conf" = {
      owner = "wpa_supplicant";
      group = "wpa_supplicant";
      mode = "0440";
    };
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

  networking = {
    hostName = "luggable";
  };

  system.stateVersion = "26.05";
}
