{
  config,
  lib,
  pkgs,
  ...
}:
let
  devices = {
    main = "SAPZNVQ-2JKUUER-WIQUBNX-ZHPSUSK-PBNOQMF-6VHULMD-KIQVTSA-M266VA3";
    portable = "JVST5FR-VECGD66-S4PZX2L-QAA6XEK-XHFEWJB-VZFYQB5-Q66ZZKF-LFLW7AK";
    work = "MLOHC3I-W2DNPJA-VFPV5OC-J2FTFTG-O5OLXK6-J2AFDFO-OZDULFX-42FFVQK";
    luggable = "UR2H3TY-ELEOTVC-PUMOOJF-PVSUNFQ-5V7LPK6-SB2Y5W6-3EBWZHB-M7AT5QS";
  };
  isLinux = pkgs.stdenv.hostPlatform.isLinux;
in
{
  services.syncthing = {
    enable = true;
    settings = {
      options = {
        globalAnnounceEnabled = false;
        relaysEnabled = false;
        urAccepted = -1;
      };
      # Hostnames resolve via Tailscale MagicDNS.
      devices = lib.mapAttrs (name: id: {
        inherit id;
        addresses = [
          "tcp://${name}:22000"
          "dynamic"
        ];
      }) devices;
      folders.org = {
        path = "${config.home.homeDirectory}/org";
        devices = lib.attrNames devices;
      };
      folders.claude-memory = lib.mkIf isLinux {
        path = "${config.home.homeDirectory}/.claude/projects";
        devices = lib.remove "work" (lib.attrNames devices);
      };
    };
  };

  # Sync only Claude Code memory dirs, not session transcripts.
  home.file.".claude/projects/.stignore" = lib.mkIf isLinux {
    text = ''
      !/*/memory
      !/*/memory/**
      *
    '';
  };
}
