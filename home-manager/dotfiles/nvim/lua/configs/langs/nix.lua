local getflake = string.format([[(builtins.getFlake "%s")]], vim.fn.expand "~/nixos-config")

local options
if vim.uv.os_uname().sysname == "Darwin" then
  local cfg = getflake .. [[.darwinConfigurations."work"]]
  options = {
    ["nix-darwin"] = { expr = cfg .. ".options" },
    ["flake-parts"] = { expr = getflake .. ".debug.options" },
    ["home-manager"] = { expr = cfg .. ".options.home-manager.users.type.getSubOptions [ ]" },
  }
else
  local cfg = string.format([[%s.nixosConfigurations."%s"]], getflake, vim.fn.hostname())
  options = {
    nixos = { expr = cfg .. ".options" },
    ["flake-parts"] = { expr = getflake .. ".debug.options" },
    ["home-manager"] = { expr = cfg .. ".options.home-manager.users.type.getSubOptions [ ]" },
  }
end

return {
  name = "nix",
  ft = { "nix" },
  ls = {
    name = "nixd",
    flags = {
      -- getting weird bugs with nixd detatching going to try this
      allow_incremental_sync = false,
    },
    settings = {
      nixd = {
        nixpkgs = {
          expr = "import <nixpkgs> { }",
        },
        options = options,
      },
    },
  },
  formatter = {
    actions = function()
      -- if vim.fs.root(0, "flake.nix") then return { exe = "nix", args = { "fmt" }, stdin = true } end
      return { exe = "nixfmt", args = { "-" }, stdin = true }
    end,
  },
  treesitter = "nix",
}
