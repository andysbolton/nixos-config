{
  config,
  pkgs,
  lib,
  ...
}:
let
  netns = config.modules.vpn.netns;
  qbittorrentWebuiPort = 4292;
  qbittorrentExporterPort = 8090;
  downloadPath = "/mnt/media/Seeding";
  qbitManageConfig =
    pkgs.writeText "qbit-manage.yml"
      # yaml
      ''
        commands:
          dry_run: False
          tag_update: True
          tag_nohardlinks: True
          skip_qb_version_check: True
          share_limits: True

        qbt:
          host: "localhost:${toString qbittorrentWebuiPort}"
          user: !ENV QBIT_USER
          pass: !ENV QBIT_PASS

        cat:
          radarr: "${downloadPath}"
          sonarr: "${downloadPath}"
          Uncategorized: "${downloadPath}"

        directory:
          root_dir: "${downloadPath}"

        nohardlinks:
          radarr:
          sonarr:
          Uncategorized:

        recyclebin:
          enabled: False

        tracker:
          empirehost.me|stackoverflow.tech|bgp.technology:
            tag: src:IPTorrents
          cinemageddon:
            tag: src:Cinemageddon
          other:
            tag: src:public

        share_limits:
          public:
            priority: 1
            include_any_tags:
              - src:public
            max_ratio: 1.0
            cleanup: True
            max_seeding_time: 180d
      '';
