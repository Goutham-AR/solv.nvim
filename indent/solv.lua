if vim.b.did_indent then return end
vim.b.did_indent = 1

vim.bo.indentexpr = "v:lua.require'solv.indent'.expr()"
vim.bo.indentkeys = "0{,0},0),0],!^F,o,O,0=needs"
vim.b.undo_indent = "setlocal indentexpr< indentkeys<"
