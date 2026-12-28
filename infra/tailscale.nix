{
  perSystem = {
    terranix.terranixConfigurations.infra = {
      modules =
        let
          tag = "tag:fleet";
        in
        [
          {
            locals = {
              tailnet = {
                devices = "\${{ for device in data.tailscale_devices.all.devices : device.hostname => device }}";
                nodes = "\${{ for device in data.tailscale_devices.nodes.devices : device.hostname => device }}";
              };
            };

            data.tailscale_devices.all = { };

            data.tailscale_devices.nodes = {
              name_prefix = "node";
            };

            data.tailscale_device.main.hostname = "main";

            resource.tailscale_device_key.keys = {
              for_each = "\${local.tailnet.devices}";

              device_id = "\${each.value.node_id}";
              key_expiry_disabled = true;
            };

            resource.tailscale_acl.tags = {
              acl =
                {
                  tagOwners = {
                    ${tag} = [ "autogroup:admin" ];
                  };
                }
                |> builtins.toJSON;
            };

            resource.tailscale_device_tags.tags = {
              for_each = "\${local.tailnet.nodes}";

              device_id = "\${each.value.node_id}";
              tags = [ tag ];
            };

            resource.tailscale_oauth_client.onboarder = {
              description = "onboarder";
              scopes = [
                "auth_keys"
                "devices:core"
              ];
              tags = [
                "tag:fleet"
              ];
            };
          }
        ];
    };
  };
}
