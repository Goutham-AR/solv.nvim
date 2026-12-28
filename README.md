# solv.nvim

[Solv](https://github.com/Goutham-AR/solv) support for Neovim: `.slv` detection, highlighting, indentation, comment toggling with `gc`, `:SolvRun`, and Solv's language server.

- **Highlighting** of every keyword, `self`, the types `number`, `string`, `bool` and `any`, type names after `:` and `->`, escapes such as `\n` and `\u{1F600}` in strings (a wrong one is marked as an error), numbers like `2.5e-7`, and comments.
- **Language server**: for each `.slv` file it starts `solv lsp`, which gives the errors of `solv check` while you type, completion, the type of the name under the cursor (`K`), and go to definition, also into Solv's standard library. It uses Neovim's own LSP client: `vim.lsp.config` and `vim.lsp.enable` on Neovim 0.11 or later, and `vim.lsp.start` before that. The project's folder is the one with `.git` in it.
- **`:SolvRun`** saves the file and runs it in a split below. Running again reuses the split and stops a program that is still going.

## Options

| Option | Default | |
| --- | --- | --- |
| `path` | `"solv"`, from your `PATH` | The solv binary, for running and for the language server. `~` is your home folder. If it isn't found, Neovim says so once. |
| `lsp` | `true` | Whether to start the language server. |

## Install

1. Build Solv, which creates `bin/solv`:

   ```sh
   cd ~/Documents/dev/projects/solv
   cmake -S . -B build && cmake --build build
   ```

   Its `solv lsp` is the language server, so there is nothing else to install.

2. With lazy.nvim, create `~/.config/nvim/lua/plugins/solv.lua`:

   ```lua
   return {
     dir = "~/Documents/dev/projects/solv.nvim",
     ft = "solv",
     opts = { path = "~/Documents/dev/projects/solv/bin/solv" }, -- default: "solv", from your PATH
   }
   ```

3. Add `require("plugins.solv"),` to the list in `~/.config/nvim/init.lua`, and restart Neovim.

Without lazy.nvim, add the folder to your runtime path and call setup:

```lua
vim.opt.rtp:append("~/Documents/dev/projects/solv.nvim")
require("solv").setup({ path = "~/Documents/dev/projects/solv/bin/solv" })
```

`:checkhealth vim.lsp` shows whether the server is running, and `:LspInfo` too if you have nvim-lspconfig. Completion comes through your completion plugin, or `<C-x><C-o>` without one.

For a key to run the current file, add this to the table in step 2:

```lua
keys = { { "<leader>rr", "<cmd>SolvRun<CR>", ft = "solv", desc = "Run Solv file" } },
```

## Test

```sh
nvim --clean --cmd "set rtp^=." -l tests/run.lua
```

The tests of the language server use `../solv/bin/solv`, or the solv in `$SOLV`.
