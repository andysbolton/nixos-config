return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    main = "nvim-treesitter",

    init = function()
      local ensure_installed = require("configs.util").get_treesitters()
      local default_treesitters = { "vimdoc", "vim", "markdown_inline", "toml" }

      for _, v in ipairs(default_treesitters) do
        table.insert(ensure_installed, v)
      end

      local already_installed = require("nvim-treesitter.config").get_installed()
      local parsers_to_install = vim
        .iter(ensure_installed)
        :filter(function(parser) return not vim.tbl_contains(already_installed, parser) end)
        :totable()

      if #parsers_to_install > 0 then require("nvim-treesitter").install(parsers_to_install) end

      vim.api.nvim_create_autocmd("FileType", {
        callback = function()
          -- Enable syntax highlighting
          pcall(vim.treesitter.start)

          -- Enable treesitter-based indentation
          vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    config = function()
      require("nvim-treesitter-textobjects").setup { select = { lookahead = true } }

      local select = require "nvim-treesitter-textobjects.select"
      vim.keymap.set(
        { "x", "o" },
        "af",
        function() select.select_textobject("@function.outer", "textobjects") end,
        { desc = "[A]round [f]unction" }
      )
      vim.keymap.set(
        { "x", "o" },
        "if",
        function() select.select_textobject("@function.inner", "textobjects") end,
        { desc = "[I]nside [f]unction" }
      )

      vim.keymap.set(
        { "x", "o" },
        "a=",
        function() select.select_textobject("@assignment.outer", "textobjects") end,
        { desc = "[A]round assignment [=]" }
      )
      vim.keymap.set(
        { "x", "o" },
        "i=",
        function() select.select_textobject("@assignment.inner", "textobjects") end,
        { desc = "[I]nside assignment [=]" }
      )
      vim.keymap.set(
        { "x", "o" },
        "a;",
        function() select.select_textobject("@statement.outer", "textobjects") end,
        { desc = "[A]round statement [;]" }
      )

      local swap = require "nvim-treesitter-textobjects.swap"
      vim.keymap.set("n", "<leader>a", function() swap.swap_next "@parameter.inner" end)
      vim.keymap.set("n", "<leader>A", function() swap.swap_previous "@parameter.inner" end)

      local move = require "nvim-treesitter-textobjects.move"
      vim.keymap.set(
        { "n", "x", "o" },
        "]f",
        function() move.goto_next_start("@function.outer", "textobjects") end,
        { desc = "Next [f]unction start" }
      )
      vim.keymap.set(
        { "n", "x", "o" },
        "[f",
        function() move.goto_previous_start("@function.outer", "textobjects") end,
        { desc = "Previous [f]unction start" }
      )
    end,
  },
}
