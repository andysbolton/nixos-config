{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.modules.claude-mem-sync;
  user = "claude-mem-sync";
  bun = pkgs.unstable.bun;
  stubUrl = path: "http://127.0.0.1:${toString cfg.stubPort}/${path}";

  # Keep in step with the claude-mem version the clients run; the hub checks protocol versions.
  # On a bump, update both hashes below.
  version = "15.2.0";

  src = pkgs.fetchFromGitHub {
    owner = "thedotmack";
    repo = "claude-mem";
    tag = "v${version}";
    sparseCheckout = [ "services/sync-api" ];
    hash = "sha256-9lEMXhtrL8T9VpJzYUoeFnDLrOm+5iF0evsUaB7sPTg=";
  };

  nodeModules = pkgs.stdenvNoCC.mkDerivation {
    pname = "claude-mem-sync-api-node-modules";
    inherit version;
    src = "${src}/services/sync-api";
    nativeBuildInputs = [ bun ];
    dontConfigure = true;
    dontFixup = true;
    impureEnvVars = lib.fetchers.proxyImpureEnvVars;
    buildPhase = ''
      export HOME=$TMPDIR
      bun install --frozen-lockfile --production --ignore-scripts --no-progress
    '';
    installPhase = ''
      mkdir -p $out
      cp -r node_modules $out/
    '';
    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = "sha256-BKUnR33VERxMsTonm8PaWr4hgXPn6qNKpEFhpvwwy0c=";
  };

  hub = pkgs.runCommand "claude-mem-sync-api-${version}" { } ''
    mkdir -p $out
    cp -r ${src}/services/sync-api/{package.json,src} $out/
    ln -s ${nodeModules}/node_modules $out/node_modules
  '';

  commonServiceConfig = {
    User = user;
    Group = user;
    Restart = "on-failure";
    EnvironmentFile = config.sops.secrets."claude-mem-sync/env".path;
    NoNewPrivileges = true;
    PrivateTmp = true;
    ProtectSystem = "strict";
    ProtectHome = true;
  };
in
{
  options.modules.claude-mem-sync = {
    enable = lib.mkEnableOption "self-hosted claude-mem sync hub";
    port = lib.mkOption {
      type = lib.types.port;
      default = 8787;
      description = "Hub port. Not opened in the firewall; reach it over a trusted interface such as tailscale0.";
    };
    stubPort = lib.mkOption {
      type = lib.types.port;
      default = 8791;
    };
    userId = lib.mkOption {
      type = lib.types.str;
      description = "Sync user id the clients send as CLAUDE_MEM_CLOUD_SYNC_USER_ID.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Env file with SYNC_TOKEN (the clients' CLAUDE_MEM_CLOUD_SYNC_TOKEN) and CMEM_INTERNAL_PROJECTOR_SECRET.
    sops.secrets."claude-mem-sync/env" = { };

    users.users.${user} = {
      isSystemUser = true;
      group = user;
    };
    users.groups.${user} = { };

    services.postgresql = {
      enable = true;
      ensureDatabases = [ user ];
      ensureUsers = [
        {
          name = user;
          ensureDBOwnership = true;
        }
      ];
    };

    systemd.services.claude-mem-sync-stub = {
      description = "claude-mem sync token verifier and projector stub";
      wantedBy = [ "multi-user.target" ];
      environment = {
        SYNC_USER_ID = cfg.userId;
        STUB_PORT = toString cfg.stubPort;
      };
      serviceConfig = commonServiceConfig // {
        ExecStart = "${lib.getExe bun} run ${./stub.ts}";
      };
    };

    systemd.services.claude-mem-sync-hub = {
      description = "claude-mem sync hub";
      wantedBy = [ "multi-user.target" ];
      after = [
        "postgresql.service"
        "claude-mem-sync-stub.service"
      ];
      requires = [
        "postgresql.service"
        "claude-mem-sync-stub.service"
      ];
      environment = {
        # postgres.js ignores ?host=; with no host in the URL it falls back to PGHOST.
        DATABASE_URL = "postgres:///${user}";
        PGHOST = "/run/postgresql";
        TOKEN_VERIFY_URL = stubUrl "verify";
        INTERNAL_PROJECTOR_URL = stubUrl "project";
        AUTH_CACHE_TTL_SECONDS = "900";
        HOST = "0.0.0.0";
        PORT = toString cfg.port;
      };
      serviceConfig = commonServiceConfig // {
        WorkingDirectory = hub;
        ExecStart = "${lib.getExe bun} run ${hub}/src/index.ts";
      };
    };
  };
}
