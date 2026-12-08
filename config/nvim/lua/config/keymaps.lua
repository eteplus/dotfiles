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

-- Copy `relative/path:12` or `relative/path:12-35` for Agent feedback & PR review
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

-- Reliable Diffview keymaps registered on VeryLazy (after all plugins) so
-- Snacks or lazy key stubs cannot override or lose `<leader>gd` mid-session.
if not vim.g.vscode then
  local function resolve_git_root()
    local buf_dir = vim.fn.expand("%:p:h")
    if buf_dir ~= "" and vim.uv.fs_stat(buf_dir) then
      local root = vim.fs.root(buf_dir, ".git")
      if root then
        return root
      end
    end
    return vim.fs.root(vim.fn.getcwd(), ".git")
  end

  local function toggle_diffview()
    local ok, lib = pcall(require, "diffview.lib")
    if ok and lib.get_current_view() then
      vim.cmd("DiffviewClose")
      return
    end
    local root = resolve_git_root()
    if not root then
      vim.notify("Not inside a Git repository", vim.log.levels.WARN, { title = "Diffview" })
      return
    end
    vim.cmd(("DiffviewOpen -C=%s"):format(vim.fn.fnameescape(root)))
  end

  local function open_branch_diff()
    local root = resolve_git_root()
    if not root then
      vim.notify("Not inside a Git repository", vim.log.levels.WARN, { title = "Diffview" })
      return
    end
    local git_prefix = { "git", "-C", root }
    local default_branch = vim.fn.systemlist(vim.list_extend(vim.deepcopy(git_prefix), {
      "symbolic-ref",
      "--short",
      "refs/remotes/origin/HEAD",
    }))[1]
    if vim.v.shell_error == 0 and default_branch and default_branch ~= "" then
      vim.cmd(("DiffviewOpen -C=%s %s...HEAD"):format(vim.fn.fnameescape(root), default_branch))
      return
    end
    for _, candidate in ipairs({ "main", "master" }) do
      vim.fn.system(vim.list_extend(vim.deepcopy(git_prefix), { "rev-parse", "--verify", candidate }))
      if vim.v.shell_error == 0 then
        vim.cmd(("DiffviewOpen -C=%s %s...HEAD"):format(vim.fn.fnameescape(root), candidate))
        return
      end
    end
    vim.cmd(("DiffviewOpen -C=%s HEAD~1"):format(vim.fn.fnameescape(root)))
  end

  keymap.set("n", "<leader>gd", toggle_diffview, { desc = "Diffview: Toggle Working Tree" })
  keymap.set("n", "<leader>gD", open_branch_diff, { desc = "Diffview: Branch vs Main" })
  keymap.set("n", "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", { desc = "Diffview: Current File History" })
  keymap.set("n", "<leader>gH", "<cmd>DiffviewFileHistory<cr>", { desc = "Diffview: Repo History" })
  keymap.set("n", "<leader>gq", "<cmd>DiffviewClose<cr>", { desc = "Diffview: Close" })
end

keymap.set("i", "<C-【>", "<Esc>", { noremap = true, silent = true })
