let
  fish =
    { pkgs, ... }:
    {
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

            fzf_configure_bindings --history=ctrl-r,ctrl-r

            if status is-login
              cd ~/
            end
          '';
      };

      environment.systemPackages = [
        pkgs.fishPlugins.fzf-fish
        pkgs.fzf
      ];
    };
in
{
  flake.modules = {
    nixos.fish =
      { pkgs, ... }:
      {
        imports = [ fish ];
        users.defaultUserShell = pkgs.fish;
      };

    darwin.fish = fish;
  };
}
