-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
-- Add any additional autocmds here

vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("lazyvim_user_markdown", { clear = true }),
  pattern = { "gitcommit", "markdown", "markdown.mdx" },
  callback = function(ev)
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
    local is_diff = vim.wo.diff or vim.api.nvim_buf_get_name(ev.buf):match("^diffview://") ~= nil
    vim.opt_local.conceallevel = is_diff and 0 or 2
    vim.opt_local.spell = false
    -- Snacks indent draws a bright scope bar at column 0 in markdown, which
    -- reads as a stray artifact in the rendered view.
    vim.b.snacks_indent = false
  end,
})

-- Auto-refresh buffers when returning from external tools / coding agents
-- (avoids CursorHold polling while reading inside Neovim)
local autoread_group = vim.api.nvim_create_augroup("lazyvim_user_autoread", { clear = true })
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "TermClose" }, {
  group = autoread_group,
  callback = function()
    if vim.fn.mode() ~= "c" and vim.bo.buftype == "" then
      vim.cmd("silent! checktime")
    end
  end,
})
vim.api.nvim_create_autocmd("FileChangedShellPost", {
  group = autoread_group,
  callback = function()
    vim.notify("File updated on disk, buffer reloaded", vim.log.levels.INFO, { title = "AutoReload" })
  end,
})

-- High-contrast VS Code-style Diff highlights:
-- Left pane (Old/Index) = soft red line + bright red changed words
-- Right pane (New/Working Tree) = soft green line + bright green changed words
local function apply_diff_highlights()
  local hl = vim.api.nvim_set_hl

  -- Fallback built-in diff groups (`nvim -d`, etc.)
  hl(0, "DiffAdd", { bg = "#1b3629" })
  hl(0, "DiffDelete", { bg = "#351d24", fg = "#7a3b47" })
  hl(0, "DiffChange", { bg = "#242c44" })
  hl(0, "DiffText", { bg = "#3f5f94", bold = true })

  -- VS Code-style per-side Diffview groups (wired via `winhighlight` in diff.lua)
  hl(0, "DiffviewLeftChange", { bg = "#351d24" })
  hl(0, "DiffviewLeftText", { bg = "#6e2b38", bold = true })
  hl(0, "DiffviewRightAdd", { bg = "#1b3629" })
  hl(0, "DiffviewRightChange", { bg = "#1b3629" })
  hl(0, "DiffviewRightText", { bg = "#2b6e4d", bold = true })

  -- Subtle diagonal filler for missing lines on the opposite side
  hl(0, "DiffviewDiffAdd", { bg = "#1b3629" })
  hl(0, "DiffviewDiffDelete", { bg = "#351d24", fg = "#7a3b47" })
  hl(0, "DiffviewDiffAddAsDelete", { bg = "#351d24" })
  hl(0, "DiffviewDiffDeleteDim", { bg = "#1b1e2d", fg = "#3b4261" })
  hl(0, "DiffviewDiffChange", { bg = "#242c44" })
  hl(0, "DiffviewDiffText", { bg = "#3f5f94", bold = true })

  -- Crisp pane separator between file panel, left diff, and right diff
  hl(0, "WinSeparator", { fg = "#3b4261" })
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("lazyvim_user_diff_hl", { clear = true }),
  callback = apply_diff_highlights,
})
apply_diff_highlights()

-- Starting `nvim <dir>` (or `nvim .`) hands the directory to neo-tree, which
-- leaves the original empty buffer behind. It shows up in the bufferline as a
-- phantom `[No Name]` next to the file tree. Unlist it so the bufferline only
-- shows real files. The buffer itself stays alive, so the neo-tree pane keeps
-- its layout and opening a file still works normally.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("lazyvim_user_no_empty_buffer", { clear = true }),
  pattern = "neo-tree",
  once = true,
  callback = function()
    vim.schedule(function()
      local arg = vim.fn.argv(0)
      if arg == "" then
        return
      end
      local stats = vim.uv.fs_stat(arg)
      if not (stats and stats.type == "directory") then
        return
      end
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if
          vim.bo[buf].buflisted
          and vim.bo[buf].buftype == ""
          and vim.api.nvim_buf_get_name(buf) == ""
          and vim.api.nvim_buf_line_count(buf) == 1
          and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
        then
          vim.bo[buf].buflisted = false
        end
      end
    end)
  end,
})
