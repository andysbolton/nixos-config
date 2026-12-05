local getflake = string.format([[(builtins.getFlake "%s")]], vim.fn.expand "~/nixos-config")

local options
if vim.uv.os_uname().sysname == "Darwin" then
  local cfg = getflake .. [[.darwinConfigurations."work"]]
  options = {
    ["nix-darwin"] = { expr = cfg .. ".options" },
    ["home-manager"] = { expr = cfg .. ".options.home-manager.users.type.getSubOptions [ ]" },
  }
else
  local cfg = string.format([[%s.nixosConfigurations."%s"]], getflake, vim.fn.hostname())
  options = {
    nixos = { expr = cfg .. ".options" },
    ["home-manager"] = { expr = cfg .. ".options.home-manager.users.type.getSubOptions [ ]" },
  }
end

return {
  name = "nix",
  ft = { "nix" },
  ls = {
    name = "nixd",
    settings = {
      nixd = {
        nixpkgs = {
          expr = "import " .. getflake .. ".inputs.nixpkgs { }",
        },
        options = options,
      },
    },
  },
  formatter = {
    actions = function()
      if vim.fs.root(0, "flake.nix") then return { exe = "nix", args = { "fmt" }, stdin = true } end
      return { exe = "nixfmt", args = { "-" }, stdin = true }
    end,
  },
  treesitter = "nix",
}
