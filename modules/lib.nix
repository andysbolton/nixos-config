{ self, ... }:
{
  flake.lib.data = name: import (self + "/data/${name}.nix");
}
