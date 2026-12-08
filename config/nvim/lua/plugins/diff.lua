-- Dedicated Git Diff & Code Review workflow
-- `diffview.nvim` is strictly lazy-loaded on command (0ms startup cost).
-- Keymaps (`<leader>gd`, `<leader>gD`, etc.) are registered in `lua/config/keymaps.lua`
-- on `VeryLazy` so plugin load order or lazy key stubs cannot drop them.

local function toggle_ignore_whitespace()
  local opts = vim.opt.diffopt:get()
  if vim.tbl_contains(opts, "iwhite") then
    vim.opt.diffopt:remove("iwhite")
    vim.notify("Diff: Ignore whitespace OFF", vim.log.levels.INFO, { title = "Diffview" })
  else
    vim.opt.diffopt:append("iwhite")
    vim.notify("Diff: Ignore whitespace ON", vim.log.levels.INFO, { title = "Diffview" })
  end
  vim.cmd("diffupdate")
end

-- Enhance `X` in Diffview's file panel:
-- - On a single file: run Diffview's native `restore_entry`.
-- - On a directory node: prompt for confirmation, then restore the whole directory.
local function restore_entry_or_dir()
  local ok_lib, lib = pcall(require, "diffview.lib")
  local ok_act, actions = pcall(require, "diffview.actions")
  if not (ok_lib and ok_act) then
    return
  end

  local view = lib.get_current_view()
  local panel = view and view.panel
  local item = panel and panel.get_item_at_cursor and panel:get_item_at_cursor()

  -- Single file (or unknown node): fall back to native Diffview behavior
  if not (item and type(item.collapsed) == "boolean" and item.path and item.path ~= "") then
    actions.restore_entry()
    return
  end

  local toplevel = view.adapter and view.adapter.ctx and view.adapter.ctx.toplevel
  if not toplevel or toplevel == "" then
    vim.notify("Unable to resolve Git repository root", vim.log.levels.ERROR, { title = "Diffview" })
    return
  end

  local dir_path = item.path
  local choice = vim.fn.confirm(
    ("Restore all changes under directory '%s'?"):format(dir_path),
    "&Tracked only\n&All (incl. untracked)\n&Cancel",
    3
  )
  if choice == 0 or choice == 3 then
    return
  end

  local res = vim.system({ "git", "-C", toplevel, "restore", "--staged", "--worktree", "--", dir_path }):wait()
  if res.code ~= 0 and choice == 1 then
    vim.notify(res.stderr ~= "" and res.stderr or "git restore failed", vim.log.levels.ERROR, { title = "Diffview" })
    return
  end

  if choice == 2 then
    local clean = vim.system({ "git", "-C", toplevel, "clean", "-fd", "--", dir_path }):wait()
    if clean.code ~= 0 then
      vim.notify(
        clean.stderr ~= "" and clean.stderr or "git clean failed",
        vim.log.levels.ERROR,
        { title = "Diffview" }
      )
      return
    end
  end

  vim.cmd("DiffviewRefresh")
  vim.notify(("Restored directory: %s"):format(dir_path), vim.log.levels.INFO, { title = "Diffview" })
end

