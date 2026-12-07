-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

local keymap = vim.keymap

if vim.g.vscode then
  keymap.set({ "n", "v" }, "gcc", [[<cmd>call VSCodeNotify('editor.action.commentLine')<cr>]], { silent = true })
  -- keymap.set({ "n", "v", "x" }, "<space>", [[<cmd>call VSCodeNotify('whichkey.show')<cr>]], { silent = true })
  keymap.set("n", "u", [[<cmd>call VSCodeNotify('undo')<cr>]], { silent = true })
  keymap.set("n", "<Esc>", "<Esc>:noh<CR>", { noremap = true, silent = true })
  -- <leader>fr/fa/fn below are set unconditionally and win in VSCode mode
  -- too: they copy via the system clipboard register, same end result as
  -- VSCodeNotify('copyRelativeFilePath'/'copyFilePath').
end

-- Copy file paths to the system clipboard
local function copy_path(expr, label)
  return function()
    local path = vim.fn.expand(expr)
    vim.fn.setreg("+", path)
    vim.notify(("Copied %s: %s"):format(label, path), vim.log.levels.INFO)
  end
end

-- Get current line or visual selection range (works in both Normal and Visual mode)
local function get_line_range()
  local mode = vim.fn.mode()
  local start_line, end_line
  if mode:match("[vV\22]") then
    start_line = vim.fn.line("v")
    end_line = vim.fn.line(".")
    if start_line > end_line then
      start_line, end_line = end_line, start_line
    end
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
  else
    start_line = vim.fn.line(".")
    end_line = start_line
  end
  return start_line, end_line
end

-- Copy `relative/path:L12` or `relative/path:L12-L35` for Agent feedback & PR review
local function copy_location(with_snippet)
  return function()
    local rel = vim.fn.expand("%:p:.")
    local start_line, end_line = get_line_range()
    local loc = start_line == end_line and ("%s:%d"):format(rel, start_line)
      or ("%s:%d-%d"):format(rel, start_line, end_line)

    local payload = loc
    if with_snippet then
      local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
      local ft = vim.bo.filetype
      payload = ("`%s`\n```%s\n%s\n```"):format(loc, ft, table.concat(lines, "\n"))
    end

    vim.fn.setreg("+", payload)
    vim.notify(("Copied %s"):format(with_snippet and ("snippet " .. loc) or loc), vim.log.levels.INFO)
  end
end

keymap.set("n", "<leader>fr", copy_path("%:p:.", "relative path"), { desc = "Copy Relative Path" })
keymap.set("n", "<leader>fa", copy_path("%:p", "absolute path"), { desc = "Copy Absolute Path" })
keymap.set("n", "<leader>fn", copy_path("%:t", "file name"), { desc = "Copy File Name" })
keymap.set({ "n", "v" }, "<leader>fl", copy_location(false), { desc = "Copy Path + Line(s) (Agent)" })
keymap.set({ "n", "v" }, "<leader>fL", copy_location(true), { desc = "Copy Path + Line(s) + Snippet" })

keymap.set("i", "<C-【>", "<Esc>", { noremap = true, silent = true })
