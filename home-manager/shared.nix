{
  config,
  lib,
  pkgs,
  inputs,
  osConfig,
  ...
}:
let
  dotnetSdks = pkgs.dotnetCorePackages.combinePackages [
    pkgs.dotnetCorePackages.sdk_8_0-bin
    # https://github.com/nixos/nixpkgs/issues/464575
    # pkgs.dotnetCorePackages.sdk_9_0-bin
    # pkgs.dotnetCorePackages.sdk_10_0-bin
  ];
in
{
  imports = [
    ./modules/claude/claude.nix
    ./modules/fish.nix
    ./modules/lan-mouse.nix
    ./modules/syncthing.nix
    ./options/shared.nix
    inputs.self.modules.homeManager.fleet-ssh
    inputs.self.modules.homeManager.lemonade
    inputs.self.modules.homeManager.opnix
    inputs.self.modules.homeManager.remote-access
  ];

  home.stateVersion = "25.05";

  # Real-file copy, not home.file: a store symlink trips sshd StrictModes on macOS
  # (group-writable store) and falls back to password auth.
  home.activation.authorizedKeys =
    let
      keysFile = pkgs.writeText "authorized_keys" ''
        ${builtins.readFile ../keys/andy-ed25519.pub}
      '';
    in
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run install -d -m 700 "$HOME/.ssh"
      run install -m 600 ${keysFile} "$HOME/.ssh/authorized_keys"
    '';

  home.file.".digrc".text = ''
    +search
  '';

  home.shell.enableFishIntegration = true;
  home.sessionVariables = {
    # DOTNET_HOST_PATH = "${dotnetSdks}/share/dotnet/dotnet";
    # DOTNET_ROOT = "${dotnetSdks}/share/dotnet";
    EDITOR = "nvim";
  };

  xdg = {
    enable = true;
    configFile = {
      nvim.source = config.lib.file.mkOutOfStoreSymlink "${config.dotfilesPath}/nvim";
      "opencode/config.json".source =
        config.lib.file.mkOutOfStoreSymlink "${config.dotfilesPath}/opencode/config.json";
      # Battery levels mirror waybar's battery states.
      "starship.toml".source = (pkgs.formats.toml { }).generate "starship.toml" (
        lib.recursiveUpdate (fromTOML (builtins.readFile ./dotfiles/starship.toml)) {
          battery.display = with osConfig.theme.css; [
            {
              threshold = 10;
              style = "bold ${ERROR}";
            }
            {
              threshold = 20;
              style = "bold ${ATTENTION}";
            }
            {
              threshold = 60;
              style = "bold ${WARN}";
            }
          ];
        }
      );
    };
    # fennel-ls docset: hover docs + completion for the vim/nvim API.
    # Pinned via the flake input; `nix flake update fennel-ls-nvim-docs` to bump.
    dataFile."fennel-ls/docsets/nvim.lua".source = "${inputs.fennel-ls-nvim-docs}/nvim.lua";
  };

  home.packages = with pkgs; [
    (sbcl.withPackages (ps: [ ps.swank ]))
    age # simple modern file encryption tool
    bandwhich
    bat # cat replacement with syntax highlighting
    bat-extras.core
    cf
    delta # syntax-highlighting pager for git diff output
    dig # DNS lookup tool
    deploy-rs
    docker-compose
    dotnetSdks
    entr # run commands on file change
    fd
    file
    fzf
    gcc
    gnumake
    go
    httpie # user-friendly HTTP client
    hwatch
    inotify-tools
    iperf
    jo
    jq
    kakoune
    killall
    lazygit
    lf # terminal file manager
    libnatpmp # NAT-PMP client library and tools
    lsd # modern ls replacement
    luajit
    luajitPackages.fennel
    lynx # terminal web browser
    mdcat
    nh # helper CLI for Nix/Home Manager workflows
    nix-diff
    nix-tree
    nixfmt
    nodejs_24 # Node.js runtime — npx for MCP servers & general tooling
    ookla-speedtest
    unstable.gh
    unstable.opencode
    postgresql
    procs # modern ps replacement
    python314
    ripgrep # fast recursive text search tool
    rlwrap # readline wrapper for interactive programs
    roswell # Common Lisp environment manager
    rsync
    ruby
    sd # sed replacement
    sshpass
    sops # secrets editor/manager
    starship # cross-shell prompt
    tinyxxd
    tokyonight-extras
    tree # recursive directory listing
    unzip
    vesktop
    wget
    whois
  ];

  programs.direnv = {
    enable = true;
    config.global.hide_env_diff = true;
    enableFishIntegration = true;
    nix-direnv.enable = true;
  };
  programs.neovim = {
    enable = true;
    sideloadInitLua = true;
    withRuby = false;
    withPython3 = false;
    # All language servers, formatters, linters and debug adapters are
    # managed here via nix (previously a mix of nix and mason.nvim).
    extraPackages = with pkgs; [
      # Runtimes / build tooling needed by various servers & plugins
      cargo
      luajitPackages.luarocks
      nodejs_24
      tree-sitter

      # Language servers
      basedpyright
      bash-language-server # bashls
      clang-tools # clangd (also provides clang-format)
      clojure-lsp
      dockerfile-language-server # dockerls (docker-langserver)
      fennel-ls # fennel_ls
      fish-lsp
      fsautocomplete
      gopls
      jq-lsp # jqls
      lua-language-server # lua_ls
      marksman
      nixd
      omnisharp-roslyn # omnisharp
      svelte-language-server
      terraform-ls # terraformls
      typescript # tsserver, required by ts_ls
      typescript-language-server # ts_ls
      vscode-langservers-extracted # cssls, html, jsonls
      yaml-language-server # yamlls
      zls

      # Formatters
      black
      csharpier
      fantomas
      fixjson
      fnlfmt
      gofumpt
      nixfmt
      prettierd
      shfmt
      stylua
      zprint

      # Linters
      cpplint
      markdownlint-cli # markdownlint
      shellcheck

      # Debug adapters
      delve # dlv, used by nvim-dap-go
      vscode-js-debug # js-debug, the pwa-node adapter in plugins/dap.lua
    ];
  };

  programs.btop.enable = true;

  programs.tmux = {
    enable = true;
    keyMode = "vi";
    terminal = "tmux-256color";
    plugins = [ pkgs.tmuxPlugins.yank ];
    prefix = "C-Space";
    extraConfig = ''
      set -as terminal-features ",*:RGB"
      # Skip the alternate screen so output from before tmux stays in the terminal's scrollback.
      set -ga terminal-overrides ",*:smcup@:rmcup@"
      set -g copy-mode-match-style 'bg=yellow,fg=black'
      set -g copy-mode-current-match-style 'bg=red,fg=white'

      set -s extended-keys on
      set -as terminal-features ',*:extkeys'
      set -g focus-events on

      set -g set-clipboard on
      bind -T copy-mode-vi v send -X begin-selection
      bind -T copy-mode-vi C-v send -X rectangle-toggle

      bind h select-pane -L
      bind j select-pane -D
      bind k select-pane -U
      bind l select-pane -R

      unbind %
      unbind '"'

      bind H split-window -h -c "#{pane_current_path}"
      bind V split-window -v -c "#{pane_current_path}"


      ##### smart-splits #####
      bind -n C-h if -F '#{@pane-is-vim}' { send-keys C-h } { if -F '#{pane_at_left}'   { split-window -hb -c "#{pane_current_path}" } { select-pane -L } }
      bind -n C-j if -F '#{@pane-is-vim}' { send-keys C-j } { if -F '#{pane_at_bottom}' { split-window -v  -c "#{pane_current_path}" } { select-pane -D } }
      bind -n C-k if -F '#{@pane-is-vim}' { send-keys C-k } { if -F '#{pane_at_top}'    { split-window -vb -c "#{pane_current_path}" } { select-pane -U } }
      bind -n C-l if -F '#{@pane-is-vim}' { send-keys C-l } { if -F '#{pane_at_right}'  { split-window -h  -c "#{pane_current_path}" } { select-pane -R } }

      bind -n M-h if -F '#{@pane-is-vim}' { send-keys M-h } { resize-pane -L 3 }
      bind -n M-j if -F '#{@pane-is-vim}' { send-keys M-j } { resize-pane -D 3 }
      bind -n M-k if -F '#{@pane-is-vim}' { send-keys M-k } { resize-pane -U 3 }
      bind -n M-l if -F '#{@pane-is-vim}' { send-keys M-l } { resize-pane -R 3 }

      bind -T copy-mode-vi C-h if -F '#{pane_at_left}'   ''' 'select-pane -L'
      bind -T copy-mode-vi C-j if -F '#{pane_at_bottom}' ''' 'select-pane -D'
      bind -T copy-mode-vi C-k if -F '#{pane_at_top}'    ''' 'select-pane -U'
      bind -T copy-mode-vi C-l if -F '#{pane_at_right}'  ''' 'select-pane -R'
    '';
  };

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Andy Bolton";
      };
      core = {
        editor = "nvim";
        longpaths = true;
        pager = "delta";
      };
      interactive = {
        diffFilter = "delta --color-only";
      };
      delta = {
        navigate = true;
        light = false;
        line-numbers = true;
      };
      push = {
        autoSetupRemote = true;
      };
      mergetool = {
        keepBackup = false;
      };
      pull = {
        rebase = false;
      };
    };
  };

  programs.onepassword-secrets = {
    secrets = {
      codestralKey = {
        mode = "0600";
        path = ".config/minuet/codestral-key";
        reference = "op://nix/codestral/credential";
      };
      sshConfig = {
        mode = "0600";
        path = ".ssh/config.local";
        reference = "op://nix/SSH Config/notesPlain";
      };
      sshEd25519 = {
        mode = "0600";
        path = ".ssh/id_ed25519";
        reference = "op://nix/andy-ssh-ed25519/private key?ssh-format=openssh";
      };
      sshEd25519Pub = {
        mode = "0600";
        path = ".ssh/id_ed25519.pub";
        reference = "op://nix/andy-ssh-ed25519/public key";
      };
      sshRsa = {
        mode = "0600";
        path = ".ssh/id_rsa";
        reference = "op://nix/andy-ssh-rsa/private key";
      };
      sshRsaPub = {
        mode = "0600";
        path = ".ssh/id_rsa.pub";
        reference = "op://nix/andy-ssh-rsa/public key";
      };
      ageKey = {
        mode = "0600";
        path = ".config/sops/age/keys.txt";
        reference = "op://nix/age-secret-key/password";
      };
    };
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.neovim.initLua = lib.mkBefore ''
    vim.g.theme = ${lib.generators.toLua { } osConfig.theme.native.nvim}
  '';

  programs.wezterm = {
    enable = true;
    # Loaded at runtime so edits apply without a rebuild.
    extraConfig = ''
      theme = ${lib.generators.toLua { } osConfig.theme.css}
      local dir = "${config.dotfilesPath}/"
      package.path = package.path .. ";" .. dir .. "?.lua"
      for _, file in ipairs({ "wezterm.lua", "modal.lua", "motions.lua" }) do
        wezterm.add_to_config_reload_watch_list(dir .. file)
      end
      return dofile(dir .. "wezterm.lua")
    '';
  };

  stylix = {
    enable = true;
    autoEnable = false;
    targets = {
      btop.enable = true;
      dunst.enable = true;
      firefox = {
        colorTheme.enable = true;
        enable = true;
        profileNames = [ "home" ];
      };
      fish.enable = osConfig.theme.native.fish == null;
      font-packages.enable = true;
      fontconfig.enable = true;
      foot.enable = true;
      neovim.enable = osConfig.theme.native.nvim == null;
      rofi.enable = true;
      tmux.enable = true;
      waybar = {
        addCss = false;
        enable = true;
      };
      wezterm.enable = true;
    };
  };
}