return {
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory", "DiffviewRefresh" },
    init = function()
      -- Never start LSP servers for Diffview's virtual `diffview://` buffers or
      -- buffers currently shown in a diff window: eliminates LSP init errors and
      -- makes jumping across changed files in Diffview instantaneous.
      local orig_lsp_start = vim.lsp.start
      vim.lsp.start = function(config, opts)
        local bufnr = (opts and opts.bufnr) or vim.api.nvim_get_current_buf()
        if vim.api.nvim_buf_is_valid(bufnr) then
          if vim.api.nvim_buf_get_name(bufnr):match("^diffview://") then
            return nil
          end
          local win = vim.fn.bufwinid(bufnr)
          if win ~= -1 and vim.wo[win].diff then
            return nil
          end
        end
        return orig_lsp_start(config, opts)
      end
    end,
    opts = {
      enhanced_diff_hl = true,
      use_icons = true,
      view = {
        default = {
          layout = "diff2_horizontal",
          winbar_info = true,
        },
        merge_tool = {
          layout = "diff3_mixed",
        },
        file_history = {
          layout = "diff2_horizontal",
          winbar_info = true,
        },
      },
      file_panel = {
        listing_style = "tree",
        win_config = {
          position = "left",
          width = 36,
        },
      },
      hooks = {
        diff_buf_read = function(bufnr)
          -- Disable noisy/heavy decorations inside Diff panes for snappy scrolling
          vim.b[bufnr].snacks_indent = false
          if vim.diagnostic.is_enabled({ bufnr = bufnr }) then
            vim.b[bufnr].diffview_diag_muted = true
            vim.diagnostic.enable(false, { bufnr = bufnr })
          end
        end,
        diff_buf_win_enter = function(bufnr, winid, ctx)
          -- VS Code-like clean Diff window ergonomics
          local is_markdown = vim.bo[bufnr].filetype == "markdown" or vim.bo[bufnr].filetype == "markdown.mdx"
          vim.wo[winid].wrap = is_markdown
          vim.wo[winid].number = true
          vim.wo[winid].relativenumber = false
          vim.wo[winid].signcolumn = "no"
          vim.wo[winid].statuscolumn = ""
          vim.wo[winid].foldenable = false
          -- Highlight only the current line number (clean gutter marker, no horizontal line over diff colors)
          vim.wo[winid].cursorline = true
          vim.wo[winid].cursorlineopt = "number"
          vim.wo[winid].conceallevel = 0
          vim.schedule(function()
            if vim.api.nvim_win_is_valid(winid) and vim.wo[winid].diff then
              vim.wo[winid].conceallevel = 0
            end
          end)

          -- Left pane ("a") = Red (Old/Removed), Right pane ("b") = Green (New/Added)
          if ctx and ctx.symbol == "a" then
            vim.wo[winid].winhighlight = table.concat({
              "DiffAdd:DiffviewLeftChange",
              "DiffChange:DiffviewLeftChange",
              "DiffText:DiffviewLeftText",
              "DiffDelete:DiffviewDiffDeleteDim",
            }, ",")
          elseif ctx and ctx.symbol == "b" then
            vim.wo[winid].winhighlight = table.concat({
              "DiffAdd:DiffviewRightAdd",
              "DiffChange:DiffviewRightChange",
              "DiffText:DiffviewRightText",
              "DiffDelete:DiffviewDiffDeleteDim",
            }, ",")
          end

          -- Override LazyVim's Treesitter `]c`/`[c` (class jump) inside Diff panes
          -- and bind ergonomic `<C-n>`/`<C-p>` with a high-contrast 350ms amber pulse + boundary hint.
          local pulse_ns = vim.api.nvim_create_namespace("diffview_hunk_pulse")
          vim.api.nvim_set_hl(0, "DiffviewHunkPulse", { bg = "#6b4f1d", fg = "#fff4d6", bold = true })
          local function flash_current_line()
            local cur_buf = vim.api.nvim_get_current_buf()
            local row = vim.api.nvim_win_get_cursor(0)[1] - 1
            vim.api.nvim_buf_clear_namespace(cur_buf, pulse_ns, 0, -1)
            vim.api.nvim_buf_set_extmark(cur_buf, pulse_ns, row, 0, {
              end_row = row + 1,
              hl_group = "DiffviewHunkPulse",
              hl_eol = true,
              priority = 5000,
            })
            vim.defer_fn(function()
              if vim.api.nvim_buf_is_valid(cur_buf) then
                vim.api.nvim_buf_clear_namespace(cur_buf, pulse_ns, 0, -1)
              end
            end, 350)
          end

          local function jump_hunk(diff_cmd, gs_dir)
            return function()
              if vim.wo.diff then
                local before = vim.api.nvim_win_get_cursor(0)[1]
                pcall(vim.cmd, "normal! " .. diff_cmd .. "zz")
                local after = vim.api.nvim_win_get_cursor(0)[1]
                flash_current_line()
                if after == before then
                  local msg = gs_dir == "next" and "已到本文件最后一处改动（按 Tab 看下一个文件）"
                    or "已到本文件第一处改动（按 Shift-Tab 看上一个文件）"
                  vim.notify(msg, vim.log.levels.INFO, { title = "Diffview" })
                end
              else
                local ok, gs = pcall(require, "gitsigns")
                if ok then
                  gs.nav_hunk(gs_dir)
                end
              end
            end
          end
          vim.keymap.set("n", "]c", jump_hunk("]c", "next"), { buffer = bufnr, silent = true, desc = "Next Diff Hunk" })
          vim.keymap.set("n", "[c", jump_hunk("[c", "prev"), { buffer = bufnr, silent = true, desc = "Prev Diff Hunk" })
          vim.keymap.set("n", "]h", jump_hunk("]c", "next"), { buffer = bufnr, silent = true, desc = "Next Diff Hunk" })
          vim.keymap.set("n", "[h", jump_hunk("[c", "prev"), { buffer = bufnr, silent = true, desc = "Prev Diff Hunk" })
          vim.keymap.set("n", "<C-n>", jump_hunk("]c", "next"), { buffer = bufnr, silent = true, desc = "Next Diff Hunk" })
          vim.keymap.set("n", "<C-p>", jump_hunk("[c", "prev"), { buffer = bufnr, silent = true, desc = "Prev Diff Hunk" })
        end,
        view_enter = function()
          -- Disable render-markdown while inside the Diffview tab so already-open
          -- Markdown buffers on the right pane stay raw and unconcealed.
          local ok_rm, rm = pcall(require, "render-markdown")
          if ok_rm then
            rm.disable()
          end
          for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
            if vim.wo[win].diff then
              vim.wo[win].conceallevel = 0
              local bufnr = vim.api.nvim_win_get_buf(win)
              if vim.diagnostic.is_enabled({ bufnr = bufnr }) then
                vim.b[bufnr].diffview_diag_muted = true
                vim.diagnostic.enable(false, { bufnr = bufnr })
              end
            end
          end
        end,
        view_leave = function()
          local ok_rm, rm = pcall(require, "render-markdown")
          if ok_rm then
            rm.enable()
          end
          for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_valid(bufnr) and vim.b[bufnr].diffview_diag_muted then
              vim.b[bufnr].diffview_diag_muted = nil
              if not vim.api.nvim_buf_get_name(bufnr):match("^diffview://") then
                vim.diagnostic.enable(true, { bufnr = bufnr })
              end
            end
          end
        end,
      },
      keymaps = {
        view = {
          { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } },
          { "n", "<leader>gi", toggle_ignore_whitespace, { desc = "Diffview: Toggle Ignore Whitespace" } },
        },
        file_panel = {
          { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } },
          { "n", "<leader>gi", toggle_ignore_whitespace, { desc = "Diffview: Toggle Ignore Whitespace" } },
          { "n", "X", restore_entry_or_dir, { desc = "Restore entry or directory" } },
        },
        file_history_panel = {
          { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } },
        },
      },
    },
  },

  -- Enhance LazyVim's built-in gitsigns for inline code review.
  -- Inline blame is off by default (avoids spawning `git blame` on every line stop);
  -- toggle on demand with `<leader>gb`.
  {
    "lewis6991/gitsigns.nvim",
    optional = true,
    keys = {
      { "<leader>gw", "<cmd>Gitsigns toggle_word_diff<cr>", desc = "Git: Toggle Word Diff" },
      { "<leader>gb", "<cmd>Gitsigns toggle_current_line_blame<cr>", desc = "Git: Toggle Inline Blame" },
    },
    opts = {
      current_line_blame = false,
      current_line_blame_opts = {
        virt_text = true,
        virt_text_pos = "eol",
        delay = 300,
        ignore_whitespace = true,
      },
      current_line_blame_formatter = "  <author>, <author_time:%R> · <summary>",
    },
  },
}
