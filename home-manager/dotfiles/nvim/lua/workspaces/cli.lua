-- Headless workspace commands for the shell picker:
--   nvim -l workspaces/cli.lua list
--   nvim -l workspaces/cli.lua remove <TICKET>
local core = require "workspaces.core"
local cmd, ticket = _G.arg[1], _G.arg[2]

local ok, err = pcall(function()
  if cmd == "list" then
    for _, ws in ipairs(core.list()) do
      local line = ("%-12s"):format(ws.ticket)
      local f = io.open(core.farm_path(ws.ticket) .. "/.title")
      if f then
        line = line .. "  " .. vim.trim(f:read "*a")
        f:close()
      end
      if #ws.claimed > 0 then line = line .. "  ⎇ " .. table.concat(ws.claimed, " ") end
      io.stdout:write(line, "\n")
    end
  elseif cmd == "remove" and ticket then
    core.remove(ticket)
  else
    io.stderr:write "usage: cli.lua list | remove <TICKET>\n"
    os.exit(64)
  end
end)
if not ok then
  io.stderr:write(tostring(err) .. "\n")
  os.exit(1)
end
