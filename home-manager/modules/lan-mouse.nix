{
  inputs,
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  # Per-host TLS cert fingerprints for lan-mouse cross-authentication.
  # Get each host's fingerprint with:
  #   openssl x509 -in $XDG_CONFIG_HOME/lan-mouse/lan-mouse.pem -fingerprint -sha256 -noout \
  #     | sed 's/.*=//' | tr 'A-Z' 'a-z'
  fingerprints = {
    work = "87:94:13:86:65:a8:14:bb:25:a9:e7:25:90:ee:e9:71:d6:a2:56:bc:e1:3a:1b:49:1e:dd:ae:03:ac:7a:4d:32";
    main = "1e:98:e7:f3:05:ab:f5:a9:87:47:af:32:c3:41:f8:df:fc:71:b9:f9:87:d9:32:b1:fe:ae:21:a1:62:3c:3e:b1";
    portable = "6e:a8:6d:1b:c4:a9:47:7c:7c:8a:ed:66:4c:ee:f4:6d:95:67:6a:18:f8:67:27:24:dc:6d:37:ef:b4:cd:eb:50";
    luggable = "c3:12:33:29:eb:dc:27:c3:90:5f:8b:af:45:bd:d1:1a:0a:be:5e:52:45:86:7f:b7:f4:c8:d6:04:d9:ef:31:48";
  };

  me = osConfig.networking.hostName;
  others = lib.filterAttrs (n: _: n != me) fingerprints;

  darwinEnterHook =
    host:
    lib.getExe (
      pkgs.writeShellApplication {
        name = "lan-mouse-darwin-enter-hook";
        runtimeInputs = [ pkgs.pngpaste ];
        bashOptions = [ ];
        text = ''
          # Forward the clipboard to linux: an image if one is present, else text.
          (
            remote="env (systemctl --user show-environment | grep ^WAYLAND_DISPLAY=)"
            if pngpaste - >/dev/null 2>&1; then
              pngpaste - | ssh -o BatchMode=yes -o ConnectTimeout=3 ${host} "$remote wl-copy --type image/png >/dev/null 2>&1"
            else
              # pbpaste defaults to MacRoman without a UTF-8 locale (none under
              # launchd), mangling multibyte chars; force UTF-8.
              env LC_CTYPE=UTF-8 pbpaste | ssh -o BatchMode=yes -o ConnectTimeout=3 ${host} "$remote wl-copy >/dev/null 2>&1"
            fi
          ) &

          # hammerspoon://linux stops the remap taps and boots out skhd together.
          open "hammerspoon://linux"
        '';
      }
    );

  # hammerspoon://work restores the remap taps and skhd together.
  darwinLeaveHook = lib.getExe (
    pkgs.writeShellApplication {
      name = "lan-mouse-darwin-leave-hook";
      text = ''
        open "hammerspoon://work"
      '';
    }
  );

  linuxEnterHook = lib.getExe (
    pkgs.writeShellApplication {
      name = "lan-mouse-linux-enter-hook";
      runtimeInputs = [
        pkgs.wl-clipboard
        pkgs.river-classic
      ];
      bashOptions = [ ];
      text = ''
        # Forward the clipboard to work: an image if one is present, else text.
        (
          if wl-paste -l | grep -q '^image/png$'; then
            # Remote login shell is fish, so write the body in fish
            wl-paste --type image/png | ssh -o BatchMode=yes -o ConnectTimeout=3 work 'set f (mktemp /tmp/lan-mouse-clip.XXXXXX); cat > $f; /usr/bin/osascript -e "set the clipboard to (read (POSIX file \"$f\") as «class PNGf»)" >/dev/null 2>&1; rm -f $f'
          else
            # pbcopy defaults to MacRoman without a UTF-8 locale (none over ssh),
            # mangling multibyte chars; force UTF-8.
            wl-paste --no-newline | ssh -o BatchMode=yes -o ConnectTimeout=3 work "env LC_CTYPE=UTF-8 pbcopy"
          fi
        ) &

        riverctl enter-mode passthrough
      '';
    }
  );

  linuxLeaveHook = lib.getExe (
    pkgs.writeShellApplication {
      name = "lan-mouse-linux-leave-hook";
      runtimeInputs = [ pkgs.river-classic ];
      text = ''
        riverctl enter-mode normal
      '';
    }
  );

  # Both backends park forever after a disconnect: the wayland event queue is
  # never drained, so the compositor eventually kills the connection and the
  # task waits on a Reenable that only ever comes from the CLI.
  #
  # Restart rather than `lan-mouse cli enable-{emulation,capture}`: re-enabling
  # one backend leaves it desynced from the other, which strands the cursor at
  # the barrier with both hosts claiming it.
  linuxWatchdog = lib.getExe (
    pkgs.writeShellApplication {
      name = "lan-mouse-watchdog";
      runtimeInputs = [ pkgs.systemd ];
      text = ''
        last=0
        journalctl --user -u lan-mouse.service -f -n0 -o cat | while read -r line; do
          case "$line" in
            *"input emulation exited"* | *"input capture exited"*)
              # Debounce, so a backend that fails on startup cannot loop.
              if [ $((EPOCHSECONDS - last)) -lt 60 ]; then continue; fi
              last=$EPOCHSECONDS
              systemctl --user restart lan-mouse.service
              ;;
          esac
        done
      '';
    }
  );

  releaseButton =
    pkgs.runCommandCC "lan-mouse-release-button"
      {
        nativeBuildInputs = [
          pkgs.wayland-scanner
          pkgs.pkg-config
        ];
        buildInputs = [ pkgs.wayland ];
      }
      ''
        xml=${pkgs.wlr-protocols}/share/wlr-protocols/unstable/wlr-virtual-pointer-unstable-v1.xml
        wayland-scanner client-header "$xml" wlr-virtual-pointer-unstable-v1-client-protocol.h
        wayland-scanner private-code  "$xml" protocol.c
        mkdir -p "$out/bin"
        # shellcheck disable=SC2046
        $CC -o "$out/bin/lan-mouse-release-button" ${./lan-mouse-release-button.c} protocol.c \
          -I. $(pkg-config --cflags --libs wayland-client)
      '';

  topology = {
    work = [
      {
        position = "left";
        hostname = "luggable.tail4b1b78.ts.net";
        activate_on_startup = true;
        ips = [ "100.85.81.78" ];
        enter_hook = darwinEnterHook "luggable";
        leave_hook = darwinLeaveHook;
      }
      # {
      #   position = "left";
      #   hostname = "portable.tail4b1b78.ts.net";
      #   activate_on_startup = true;
      #   ips = [ "100.127.37.90" ];
      #   enter_hook = darwinEnterHook;
      #   leave_hook = darwinLeaveHook;
      # }
      # {
      #   position = "right";
      #   hostname = "main.tail4b1b78.ts.net";
      #   activate_on_startup = true;
      #   ips = [ "100.69.169.2" ];
      #   enter_hook = darwinEnterHook;
      #   leave_hook = darwinLeaveHook;
      # }
    ];
    luggable = [
      {
        position = "right";
        hostname = "work.tail4b1b78.ts.net";
        activate_on_startup = true;
        ips = [ "100.93.122.89" ];
        enter_hook = linuxEnterHook;
        leave_hook = linuxLeaveHook;
      }
    ];
    portable = [
      {
        position = "right";
        hostname = "work.tail4b1b78.ts.net";
        activate_on_startup = true;
        ips = [ "100.93.122.89" ];
        enter_hook = linuxEnterHook;
        leave_hook = linuxLeaveHook;
      }
    ];
  };
in
{
  imports = [ inputs.lan-mouse.homeManagerModules.default ];
  programs.lan-mouse = {
    enable = true;
    settings = {
      release_bind = [
        "KeyA"
        "KeyS"
        "KeyD"
        "KeyF"
      ];
      port = 4242;
      authorized_fingerprints = lib.mapAttrs' (n: v: lib.nameValuePair v n) others;
      clients = topology.${me} or [ ];
    };
  };

  systemd.user.services.lan-mouse = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    Unit.After = [ "graphical-session.target" ];
    Install.WantedBy = lib.mkForce [ "graphical-session.target" ];
  };

  systemd.user.services.lan-mouse-watchdog = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    # No After=lan-mouse.service: that closes an ordering cycle through
    # graphical-session.target and systemd drops lan-mouse's start job. The
    # journalctl follower matches by unit name, so ordering is not needed.
    Unit.Description = "Re-enable lan-mouse emulation/capture after a backend disconnect";
    Service = {
      ExecStart = linuxWatchdog;
      Restart = "always";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  home.packages = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [ releaseButton ];

  launchd.agents.lan-mouse.config = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    StandardOutPath = "/tmp/lan-mouse.log";
    StandardErrorPath = "/tmp/lan-mouse.err.log";
  };
}
