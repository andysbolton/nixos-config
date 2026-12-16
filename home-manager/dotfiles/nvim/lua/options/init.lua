-- [nfnl] fnl/options/init.fnl
vim.o.hlsearch = true
vim.wo.number = true
vim.wo.relativenumber = true
vim.o.mouse = "a"
vim.o.clipboard = "unnamedplus"
if (os.getenv("SSH_TTY") or os.getenv("SSH_CONNECTION")) then
  local osc52 = require("vim.ui.clipboard.osc52")
  local paste
  local function _1_()
    return {vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("")}
  end
  paste = _1_
  vim.g.clipboard = {name = "OSC 52", copy = {["+"] = osc52.copy("+"), ["*"] = osc52.copy("*")}, paste = {["+"] = paste, ["*"] = paste}}
else
end
do
  local system_open = vim.ui.open
  local function _3_(path, opt)
    local uri, line = path:match("^(file://[^#]*)#?L?(%d*)$")
    if uri then
      if (vim.api.nvim_win_get_config(0).relative ~= "") then
        vim.api.nvim_win_close(0, false)
      else
      end
      vim.cmd.edit(vim.fn.fnameescape(vim.uri_to_fname(uri)))
      if (line ~= "") then
        vim.api.nvim_win_set_cursor(0, {tonumber(line), 0})
      else
      end
      return nil
    else
      return system_open(path, opt)
    end
  end
  vim.ui.open = _3_
end
vim.o.breakindent = true
vim.o.guicursor = (vim.o.guicursor .. ",a:blinkwait700-blinkoff400-blinkon250")
vim.o.undofile = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.wo.signcolumn = "auto:2"
vim.o.updatetime = 250
vim.o.timeout = true
vim.o.timeoutlen = 500
vim.o.completeopt = "menuone,noselect"
vim.o.termguicolors = true
vim.o.splitbelow = true
vim.o.splitright = true
vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.softtabstop = 4
vim.o.expandtab = true
vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.o.foldlevelstart = 99
vim.o.foldcolumn = "1"
vim.o.autoread = true
local function _7_()
  if ((vim.fn.mode() ~= "c") and (vim.bo.buftype ~= "nofile")) then
    return vim.cmd("checktime")
  else
    return nil
  end
end
vim.api.nvim_create_autocmd({"BufEnter", "CursorHold", "CursorHoldI", "FocusGained"}, {pattern = {"*"}, callback = _7_, desc = "Reload buffer on focus/hold unless in command-line window"})
vim.opt.list = true
vim.opt.listchars:append({extends = "\226\128\186", precedes = "\226\128\185", eol = "\226\143\142", trail = "\194\183", nbsp = "\226\142\181", space = " "})
vim.o.scrolloff = 1
vim.o.sidescrolloff = 2
vim.opt.display:append("truncate")
vim.o.mousemoveevent = true
vim.fileformats = "unix"
vim.o.showmode = false
return nil
