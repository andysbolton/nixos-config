return {
  "nvim-neotest/neotest",
  dependencies = {
    "nvim-neotest/nvim-nio",
    "nvim-lua/plenary.nvim",
    "nvim-treesitter/nvim-treesitter",
    "marilari88/neotest-vitest",
    "mfussenegger/nvim-dap", -- for "debug nearest" (strategy = "dap")
  },
  keys = {
    { "<leader>nn", function() require("neotest").run.run() end, desc = "Test: run [n]earest" },
    { "<leader>nf", function() require("neotest").run.run(vim.fn.expand "%") end, desc = "Test: run [f]ile" },
    { "<leader>nd", function() require("neotest").run.run { strategy = "dap" } end, desc = "Test: [d]ebug nearest" },
    { "<leader>ns", function() require("neotest").summary.toggle() end, desc = "Test: [s]ummary" },
    { "<leader>no", function() require("neotest").output.open { enter = true } end, desc = "Test: [o]utput" },
  },
  config = function()
    require("neotest").setup {
      adapters = { require "neotest-vitest" },
    }
  end,
}
