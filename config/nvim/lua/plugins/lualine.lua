return {
  {
    "nvim-lualine/lualine.nvim",
    optional = true,
    event = "VeryLazy",
    opts = function(_, opts)
      -- Show relative file path in statusline so duplicate filenames (e.g., index.ts,
      -- README.md, handoff docs) are immediately distinguishable during review.
      opts.sections = opts.sections or {}
      opts.sections.lualine_c = opts.sections.lualine_c or {}
      for i, comp in ipairs(opts.sections.lualine_c) do
        if type(comp) == "table" and comp[1] == "filetype" then
          -- Keep filetype icon intact
        elseif type(comp) == "table" and comp[1] == "filename" then
          opts.sections.lualine_c[i] = { "filename", path = 1 }
        end
      end
    end,
  },
}
