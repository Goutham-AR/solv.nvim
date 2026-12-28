if vim.b.did_ftplugin then return end
vim.b.did_ftplugin = 1

local opt = vim.opt_local
opt.commentstring = "// %s"
opt.comments = "://"
opt.formatoptions:remove("t")
opt.formatoptions:append("croql")
opt.expandtab = true
opt.shiftwidth = 2
opt.softtabstop = 2

vim.api.nvim_buf_create_user_command(0, "SolvRun", function() require("solv").run() end, {
  desc = "Save this file and run it with solv",
})

require("solv").lsp(vim.api.nvim_get_current_buf())

vim.b.undo_ftplugin = "setlocal commentstring< comments< formatoptions< expandtab< shiftwidth< softtabstop<"
  .. " | silent! delcommand -buffer SolvRun"
