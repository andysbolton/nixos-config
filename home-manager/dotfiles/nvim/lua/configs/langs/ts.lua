return {
  name = "typescript",
  ft = { "typescript" },
  ls = {
    name = "ts_ls",
    settings = {},
  },
  formatter = {
    name = "prettierd",
    actions = {
      function() return require("formatter.filetypes.typescript").prettierd() end,
    },
  },
  treesitter = "typescript",
}
