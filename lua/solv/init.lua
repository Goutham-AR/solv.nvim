local M = {}

local config = { path = "solv" }
local output -- the buffer of the last run

function M.setup(opts)
  config = vim.tbl_extend("force", config, opts or {})
end

--- Saves the current file and runs it in a split below, which later runs reuse.
function M.run()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" then
    vim.notify("Save this file before running it", vim.log.levels.ERROR)
    return
  end
  local solv = vim.fs.normalize(config.path)
  if vim.fn.executable(solv) == 0 then
    vim.notify(("Can't run %s. Set `path` in the plugin's options to your solv binary"):format(solv), vim.log.levels.ERROR)
    return
  end
  vim.cmd("silent update")

  local win = output and vim.fn.bufwinid(output) or -1
  output = vim.api.nvim_create_buf(false, true)
  vim.bo[output].bufhidden = "wipe" -- also stops a program that is still running
  if win == -1 then
    vim.api.nvim_open_win(output, false, { split = "below", height = 12 })
    win = vim.fn.bufwinid(output)
  else
    vim.api.nvim_win_set_buf(win, output)
  end
  vim.api.nvim_win_call(win, function()
    vim.fn.jobstart({ solv, file }, { term = true })
    vim.cmd("normal! G") -- follow the output
  end)
end

return M
