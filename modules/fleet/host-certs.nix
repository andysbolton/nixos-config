{
  config,
  lib,
  ...
}:
let
  fleet = config.fleet;
  hostCertSigner = {
    port = 9944;
    ip = fleet.devices.router.ip;
  };
  devices = fleet.nodes // {
    router = fleet.router // {
      extraPrincipals = [ "${fleet.router.name}.${config.remoteAccess.tailnet}" ];
    };
  };
  tailnet = config.remoteAccess.tailnet;
in
{
  flake.modules.nixos = {
    host-cert-signer = { pkgs, config, ... }: {
      options.hostCertSigner.firewallInterfaces = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Interfaces to open firewall ports on.";
      };

      config = {
        networking.firewall.interfaces = lib.genAttrs config.hostCertSigner.firewallInterfaces (interface: {
          allowedTCPPorts = [ hostCertSigner.port ];
        });

        systemd = {
          sockets.host-cert-signer = {
            enable = true;
            requiredBy = [ "sockets.target" ];
            socketConfig = {
              FreeBind = true;
              ListenStream = "${hostCertSigner.ip}:${toString hostCertSigner.port}";
              Accept = "Yes";
            };
          };

          services."host-cert-signer@" = {
            enable = true;
            path = [
              pkgs.jq
              pkgs.openssh
            ];
            script = ''
              public_key=$(cat)

              if ! ssh-keygen -l -f - <<< "$public_key" >&2; then
                echo "Public key isn't valid. Was provided: ''${public_key:-(nothing)}" >&2
                exit 1
              fi

              devices='${
                devices |> lib.mapAttrs' (name: device: lib.nameValuePair device.ip device) |> builtins.toJSON
              }'

              device=$(echo "$devices" | jq -r --arg ip "$REMOTE_ADDR" '.[$ip] // empty')

              if [ -z "$device" ]; then
                echo "Couldn't find device with IP: $REMOTE_ADDR" >&2
                exit 1
              fi

              name=$(echo "$device" | jq -r '.name')
              principals=("$REMOTE_ADDR" "$name" "$name.home.arpa" "$name.${tailnet}")
              mapfile -t extraPrincipals < <(echo "$device" | jq -r '.extraPrincipals | (. // []) | .[]')
              principals+=("''${extraPrincipals[@]}")

              tmp_public_key="$(mktemp -d)/$name"
              tmp_cert="$tmp_public_key-cert.pub"
              echo "$public_key" > "$tmp_public_key"

              ssh-keygen -I "$name" -s /run/secrets/host_ca -h -n $(IFS=,; echo "''${principals[*]}") "$tmp_public_key"

              cat "$tmp_cert"
            '';
            serviceConfig = {
              StandardInput = "socket";
              StandardOutput = "socket";
              StandardError = "journal";
              SyslogIdentifier = "host-cert-signer";
            };
          };
        };
      };
    };

    host-cert = { pkgs, ... }: {
      services.openssh.settings.HostCertificate = "/etc/ssh/ssh_host_ed25519_key-cert.pub";

      systemd.services.host-cert-request = {
        description = "Init SSH key";
        wants = [
          "network-online.target"
          "sshd.service"
        ];
        wantedBy = [ "multi-user.target" ];
        after = [
          "network-online.target"
          "sshd.service"
        ];
        path = [
          pkgs.openssh
          pkgs.netcat-openbsd
        ];
        script = ''
          key="/etc/ssh/ssh_host_ed25519_key"

          if [ ! -f "$key.pub" ]; then
            echo "$key.pub doesn't exist" >&2
            exit 1
          fi

          nc -N "${hostCertSigner.ip}" "${toString hostCertSigner.port}" < "$key.pub" | tee "$key-cert-temp.pub"

          trap 'rm -rf "$key-cert-temp.pub"' EXIT

          if ! ssh-keygen -L -f "$key-cert-temp.pub"; then
            echo "Error validating cert." >&2
            exit 1
          fi

          mv "$key-cert-temp.pub" "$key-cert.pub"

          systemctl reload sshd.service
        '';
        serviceConfig = {
          Type = "oneshot";
          StandardOutput = "journal+console";
        };
      };
    };
  };
}
