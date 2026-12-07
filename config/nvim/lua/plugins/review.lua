-- Code & Agent Document Review ergonomics
return {
  -- Sticky scope header: keeps current function / class / Markdown heading pinned
  -- at the top while scrolling long files. Uses `topline` mode so it only updates
  -- on scroll instead of every cursor move, and skips Diff windows.
  {
    "nvim-treesitter/nvim-treesitter-context",
    event = "LazyFile",
    opts = {
      enable = true,
      max_lines = 3,
      min_window_height = 20,
      mode = "topline",
      trim_scope = "outer",
      on_attach = function()
        return not vim.wo.diff
      end,
    },
    keys = {
      {
        "<leader>ut",
        function()
          require("treesitter-context").toggle()
        end,
        desc = "Toggle Treesitter Context (Sticky Header)",
      },
    },
  },

  -- Disable smooth scroll & UI animations for instant, snappy response,
  -- sync ignore patterns to Snacks Picker, and release `<leader>gd`/`<leader>gD`
  -- so `diffview.nvim` owns those keymaps.
  {
    "folke/snacks.nvim",
    optional = true,
    keys = {
      { "<leader>gd", false },
      { "<leader>gD", false },
    },
    opts = {
      animate = { enabled = false },
      scroll = { enabled = false },
      picker = {
        hidden = true,
        exclude = {
          ".git",
          "dist",
          "build",
          "node_modules",
          "pnpm-lock.yaml",
        },
      },
    },
  },
}
