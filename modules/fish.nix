let
  fish = {
    programs.fish = {
      enable = true;

      shellInit =
        # fish
        ''
          fish_add_path ~/bin
        '';

      interactiveShellInit =
        # fish
        ''
          fish_vi_key_bindings
          set fish_cursor_default block blink
          set fish_cursor_insert line blink
          set fish_greeting ""

          bind -M normal yy fish_clipboard_copy
          bind -M visual -m default y fish_clipboard_copy

          if status is-login
            cd ~/
          end
        '';
    };
  };
in
{
  flake.modules = {
    nixos.fish =
      { pkgs, ... }:
      {
        imports = [
          fish
        ];
        users.defaultUserShell = pkgs.fish;

        environment.systemPackages = [
          pkgs.fishPlugins.fzf-fish
          pkgs.fzf
          pkgs.tmux
        ];
      };

    darwin.fish = fish;
  };
}
