return {
  {
    "jpalardy/vim-slime",
    init = function()
      vim.g.slime_target = "neovim"
      vim.g.slime_suggest_default = 1
      vim.g.slime_no_mappings = 1

      -- nix repl evaluates each complete line, so a selection whose next line starts with `|>` would be cut short.
      vim.cmd [[
        function! SlimeOverride_EscapeText_nix(text)
          return substitute(a:text, "\n", " ", "g") . "\n"
        endfunction
      ]]
    end,
    keys = {
      { "<leader>is", "<Plug>SlimeRegionSend", mode = "x", desc = "Send selection to REPL" },
      { "<leader>ip", "<Plug>SlimeParagraphSend", desc = "Send paragraph to REPL" },
      { "<leader>il", "<Plug>SlimeLineSend", desc = "Send line to REPL" },
      { "<leader>im", "<Plug>SlimeMotionSend", desc = "Send motion to REPL" },
    },
  },
}
