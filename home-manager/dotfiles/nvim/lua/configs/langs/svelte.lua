return {
  name = "svelte",
  ft = { "svelte" },
  ls = {
    name = "svelte",
    settings = {},
  },
  formatter = {
    name = "svelte",
    actions = {
      function()
        vim.lsp.buf.format()
        return nil
      end,
    },
  },
  treesitter = "svelte",
}
