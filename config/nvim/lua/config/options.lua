-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Keep context around cursor while reading/reviewing code and docs
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8

-- Automatically reload files modified externally (e.g., by coding agents)
vim.opt.autoread = true
vim.opt.updatetime = 500

-- Clean soft-wrapping for Markdown and prose
vim.opt.linebreak = true
vim.opt.breakindent = true

-- Higher-precision diffs for diffview.nvim and `nvim -d` (ignore whitespace count changes by default)
vim.opt.diffopt:append({ "linematch:60", "algorithm:histogram", "indent-heuristic", "iwhite" })
vim.opt.fillchars:append({ diff = "╱" })

-- Switch back to English input method asynchronously on leaving insert/cmdline mode
if vim.fn.executable("im-select") == 1 then
  local augroup = vim.api.nvim_create_augroup("AutoIMSelect", { clear = true })
  vim.api.nvim_create_autocmd({ "InsertLeave", "CmdlineLeave" }, {
    group = augroup,
    callback = function()
      vim.system({ "im-select", "com.apple.keylayout.ABC" })
    end,
  })
end
