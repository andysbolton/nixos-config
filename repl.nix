let
  flake = builtins.getFlake ("git+file://" + toString ./.);
  hostName = builtins.replaceStrings [ "\n" ] [ "" ] (builtins.readFile /etc/hostname);
  os = flake.nixosConfigurations.${hostName} or flake.darwinConfigurations.${hostName};
in
{
  inherit flake os;
  lib = os.lib;
  pkgs = os.pkgs;
  hm = os.config.home-manager.users.andy;
  hosts = flake.nixosConfigurations // flake.darwinConfigurations;
}
