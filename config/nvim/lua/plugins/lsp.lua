-- Keep LSP lightweight and quiet for code review:
-- 1. Disable `vue_ls` / `volar` (avoids Neovim 0.12 initialize RPC crash & lag).
-- 2. Disable inlay hints globally to reduce visual noise when reading TS/JS code.
return {
  {
    "neovim/nvim-lspconfig",
    optional = true,
    opts = {
      inlay_hints = { enabled = false },
      servers = {
        vue_ls = { enabled = false },
        volar = { enabled = false },
      },
    },
  },
}
