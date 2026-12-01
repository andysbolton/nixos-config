{
  config,
  lib,
  ...
}:
let
  fleet = config.fleet;
  tailscaleKeyMinter = {
    port = 9945;
    ip = fleet.devices.router.ip;
  };
  devices = fleet.nodes // {
    inherit (fleet) router;
  };
in
{
  flake.modules.nixos = {
    tailscale-key-minter = { pkgs, config, ... }: {
      options.tailscaleKeyMinter.firewallInterfaces = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Interfaces to open firewall ports on.";
      };

      config = {
        networking.firewall.interfaces =
          lib.genAttrs config.tailscaleKeyMinter.firewallInterfaces
            (interface: {
              allowedTCPPorts = [ tailscaleKeyMinter.port ];
            });

        systemd = {
          sockets.tailscale-key-minter = {
            enable = true;
            requiredBy = [ "sockets.target" ];
            socketConfig = {
              FreeBind = true;
              ListenStream = "${tailscaleKeyMinter.ip}:${toString tailscaleKeyMinter.port}";
              Accept = "Yes";
            };
          };

          services."tailscale-key-minter@" = {
            enable = true;
            path = [
              pkgs.jq
              pkgs.curl
            ];
            script = ''
              echo "Received request from $REMOTE_ADDR." >&2

              devices='${
                devices |> lib.mapAttrs' (name: device: lib.nameValuePair device.ip device) |> builtins.toJSON
              }'

              device=$(echo "$devices" | jq -r --arg ip "$REMOTE_ADDR" '.[$ip] // empty')

              if [ -z "$device" ]; then
                echo "Couldn't find device with IP: $REMOTE_ADDR" >&2
                exit 1
              fi

              name=$(echo "$device" | jq -r '.name')
              token=$(curl -s \
                --data-urlencode "client_id@$CREDENTIALS_DIRECTORY/client_id" \
                --data-urlencode "client_secret@$CREDENTIALS_DIRECTORY/client_secret" \
                https://api.tailscale.com/api/v2/oauth/token |
                jq -r ".access_token"
              )

              existing_device_id=$(
                curl -s https://api.tailscale.com/api/v2/tailnet/-/devices \
                --header "Authorization: Bearer $token" |
                  jq -r --arg name "$name" '.devices[] | select(.hostname == $name).nodeId'
              )

              if [ -n "$existing_device_id" ]; then
                  echo "Deleting existing device for $name." >&2
                  curl -s https://api.tailscale.com/api/v2/device/$existing_device_id \
                    -H "Authorization: Bearer $token" \
                    -X DELETE > /dev/null
              fi

              key=$(
                curl -s https://api.tailscale.com/api/v2/tailnet/-/keys \
                  -H "Authorization: Bearer $token" \
                  -H 'Content-Type: application/json' \
                  -d \
                  '{
                    "capabilities": {
                        "devices": {
                          "create": {
                            "reusable": false,
                            "ephemeral": false,
                            "preauthorized": true,
                            "tags": ["tag:fleet"]
                          }
                        }
                      },
                    "expirySeconds": 600
                  }' | jq -r .key
              )

              echo "Key succesfully created for $name." >&2

              echo "$key"
            '';
            serviceConfig = {
              StandardInput = "socket";
              StandardOutput = "socket";
              StandardError = "journal";
              SyslogIdentifier = "tailscale-key-minter";
              LoadCredential = [
                "client_id:/run/secrets/tailscale/oauth/onboarder/id"
                "client_secret:/run/secrets/tailscale/oauth/onboarder/secret"
              ];
            };
          };
        };
      };
    };

    tailscale-enroll = { pkgs, ... }: {
      systemd.services.tailscale-enroll = {
        description = "Enroll tailscale";
        wants = [
          "network-online.target"
          "tailscaled.service"
        ];
        wantedBy = [ "multi-user.target" ];
        after = [
          "network-online.target"
          "tailscaled.service"
        ];
        path = [
          pkgs.jq
          pkgs.netcat-openbsd
          pkgs.tailscale
        ];
        script = ''
          key="$RUNTIME_DIRECTORY/auth_key"

          echo "Requesting tailscale key." >&2

          nc -N "${tailscaleKeyMinter.ip}" "${toString tailscaleKeyMinter.port}" < /dev/null > "$key"

          echo "Received key." >&2

          trap 'rm -rf "$key"' EXIT

          tailscale up --auth-key=file:"$key" --advertise-tags=tag:fleet >&2

          echo "Tailscale restarted." >&2
        '';
        serviceConfig = {
          Type = "oneshot";
          StandardOutput = "journal+console";
          ExecCondition = lib.getExe (
            pkgs.writeShellApplication {
              name = "tailscale-enroll";
              runtimeInputs = [
                pkgs.tailscale
                pkgs.jq
              ];
              text = ''
                ! tailscale status --json |
                  jq -e '.BackendState == "Running" and ((.Self.Tags // []) | index("tag:fleet"))'
              '';
            }
          );
        };
      };
    };
  };
}
