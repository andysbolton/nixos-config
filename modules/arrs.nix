{
  config,
  lib,
  ...
}:
let
  arrs = lib.genAttrs [
    "bazarr"
    "prowlarr"
    "radarr"
    "sonarr"
  ] (name: config.exposed.${name});
in
{
  flake.modules.nixos.arrs =
    { config, ... }:
    let
      modules = config.modules;

      mkArrConfig =
        name: arrCfg:
        lib.mkIf (modules.vpn.enable && modules.arrs.${name}.enable) {
          services.${name} = {
            enable = true;
            settings = {
              # bazarr
              general.ip = "127.0.0.1";
              # *arrs
              server.bindaddress = "127.0.0.1";
            };
          };

          systemd.services.${name} = {
            after = [
              "netns@${modules.vpn.netns}.service"
              "wg-proton.service"
            ];
            bindsTo = [
              "netns@${modules.vpn.netns}.service"
              "wg-proton.service"
            ];
            partOf = [
              "netns@${modules.vpn.netns}.service"
              "wg-proton.service"
            ];
            serviceConfig = {
              NetworkNamespacePath = "/run/netns/${modules.vpn.netns}";
              Group = lib.mkForce "media";
              UMask = lib.mkForce "0002";
            };
          };

          users.users = lib.mkIf modules.arrs.${name}.addUserToMediaGroup {
            ${name}.extraGroups = [ "media" ];
          };

          modules.tailnetBridge.bridges.${name} = {
            port = arrCfg.port;
            netns = modules.vpn.netns;
          };
        };
    in
    {
      options.modules.arrs = lib.genAttrs (lib.attrNames arrs) (
        name:
        lib.mkOption {
          type = lib.types.submodule {
            options = {
              enable = lib.mkEnableOption "the ${name} service.";
              addUserToMediaGroup = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Add ${name} user to media group.";
              };
            };
          };
          default = { };
        }
      );

      config = lib.mkMerge (lib.mapAttrsToList mkArrConfig arrs);
    };
}
