{
  lib,
  pkgs,
  ...
}:
{
  programs.claude-code = {
    context = ./CLAUDE.md;
    enable = true;
    lspServers = {
      fennel = {
        command = lib.getExe pkgs.fennel-ls;
        extensionToLanguage = {
          ".fnl" = "fennel";
        };
      };
      fish = {
        args = [ "start" ];
        command = lib.getExe pkgs.fish-lsp;
        extensionToLanguage = {
          ".fish" = "fish";
        };
      };
      lua = {
        command = lib.getExe pkgs.lua-language-server;
        extensionToLanguage = {
          ".lua" = "lua";
        };
      };
      nix = {
        command = lib.getExe pkgs.nixd;
        extensionToLanguage = {
          ".nix" = "nix";
        };
      };
      typescript = {
        command = lib.getExe pkgs.typescript-language-server;
        args = [ "--stdio" ];
        extensionToLanguage = {
          ".ts" = "typescript";
          ".tsx" = "typescriptreact";
          ".mts" = "typescript";
          ".cts" = "typescript";
          ".js" = "javascript";
          ".jsx" = "javascriptreact";
        };
      };
    };
    plugins =
      let
        mkPlugin = import ./plugins/mk-plugin.nix pkgs;
      in
      {
        notify = (mkPlugin ./plugins/notify);
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        workspace-guard = (mkPlugin ./plugins/workspace-guard);
      };
    settings =
      let
        statusLineScript = pkgs.writeShellScript "hm-claude-statusline" ''
          input=$(cat)
          dir=$(${pkgs.jq}/bin/jq -r '.workspace.current_dir // .cwd' <<<"$input")
          branch=$(${pkgs.git}/bin/git -C "$dir" branch --show-current 2>/dev/null)
          case "$dir" in
            "$HOME") dir="~" ;;
            "$HOME"/*) dir="~''${dir#"$HOME"}" ;;
          esac
          if [ -n "$branch" ]; then
            printf '%s ⎇ %s\n' "$dir" "$branch"
          else
            printf '%s\n' "$dir"
          fi
        '';
      in
      {
        model = "opus";
        effortLevel = "high";
        modelSettings.claude-opus-5-5.effortLevel = "high";
        skipWorkflowUsageWarning = true;
        theme = "dark";
        editorMode = "vim";
        # Not programs.claude-code.plugins/marketplaces: claude-mem runs `bun install`
        # in its plugin root, and HM's known_marketplaces.json symlink is read-only.
        extraKnownMarketplaces.thedotmack.source = {
          source = "directory";
          path = "${pkgs.fetchFromGitHub {
            owner = "thedotmack";
            repo = "claude-mem";
            tag = "v15.2.0";
            hash = "sha256-K7kN0sulwKKDEZwhOZjNbb50fbCxtsTGkUyzRn7qnGA=";
          }}";
        };
        enabledPlugins."claude-mem@thedotmack" = true;
        env.CLAUDE_MEM_TELEMETRY = "0";
        statusLine = {
          type = "command";
          command = "${statusLineScript}";
        };
      };
  };
}
