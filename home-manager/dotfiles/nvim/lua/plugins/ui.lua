return {
  {
    "akinsho/bufferline.nvim",
    version = "*",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      vim.keymap.set(
        "n",
        "<leader>bd",
        ":bp<bar>sp<bar>bn<bar>bd!<CR>",
        { desc = "Delete current buffer", silent = true }
      )
      vim.keymap.set(
        "n",
        "<leader>bdr",
        ":BufferLineCloseRight<cr>",
        { desc = "Delete buffers to the right", silent = true }
      )
      vim.keymap.set(
        "n",
        "<leader>bdl",
        ":BufferLineCloseLeft<cr>",
        { desc = "Delete buffers to the left", silent = true }
      )
      vim.keymap.set("n", "<leader>bdo", ":BufferLineCloseOthers<cr>", { desc = "Delete other buffers", silent = true })

      for i = 1, 15 do
        vim.keymap.set(
          "n",
          "<leader>bs" .. i,
          ":BufferLineGoToBuffer " .. i .. "<cr>",
          { desc = "[B]uffer: [s]et " .. i }
        )
        vim.keymap.set("n", "<leader>bd" .. i, function()
          for _, buf in pairs(require("bufferline.buffers").get_components(require "bufferline.state")) do
            if buf.ordinal == i then vim.cmd("bd! " .. buf.id) end
          end
        end, { desc = "[B]uffer: [d]elete " .. i })
      end

      require("bufferline").setup {
        options = {
          show_buffer_close_icons = false,
          indicator = {
            icon = "",
          },
          offsets = {
            {
              filetype = "neo-tree",
            },
            -- {
            --   filetype = "codecompanion_cli",
            -- },
          },
          ---@diagnostic disable-next-line: undefined-field
          numbers = function(opts) return string.format("%s (%s)", opts.ordinal, opts.id) end,
        },
      }
    end,
  },
  {
    -- TODO: figure out something longterm
    "andysbolton/modes.nvim",
    event = "VeryLazy",
    -- dir = "/home/andy/code/modes.nvim",
    branch = "window-scoped-cursorline",
    config = function()
      local modes = require "modes"
      modes.setup {}
    end,
  },
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    config = function()
      require("lualine").setup {
        extensions = { "lazy" },
        options = {
          icons_enabled = true,
          theme = vim.g.theme and vim.g.theme.lualine or "auto",
          disabled_filetypes = { "neo-tree" },
        },
        sections = {
          lualine_c = {
            {
              "filename",
              cond = function() return vim.bo.buftype ~= "terminal" end,
            },
          },
        },
      }
    end,
  },
  {
    -- Add indentation guides even on blank lines
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    event = "VeryLazy",
    opts = {
      indent = { char = "┊" },
    },
  },
  {
    "goolord/alpha-nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      local startify = require "alpha.themes.startify"
      startify.file_icons.provider = "devicons"
      require("alpha").setup(startify.config)
    end,
  },
  {
    "rcarriga/nvim-notify",
    event = "VeryLazy",
    config = function()
      require("notify").setup {
        stages = "fade_in_slide_out",
        timeout = 2500,
        icons = {
          ERROR = "",
          WARN = "",
          INFO = "",
          DEBUG = "",
          TRACE = "✎",
        },
        render = "wrapped-default",
        merge_duplicates = true,
      }
      vim.notify = require "notify"
    end,
  },
  {
    "mrjones2014/smart-splits.nvim",
    dependencies = {
      { "smart-splits-nvim/backend-tmux", main = "smart-splits-backend-tmux" },
    },
    opts = {
      mux = { backend = "smart-splits-backend-tmux" },
      move = { at_edge = "split" },
    },
    lazy = false,
    keys = {
      {
        "<A-h>",
        function() require("smart-splits").resize_left() end,
        mode = { "n", "t" },
      },
      {
        "<A-l>",
        function() require("smart-splits").resize_right() end,
        mode = { "n", "t" },
      },
      {
        "<A-k>",
        function() require("smart-splits").resize_up() end,
        mode = { "n", "t" },
      },
      {
        "<A-j>",
        function() require("smart-splits").resize_down() end,
        mode = { "n", "t" },
      },
      {
        "<leader><leader>h",
        function() require("smart-splits").swap_buf_left() end,
        mode = { "n", "t" },
        desc = "Swap buffer left",
      },
      {
        "<leader><leader>j",
        function() require("smart-splits").swap_buf_down() end,
        mode = { "n", "t" },
        desc = "Swap buffer down",
      },
      {
        "<leader><leader>k",
        function() require("smart-splits").swap_buf_up() end,
        mode = { "n", "t" },
        desc = "Swap buffer up",
      },
      {
        "<leader><leader>l",
        function() require("smart-splits").swap_buf_right() end,
        mode = { "n", "t" },
        desc = "Swap buffer right",
      },
      {
        "<C-h>",
        function() require("smart-splits").move_cursor_left() end,
        mode = { "n", "t" },
      },
      {
        "<C-j>",
        function() require("smart-splits").move_cursor_down() end,
        mode = { "n", "t" },
      },
      {
        "<C-k>",
        function() require("smart-splits").move_cursor_up() end,
        mode = { "n", "t" },
      },
      {
        "<C-l>",
        function() require("smart-splits").move_cursor_right() end,
        mode = { "n", "t" },
      },
    },
  },
  {
    "nvim-zh/colorful-winsep.nvim",
    config = {
      border = "rounded",
      animate = { enabled = false },
    },
    event = { "WinLeave" },
  },
  {
    "tadaa/vimade",
    opts = {
      recipe = { "minimalist", { animate = true } },
      fadelevel = 0.55,
      blocklist = {
        codecompanion = {
          buf_opts = { filetype = "codecompanion_cli" },
        },
      },
    },
  },
}
