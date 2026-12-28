{
  lib,
  pkgs,
  config,
  ...
}:
{
  options.modules.monitoring = {
    enable = lib.mkEnableOption "local Prometheus + Grafana stack for hardware sensor history.";
  };

  config = lib.mkIf config.modules.monitoring.enable {
    services.prometheus =
      let
        exporters = config.services.prometheus.exporters;
      in
      {
        enable = true;
        listenAddress = "127.0.0.1";
        retentionTime = "90d";
        globalConfig.scrape_interval = "1m";

        exporters.node = {
          enable = true;
          enabledCollectors = [ "hwmon" ];
          listenAddress = "127.0.0.1";
        };

        exporters.systemd = {
          enable = true;
          listenAddress = "127.0.0.1";
          extraFlags = [ "--systemd.collector.enable-ip-accounting" ];
        };

        exporters.smartctl = {
          enable = true;
          listenAddress = "127.0.0.1";
        };

        exporters.nvidia-gpu = {
          enable = true;
          listenAddress = "127.0.0.1";
        };
        scrapeConfigs = [
          {
            job_name = "node";
            static_configs = [
              { targets = [ "127.0.0.1:${toString exporters.node.port}" ]; }
            ];
          }
          {
            job_name = "systemd";
            static_configs = [
              { targets = [ "127.0.0.1:${toString exporters.systemd.port}" ]; }
            ];
          }
          {
            job_name = "smartctl";
            static_configs = [
              { targets = [ "127.0.0.1:${toString exporters.smartctl.port}" ]; }
            ];
          }
          {
            job_name = "nvidia-gpu";
            static_configs = [
              { targets = [ "127.0.0.1:${toString exporters.nvidia-gpu.port}" ]; }
            ];
          }
        ];
      };

    systemd.services.grafana.preStart = lib.mkAfter ''
      secret_key="${config.services.grafana.dataDir}/secret_key"
      [ -f "$secret_key" ] || ${pkgs.openssl}/bin/openssl rand -hex 32 > "$secret_key"
      chmod 0600 "$secret_key"
    '';

    services.grafana = {
      enable = true;
      settings.server = {
        http_addr = "0.0.0.0";
        http_port = 3000;
      };
      settings.security.secret_key = "$__file{${config.services.grafana.dataDir}/secret_key}";
      provision = {
        enable = true;
        datasources.settings.datasources = [
          {
            name = "Prometheus";
            type = "prometheus";
            url = "http://127.0.0.1:${toString config.services.prometheus.port}";
            isDefault = true;
            jsonData.timeInterval = config.services.prometheus.globalConfig.scrape_interval;
          }
        ];
        dashboards.settings.providers = [
          {
            name = "nix";
            options.path = ./grafana;
          }
        ];
      };
    };
  };
}
