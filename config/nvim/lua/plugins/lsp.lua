-- Disable `vue_ls` / `volar`: with newer Neovim + vue-language-server in Nuxt
-- monorepos, its `initialize` RPC fails (`vim/lsp/client.lua:582`) and slows down
-- opening `.vue` files. Treesitter Vue syntax highlighting remains fully active.
return {
  {
    "neovim/nvim-lspconfig",
    optional = true,
    opts = {
      servers = {
        vue_ls = { enabled = false },
        volar = { enabled = false },
      },
    },
  },
}
