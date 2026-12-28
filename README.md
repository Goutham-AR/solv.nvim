# solv.nvim

[Solv](https://github.com/Goutham-AR/solv) support for Neovim 0.11 or later: `.slv` detection, highlighting, indentation, comment toggling with `gc`, and `:SolvRun`.

`:SolvRun` saves the file and runs it in a split below. Running again reuses the split and stops a program that is still going.

## Install

1. Build Solv, which creates `bin/solv`:

   ```sh
   cd ~/Documents/dev/projects/solv
   cmake -S . -B build && cmake --build build
   ```

2. With lazy.nvim, create `~/.config/nvim/lua/plugins/solv.lua`:

   ```lua
   return {
     dir = "~/Documents/dev/projects/solv.nvim",
     ft = "solv",
     opts = { path = "~/Documents/dev/projects/solv/bin/solv" }, -- default: "solv", from your PATH
   }
   ```

3. Add `require("plugins.solv"),` to the list in `~/.config/nvim/init.lua`, and restart Neovim.

For a key to run the current file, add this to the table in step 2:

```lua
keys = { { "<leader>rr", "<cmd>SolvRun<CR>", ft = "solv", desc = "Run Solv file" } },
```

## Test

```sh
nvim --clean --cmd "set rtp^=." -l tests/run.lua
```
