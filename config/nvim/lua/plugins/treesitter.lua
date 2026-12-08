return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "vue" })
    end,
    dependencies = {
      "windwp/nvim-ts-autotag",
      -- Setup autotag with default options.
      opts = {
        filetypes = { "html", "xml", "tsx", "vue" },
      },
    },
  },
}