in
{
  environment.systemPackages = [ pkgs.qbit-manage ];

  sops.secrets."qbit-manage/.env" = { };

  systemd.services.qbit-manage = {
    after = [ "qbittorrent.service" ];
    serviceConfig = {
      Type = "oneshot";
      DynamicUser = true;
      StateDirectory = "qbit-manage";
      EnvironmentFile = config.sops.secrets."qbit-manage/.env".path;
      # qbit_manage rewrites its config and writes logs next to it.
      ExecStartPre = "${pkgs.coreutils}/bin/install -m600 ${qbitManageConfig} %S/qbit-manage/config.yml";
      ExecStart = "${pkgs.qbit-manage}/bin/qbit-manage -cd %S/qbit-manage -r --web-server=False";
    };
  };

  systemd.timers.qbit-manage = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "hourly";
      Persistent = true;
    };
  };

  users = {
    groups = {
      media = { };
      unpackerr = { };
    };
    users = {
      andy.extraGroups = [ "media" ];
      plex.extraGroups = [ "media" ];
      qbittorrent.extraGroups = [ "media" ];
      unpackerr = {
        extraGroups = [ "media" ];
        group = "unpackerr";
        isSystemUser = true;
      };
    };
  };

  services.qbittorrent = {
    enable = true;
    webuiPort = qbittorrentWebuiPort;
    serverConfig = {
      LegalNotice.Accepted = true;

      BitTorrent.Session = {
        QueueingSystemEnabled = true;
        MaxActiveDownloads = 10;
        MaxActiveUploads = -1;
        MaxActiveTorrents = -1;
        MaxUploads = 20;
        IgnoreSlowTorrentsForQueueing = true;
        IncludeOverheadLimits = false;
        SlowTorrentsDownloadRate = 10; # KiB/s = 0.08192 Mbps
        SlowTorrentsUploadRate = 10; # KiB/s = 0.08192 Mbps
        SlowTorrentsInactivityTimer = 60;
        DefaultSavePath = downloadPath;
        GlobalDLSpeedLimit = 73242; # KiB/s = 600 Mbps
        GlobalUPSpeedLimit = 24416; # KiB/s = 200 Mbps
        ShareLimitAction = "Stop";
      };

      Network.PortForwarding.Enabled = false;

      Preferences = {
        WebUI = {
          Username = "admin";
          Password_PBKDF2 = "@ByteArray(vLgY97a9ORuU9WjrDlDf0g==:Vu9xMEOIxpDYZ5f/yGb9Q1O0DmGDBmAOFlbMVzynHkiiWqE+uC2IbBOyo8x66JH0CglfLNrrg9+vDedTMmVV6w==)";
        };

        General.Locale = "en";

        Connection = {
          UPnP = false;
          RandomPort = false;
          Interface = "wg0";
          PortRangeMin = "";
          PortRangeMax = "";
        };
      };
    };
  };

  systemd.services.qbittorrent = {
    after = [
      "netns@${netns}.service"
      "wg-proton.service"
      "proton-port-forwarding.service"
    ];
    wants = [
      "netns@${netns}.service"
      "wg-proton.service"
      "proton-port-forwarding.service"
    ];
    bindsTo = [
      "netns@${netns}.service"
      "wg-proton.service"
    ];
    partOf = [
      "netns@${netns}.service"
      "wg-proton.service"
    ];
    serviceConfig =
      let
        injectForwardedPort =
          pkgs.writers.writeBash "inject-forwarded-port"
            {
              makeWrapperArgs = [
                "--prefix"
                "PATH"
                ":"
                "${lib.makeBinPath [ pkgs.busybox ]}"
              ];
            }
            ''
              port=$(cat /run/proton-forwarded-port)
              echo "Editing /var/lib/qBittorrent/qBittorrent/config/qBittorrent.conf with forwarded port."
              sed -E -i \
                -e "s/Session\\\Port=[0-9]*/Session\\\Port=$port/" \
                -e "s/PortRangeMax=[0-9]*/PortRangeMax=$port/" \
                -e "s/PortRangeMin=[0-9]*/PortRangeMin=$port/" \
                /var/lib/qBittorrent/qBittorrent/config/qBittorrent.conf
            '';
      in
      {
        User = "qbittorrent";
        Group = lib.mkForce "media";
        NetworkNamespacePath = "/var/run/netns/${netns}";
        UMask = "0002";
        BindReadOnlyPaths = [ "/etc/netns/${netns}/resolv.conf:/etc/resolv.conf:norbind" ];
        ExecStartPre = lib.mkIf config.modules.vpn.enable (
          lib.mkAfter [
            "${injectForwardedPort}"
          ]
        );
      };
  };

  services.plex.enable = true;
  systemd.services.plex = {
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      IPAccounting = true;
      # Plex EAE Service ignores the stop signal and would hold the unit until the stop timeout.
      KillMode = "mixed";
    };
  };

  services.tautulli.enable = true;

  systemd.services.unpackerr = {
    description = "unpackerr service";
    bindsTo = [ "wg-proton.service" ];
    after = [
      "network-online.target"
      "wg-proton.service"
    ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];

    environment =
      let
        # Global settings
        globalVars = {
          UN_DEBUG = "false";
          UN_LOG_FILE = ""; # Log to stdout for container
          UN_LOG_FILES = "0"; # Disable log rotation (container stdout)
          UN_LOG_FILE_MB = "0";
          UN_START_DELAY = "1m";
          UN_RETRY_DELAY = "5m";
          UN_MAX_RETRIES = "3";
          UN_WEBSERVER_METRICS = "true";
          UN_WEBSERVER_LISTEN_ADDR = "0.0.0.0:1819";
          TZ = "America/Mountain";
        };

        sonarrVars = {
          UN_SONARR_0_URL = "http://localhost:8989/";
          UN_SONARR_0_API_KEY = "filepath:%d/sonarr_api_key";
          UN_SONARR_0_PATHS_0 = downloadPath;
          UN_SONARR_0_PROTOCOLS = "torrent";
        };

        radarrVars = {
          UN_RADARR_0_URL = "http://localhost:7878/";
          UN_RADARR_0_API_KEY = "filepath:%d/radarr_api_key";
          UN_RADARR_0_PATHS_0 = downloadPath;
          UN_RADARR_0_PROTOCOLS = "torrent";
        };
      in
      globalVars // radarrVars // sonarrVars;

    serviceConfig = {
      Type = "simple";
      User = "unpackerr";
      Group = "media";
      TimeoutStopSec = "5min";
      NetworkNamespacePath = "/var/run/netns/${netns}";
      LoadCredential = [
        "radarr_api_key:${config.sops.secrets."radarr_api_key".path}"
        "sonarr_api_key:${config.sops.secrets."sonarr_api_key".path}"
      ];
      ExecStart = "${pkgs.unpackerr}/bin/unpackerr";
    };
  };

  modules.tailnetBridge.bridges.qbittorrent = {
    inherit netns;
    port = qbittorrentWebuiPort;
  };

  systemd.services.qbittorrent-exporter = lib.mkIf config.modules.monitoring.enable {
    after = [ "qbittorrent-bridge.service" ];
    wants = [ "qbittorrent-bridge.service" ];
    wantedBy = [ "multi-user.target" ];
    environment = {
      QBITTORRENT_BASE_URL = "http://127.0.0.1:${toString qbittorrentWebuiPort}";
      QBITTORRENT_COOKIE_NAME = "QBT_SID_${toString qbittorrentWebuiPort}";
      EXPORTER_HOST = "127.0.0.1";
      EXPORTER_PORT = toString qbittorrentExporterPort;
    };
    script = ''
      export QBITTORRENT_USERNAME="$QBIT_USER" QBITTORRENT_PASSWORD="$QBIT_PASS"
      exec ${pkgs.prometheus-qbittorrent-exporter}/bin/qbit-exp -e
    '';
    serviceConfig = {
      DynamicUser = true;
      EnvironmentFile = config.sops.secrets."qbit-manage/.env".path;
      Restart = "on-failure";
    };
  };

  services.prometheus.scrapeConfigs = lib.mkIf config.modules.monitoring.enable [
    {
      job_name = "qbittorrent";
      static_configs = [ { targets = [ "127.0.0.1:${toString qbittorrentExporterPort}" ]; } ];
    }
  ];

  systemd.services."proton-port-forwarding" = lib.mkIf config.modules.vpn.enable {
    description = "Acquire incoming port from protonvpn natpmp and update qBittorrent.";
    after = [ "wg-proton.service" ];
    bindsTo = [ "wg-proton.service" ];
    partOf = [ "qbittorrent.service" ];
    serviceConfig = {
      NetworkNamespacePath = "/var/run/netns/${config.modules.vpn.netns}";
      User = "root";
      ExecStartPre = pkgs.writers.writeBash "aquire-and-set-port" ''
        port=$(
          (${pkgs.libnatpmp}/bin/natpmpc -a 1 0 udp 60 -g ${config.modules.vpn.dns} && ${pkgs.libnatpmp}/bin/natpmpc -a 1 0 tcp 60 -g ${config.modules.vpn.dns}) |
            ${pkgs.busybox}/bin/grep -E "^Mapped public port ([0-9]+).*" |
            ${pkgs.busybox}/bin/sed -E "s/^[^0-9]*([0-9]+).+/\1/" |
            ${pkgs.busybox}/bin/uniq
        )
        ${pkgs.busybox}/bin/echo "Acquired port $port, writing to /run/proton-forwarded-port."
        echo $port > /run/proton-forwarded-port
      '';
      ExecStart = pkgs.writers.writeBash "keep-port-open" ''
        ${pkgs.busybox}/bin/echo "Starting port loop."
        while true; do
          (${pkgs.libnatpmp}/bin/natpmpc -a 1 0 udp 60 -g ${config.modules.vpn.dns} && ${pkgs.libnatpmp}/bin/natpmpc -a 1 0 tcp 60 -g ${config.modules.vpn.dns}) > /dev/null
          ${pkgs.busybox}/bin/sleep 45
        done
      '';
      Type = "simple";
      Restart = "on-failure";
    };
  };
}
