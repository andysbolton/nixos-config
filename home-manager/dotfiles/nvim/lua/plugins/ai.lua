local function cli(...)
  local args = { ... }
  return function() require("codecompanion").cli(unpack(args)) end
end

local function cli_exists()
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[b].filetype == "codecompanion_cli" then return true end
  end
  return false
end

return {
  {
    "olimorris/codecompanion.nvim",
    keys = {
      {
        "<leader>at",
        function()
          if cli_exists() then
            require("codecompanion").toggle_cli()
          else
            cli { resume = true }()
          end
        end,
        silent = true,
        desc = "[A]I: [T]oggle Code Companion",
      },
      -- Work sessions never run in the bare root; route through a workspace
      -- farm instead (which carries the shared auto-memory settings).
      {
        "<leader>aw",
        function()
          if vim.uv.cwd() == require("workspaces.core").root() then
            return vim.notify(
              "workspaces: open one from the launcher (workspaces) — claude does not run in the root",
              vim.log.levels.WARN
            )
          end
          require("codecompanion").toggle_cli()
        end,
        silent = true,
        desc = "[A]I: claude in [w]orkspace",
      },
      {
        "<leader>aa",
        cli { prompt = true },
        mode = { "n", "v" },
        silent = true,
        desc = "[A]I: [a]sk (compose prompt)",
      },
      {
        "<leader>ab",
        cli("#{this}", { focus = false }),
        mode = { "n", "v" },
        silent = true,
        desc = "[A]I: send [b]uffer/selection as context",
      },
      {
        "<leader>af",
        cli("Fix these diagnostics: #{diagnostics}", { focus = false, submit = true }),
        silent = true,
        desc = "[A]I: [f]ix diagnostics",
      },
      {
        "<leader>ae",
        cli("Explain #{this}", { prompt = true }),
        mode = "v",
        silent = true,
        desc = "[A]I: [e]xplain selection",
      },
      {
        "<leader>ao",
        cli("#{terminal}", { focus = false }),
        silent = true,
        desc = "[A]I: send terminal [o]utput",
      },
    },
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
      {
        "MeanderingProgrammer/render-markdown.nvim",
        ft = { "markdown", "codecompanion" },
      },
      "ravitemer/codecompanion-history.nvim",
    },
    config = function()
      local function turn_off_line_numbers(buf)
        local win = vim.fn.bufwinid(buf)
        if win ~= -1 then
          vim.wo[win].number = false
          vim.wo[win].relativenumber = false
        end
      end

      vim.api.nvim_create_autocmd("User", {
        pattern = "CodeCompanionChatOpened",
        callback = function(args) turn_off_line_numbers(args.data.bufnr) end,
      })

      vim.api.nvim_create_autocmd("User", {
        pattern = "CodeCompanionCLIOpened",
        callback = function(args)
          turn_off_line_numbers(args.buf)
          vim.cmd "startinsert"
          vim.api.nvim_create_autocmd("BufEnter", {
            callback = function() vim.cmd "startinsert" end,
            buffer = args.data.bufnr,
          })
        end,
      })

      require("codecompanion").setup {
        opts = {
          log_level = "DEBUG",
        },
        tools = {
          ["insert_edit_into_file"] = {
            opts = {
              require_approval_before = {
                buffer = true,
                file = true,
              },
            },
          },
        },
        extensions = {
          history = {
            enabled = true,
          },
        },
        adapters = {
          acp = {
            claude_code = function()
              return require("codecompanion.adapters").extend("claude_code", {
                commands = {
                  default = {
                    "claude-code-acp",
                  },
                  yolo = {
                    "claude-code-acp",
                    "--yolo",
                  },
                },
              })
            end,
          },
        },
        -- interactions = {
        --   background = { adapter = { name = "opencode" } },
        --   chat = {
        --     tools = { opts = { auto_submit_errors = true } },
        --     adapter = { name = "claude_code" },
        --   },
        --   inline = { adapter = "opencode" },
        --   cmd = { adapter = "opencode" },
        --   cli = {
        --     agent = "opencode",
        --     agents = {
        --       opencode = {
        --         cmd = "opencode",
        --         args = {},
        --         description = "OpenCode CLI",
        --         provider = "terminal",
        --       },
        --     },
        --   },
        -- },
        interactions = {
          cli = {
            agent = "claude_code",
            agents = {
              claude_code = {
                -- Hide tmux: claude's tmux-wrapped OSC 52 prints as text in nvim's
                -- terminal (anthropics/claude-code#109200).
                cmd = "env",
                args = { "-u", "TMUX", "claude" },
                resume_args = { "--continue" },
                description = "Claude Code CLI",
                provider = "terminal",
              },
            },
          },
        },
        display = {
          cli = {
            window = {
              layout = "vertical",
              full_height = false,
              width = 0.375,
            },
          },
        },
      }
    end,
  },
  -- {
  --   "milanglacier/minuet-ai.nvim",
  --   event = "InsertEnter",
  --   config = function()
  --     local api_key
  --     require("minuet").setup {
  --       provider = "codestral",
  --       provider_options = {
  --         codestral = {
  --           -- Called on every request, so read the key file once.
  --           api_key = function()
  --             if not api_key then
  --               local file = io.open(vim.fn.expand "~/.config/minuet/codestral-key")
  --               api_key = file and vim.trim(file:read "*a") or ""
  --               if file then file:close() end
  --             end
  --             return api_key
  --           end,
  --           optional = {
  --             max_tokens = 256,
  --             stop = { "\n\n" },
  --           },
  --         },
  --       },
  --       virtualtext = {
  --         auto_trigger_ft = { "*" },
  --         auto_trigger_ignore_ft = { "neo-tree-popup", "TelecopePrompt" },
  --         keymap = {
  --           accept = "<A-N>",
  --           accept_line = "<A-n>",
  --           accept_n_lines = "<A-z>",
  --           prev = "<A-[>",
  --           next = "<A-]>",
  --           dismiss = "<A-q>",
  --         },
  --       },
  --     }
  --   end,
  -- },
}
