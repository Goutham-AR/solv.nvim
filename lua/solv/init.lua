local M = {}

local config = { path = "solv", lsp = true }
local output -- the buffer of the last run
local enabled -- whether the language server is set up for 0.11 and later
local missing -- the path of solv already said to be missing

function M.setup(opts)
  config = vim.tbl_extend("force", config, opts or {})
  if enabled then
    enabled = false
    vim.lsp.enable("solv", false) -- set up again, with the new options
    M.lsp()
  end
end

local function lsp_options()
  return {
    cmd = { vim.fs.normalize(config.path), "lsp" },
    filetypes = { "solv" },
    root_markers = { ".git" },
  }
end

--- Starts `solv lsp` for Solv buffers, or tells you once that solv isn't there.
--- `buf` is used before Neovim 0.11, which has no vim.lsp.enable().
function M.lsp(buf)
  if not config.lsp then return end
  local solv = vim.fs.normalize(config.path)
  if vim.fn.executable(solv) == 0 then
    if missing ~= solv then
      missing = solv
      vim.notify(
        ("solv.nvim: can't start the language server, because %s isn't found. Set `path` in the plugin's options to your solv binary"):format(solv),
        vim.log.levels.WARN
      )
    end
    return
  end
  if vim.lsp.config and vim.lsp.enable then
    if enabled then return end
    enabled = true
    vim.lsp.config("solv", lsp_options())
    vim.lsp.enable("solv")
  elseif buf then
    local options = lsp_options()
    local file = vim.api.nvim_buf_get_name(buf)
    options.name = "solv"
    options.root_dir = vim.fs.root and vim.fs.root(buf, options.root_markers)
      or vim.fs.dirname(vim.fs.find(options.root_markers, { path = file, upward = true })[1] or file)
    vim.lsp.start(options, { bufnr = buf })
  end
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
