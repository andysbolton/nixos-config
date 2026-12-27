-- [nfnl] fnl/plugins/sc.fnl
local function _1_()
  local scnvim = require("scnvim")
  local map = scnvim.map
  local map_expr = scnvim.map_expr
  vim.env.QT_QPA_PLATFORM = "offscreen"
  return scnvim.setup({keymaps = {["<M-e>"] = map("editor.send_line", {"i", "n"})}, ["<C-e>"] = {map("editor.send_block", {"i", "n"}), map("editor.send_selection", {"x"})}, ["<CR>"] = map("postwin.toggle"), ["<M-CR>"] = map("postwin.toggle", {"i"}), ["<M-L>"] = map("postwin.clear", {"n", "i"}), ["<C-k>"] = map("signature.show", {"n", "i"}), ["<F12>"] = map("sclang.hard_stop", {"n", "x", "i"}), ["<leader>st"] = map("sclang.start"), ["<leader>sk"] = map("sclang.recompile"), ["<F1>"] = map_expr("s.boot"), ["<F2>"] = map_expr("s.meter")})
end
return {{"davidgranstrom/scnvim", config = _1_, ft = "supercollider"}}
