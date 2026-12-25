{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  scripts = pkgs.callPackage ../../pkgs/scripts { inherit (pkgs.unstable) yabai; };
in
{
  imports = [
    ../../modules/_theme.nix
    ../../modules/_optnix.nix
    inputs.self.modules.darwin.fish
    inputs.self.modules.darwin.fleet-ssh
    inputs.self.modules.darwin.me
    inputs.self.modules.darwin.nixpkgs
    inputs.self.modules.darwin.opnix
    inputs.self.modules.darwin.remote-access
    inputs.self.modules.darwin.sops
  ];

  nixpkgs.hostPlatform.system = "aarch64-darwin";

  networking.hostName = "work";

  me.username = "andybolton";

  theme.fontSize = 13;

  nix.settings = {
    experimental-features = [
      "flakes"
      "nix-command"
      "pipe-operators"
    ];
    trusted-users = [
      "@admin"
      "andybolton"
    ];
  };

  nix.linux-builder = {
    enable = true;
    ephemeral = true; # fresh builder each start
    maxJobs = 4;
    config = {
      virtualisation = {
        cores = 4;
        memorySize = lib.mkForce (8 * 1024);
        diskSize = lib.mkForce (80 * 1024);
      };
      # Auto-GC inside the builder: disk-image builds eat ~9G each and
      # otherwise fill the disk until the next daemon restart.
      nix.settings = {
        min-free = lib.mkForce (10 * 1024 * 1024 * 1024); # GC when <10G free
        max-free = lib.mkForce (30 * 1024 * 1024 * 1024); # stop at 30G free
      };
    };
  };

  programs.fish = {
    enable = true;
    package = pkgs.unstable.fish;
  };

  environment.shells = [ pkgs.unstable.fish ];

  documentation.man.enable = true;

  homebrew = {
    enable = true;
    onActivation = {
      # "zap" removes manually installed brews and casks
      cleanup = "zap";
      autoUpdate = false;
      upgrade = false;
    };
    taps = [ "koekeishiya/formulae" ];
    brews = [
      "tfenv"
    ];
    casks = [
      # "bot-framework-emulator"
      "docker-desktop"
      {
        name = "firefox";
        greedy = true;
      }
      "hammerspoon"
      "microsoft-teams"
      "protonvpn"
    ];
  };

  services =
    let
      spaces = {
        "Firefox" = {
          display = 1;
          space = 5;
          key = "w";
        };
        "GatherV2" = {
          display = 1;
          space = 6;
          key = "g";
        };
        "Vesktop" = {
          display = 1;
          space = 7;
          key = "d";
        };
        "Microsoft Teams" = {
          display = 1;
          space = 8;
          key = "t";
        };
        "Proton VPN" = {
          display = 1;
          space = 9;
          key = "v";
        };
      };
    in
    {
      skhd = {
        enable = true;
        skhdConfig =
          let
            spaceIndex =
              n:
              ''yabai -m query --spaces --display | jq -r 'map(select(."is-native-fullscreen" == false))[${toString (n - 1)}].index // empty${"'"}'';
            focusSpace =
              n: ''cmd - ${toString n} : set i (${spaceIndex n}); test -n "$i"; and yabai -m space --focus "$i"'';
            moveToSpace =
              n:
              ''shift + cmd - ${toString n} : set i (${spaceIndex n}); test -n "$i"; and yabai -m window --space "$i"; and yabai -m space --focus "$i"'';
            mkBindings = f: lib.concatMapStrings (n: "${f n}\n") (lib.range 1 9);
          in
          ''
            # focus window
            ctrl + shift - h : yabai -m window --focus west  || yabai -m display --focus west
            ctrl + shift - j : yabai -m window --focus south || yabai -m display --focus south
            ctrl + shift - k : yabai -m window --focus north || yabai -m display --focus north
            ctrl + shift - l : yabai -m window --focus east  || yabai -m display --focus east

            # focus space
            ${mkBindings focusSpace}
            # move to space
            ${mkBindings moveToSpace}

            # swap managed window
            ctrl + shift + alt - h : set id (yabai -m query --windows --window | jq '.id'); yabai -m window --swap west || { yabai -m window --display west && yabai -m window --focus "$id" }
            ctrl + shift + alt - j : set id (yabai -m query --windows --window | jq '.id'); yabai -m window --swap south || { yabai -m window --display south && yabai -m window --focus "$id" }
            ctrl + shift + alt - k : set id (yabai -m query --windows --window | jq '.id'); yabai -m window --swap north|| { yabai -m window --display north && yabai -m window --focus "$id" }
            ctrl + shift + alt - l : set id (yabai -m query --windows --window | jq '.id'); yabai -m window --swap east || { yabai -m window --display east && yabai -m window --focus "$id" }

            # balance size of windows
            shift + alt - 0 : yabai -m space --balance

            shift + ctrl - o : yabai -m window --focus recent
            shift + ctrl - i : yabai -m window --focus next

            # focus desktop
            cmd + alt - 1 : yabai -m space --focus 1
            cmd + alt - 2 : yabai -m space --focus 2
            cmd + alt - 3 : yabai -m space --focus 3

            ### I never use these, buf if I decide to, I should use a different hotkey, as this one is used to change Wezterm panes.
            # # expand window to the left OR shrink from the right
            # alt + shift - h : yabai -m window --resize left:-20:0 || yabai -m window --resize right:-20:0
            # # expand window down OR shrink from the top
            # alt + shift - j : yabai -m window --resize bottom:0:20 || yabai -m window --resize top:0:20
            # # expand window up OR shrink from the bottom
            # alt + shift - k : yabai -m window --resize top:0:-20 || yabai -m window --resize bottom:0:-20
            # # expand window to the right OR shrink from the left
            # alt + shift - l : yabai -m window --resize right:20:0 || yabai -m window --resize left:20:0

            cmd - return : open -na WezTerm &

            cmd - t : open -na WezTerm --args \
              --config "enable_tab_bar=false" \
              --config "window_decorations='RESIZE'" \
              --config "automatically_reload_config=false" \
              start -- '${scripts.mac-launcher}/bin/mac-launcher' &

            cmd - n : open -na WezTerm --args \
              --config "enable_tab_bar=false" \
              --config "window_decorations='RESIZE'" \
              --config "automatically_reload_config=false" \
              start -- '${scripts.search-nix-pkgs}/bin/search-nix-pkgs' &

            cmd + ctrl - a : open -na WezTerm -- '${scripts.ask-claude}/bin/ask-claude' &

            cmd - s : screencapture -ic

            cmd - q : yabai -m window --close

            ${
              spaces
              |> lib.filterAttrs (name: value: value ? key)
              |> lib.mapAttrsToList (
                name: value: "cmd + alt - ${value.key} : yabai -m space --focus ${toString value.space}"
              )
              |> lib.concatStringsSep "\n\n"
            }

            # jump to the jetkvm-kiosk native-fullscreen space (there's only ever one)
            cmd + alt - j : set i (yabai -m query --spaces | jq -r 'map(select(."is-native-fullscreen"))[0].index // empty'); test -n "$i"; and yabai -m space --focus "$i"
          '';
      };

      yabai =
        let
          sketchybar = "${pkgs.sketchybar}/bin/sketchybar";
          sketchybar_bottom = "${
            pkgs.callPackage ../../pkgs/sketchybar-bottom.nix { }
          }/bin/sketchybar-bottom";
          ensureDisplays = pkgs.writeShellScript "ensure-displays" ''
            spaces_per_display=9

            # Clean up any extra spaces
            for display in $(yabai -m query --displays | jq '.[].index'); do
              space_count="$(yabai -m query --spaces --display "$display" | jq '[.[] | select(."is-native-fullscreen" == false)] | length')"
              while [ "$space_count" -gt "$spaces_per_display" ]; do
                last_space="$(yabai -m query --spaces --display "$display" | jq 'map(select(."is-native-fullscreen" == false))[-1].index')"
                yabai -m space --destroy "$last_space"
                space_count="$((space_count - 1))"
              done
            done

            # Ensure exact number spaces exist on each display.
            for display in $(yabai -m query --displays | jq '.[].index'); do
              count=$(yabai -m query --spaces --display "$display" | jq '[.[] | select(."is-native-fullscreen" == false)] | length')
              yabai -m display --focus "$display"
              while [ "$count" -lt "$spaces_per_display" ]; do
                yabai -m space --create
                count=$((count + 1))
              done
            done

            ${
              spaces
              |> lib.mapAttrsToList (
                name: value:
                ''yabai -m rule --add label="space-${name}" app="^${name}$" display=${toString value.display} space=${toString value.space}''
              )
              |> lib.concatStringsSep "\n"
            }
          '';
          # One wake fires several display events at once; collapse them into one serialized reload.
          onDisplayChange = pkgs.writeShellScript "on-display-change" ''
            token_file=/tmp/yabai-display-change.token
            token="$$.$RANDOM"
            echo "$token" >"$token_file"
            sleep 2
            [ "$(cat "$token_file" 2>/dev/null)" = "$token" ] || exit 0

            exec /usr/bin/lockf -k /tmp/yabai-display-change.lock /bin/sh -c '
              ${ensureDisplays}
              ${sketchybar} --reload
              ${sketchybar_bottom} --reload
              yabai -m rule --apply
            '
          '';
        in
        {
          enable = true;
          enableScriptingAddition = true;
          package = pkgs.unstable.yabai;
          extraConfig =
            # bash
            ''
              yabai -m config \
                  external_bar all:50:50 \
                  mouse_follows_focus off \
                  focus_follows_mouse off \
                  display_arrangement_order default \
                  menubar_opacity 0.0 \
                  window_origin_display focused \
                  window_placement second_child \
                  window_insertion_point focused \
                  window_zoom_persist on \
                  window_shadow off \
                  window_animation_easing ease_out_circ \
                  window_opacity_duration 0.0 \
                  active_window_opacity 1.0 \
                  normal_window_opacity 0.90 \
                  window_animation_duration 0.0 \
                  window_opacity on \
                  insert_feedback_color 0xffd75f5f \
                  split_ratio 0.50 \
                  split_type auto \
                  auto_balance off \
                  top_padding 17 \
                  bottom_padding 17 \
                  left_padding 17 \
                  right_padding 17 \
                  window_gap 17 \
                  layout bsp \
                  mouse_modifier alt \
                  mouse_action1 move \
                  mouse_action2 resize \
                  mouse_drop_action swap

              yabai -m rule --add app="^System Settings$" manage=off

              yabai -m rule --add app="^WezTerm\$" title="^(launcher|search-nix-pkgs)$" manage=off

              yabai -m signal --add label="wezterm_created" event=window_created app="^WezTerm\$" action='
                  yabai -m window $YABAI_WINDOW_ID --focus
              '

              # Dock restarts (e.g. nix-darwin activation) unload the scripting addition.
              yabai -m signal --add label="dock_did_restart" event=dock_did_restart action='
                  sudo ${config.services.yabai.package}/bin/yabai --load-sa
              '

              ${ensureDisplays}

              for event in display_added display_removed system_woke; do
                yabai -m signal --add label="$event" event="$event" action='${onDisplayChange}'
              done

              for event in space_created space_destroyed; do
                yabai -m signal --add label="$event" event="$event" action='${sketchybar} --reload'
              done

              yabai -m rule --apply

              ${sketchybar} --reload
              ${sketchybar_bottom} --reload
            '';
        };
    };

  launchd.user.agents.skhd.serviceConfig = {
    StandardOutPath = "/tmp/skhd.log";
    StandardErrorPath = "/tmp/skhd.err.log";
  };

  launchd.user.agents.yabai.serviceConfig = {
    StandardOutPath = "/tmp/yabai.log";
    StandardErrorPath = "/tmp/yabai.err.log";
  };

  system.defaults = {
    NSGlobalDomain = {
      ApplePressAndHoldEnabled = false;
      InitialKeyRepeat = 15;
      KeyRepeat = 2;
      "com.apple.keyboard.fnState" = true;
      NSAutomaticCapitalizationEnabled = false;
      NSAutomaticDashSubstitutionEnabled = false;
      NSAutomaticInlinePredictionEnabled = false;
      NSAutomaticPeriodSubstitutionEnabled = false;
      NSAutomaticQuoteSubstitutionEnabled = false;
      NSAutomaticSpellingCorrectionEnabled = false;
    };

    dock = {
      autohide = true;
      show-recents = false;
      tilesize = 40;
      mru-spaces = false;
    };

    finder = {
      AppleShowAllExtensions = true;
      FXEnableExtensionChangeWarning = false;
      ShowPathbar = true;
      ShowStatusBar = true;
    };

    trackpad = {
      Clicking = true;
      TrackpadThreeFingerDrag = true;
    };

    menuExtraClock = {
      Show24Hour = true;
      ShowDate = 1;
      ShowDayOfMonth = true;
      ShowDayOfWeek = true;
    };

    screencapture.location = "${config.users.users.andybolton.home}/Desktop";
  };

  system.keyboard = {
    enableKeyMapping = true;
    remapCapsLockToEscape = true;
  };

  security.pam.services.sudo_local.touchIdAuth = false;

  environment.systemPackages = with pkgs; [
    desktoppr
    yabai
    jq
    qemu
  ];

  system.activationScripts.postActivation.text =
    let
      user = config.system.primaryUser;
    in
    ''
      sudo -u ${user} ${pkgs.desktoppr}/bin/desktoppr ${config.theme.wallpaper}
      sudo -u ${user} ${pkgs.desktoppr}/bin/desktoppr scale stretch
    '';

  system.stateVersion = 6;
}
