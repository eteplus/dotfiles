-- Dedicated Git Diff & Code Review workflow
-- `diffview.nvim` is strictly lazy-loaded on command/keys (0ms startup cost).

local function open_branch_diff()
  local default_branch = vim.fn.systemlist("git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null")[1]
  if default_branch and default_branch ~= "" then
    vim.cmd("DiffviewOpen " .. default_branch .. "...HEAD")
    return
  end
  for _, candidate in ipairs({ "main", "master" }) do
    vim.fn.system({ "git", "rev-parse", "--verify", candidate })
    if vim.v.shell_error == 0 then
      vim.cmd("DiffviewOpen " .. candidate .. "...HEAD")
      return
    end
  end
  vim.cmd("DiffviewOpen HEAD~1")
end

return {
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory", "DiffviewRefresh" },
    keys = {
      { "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Diffview: Working Tree" },
      { "<leader>gD", open_branch_diff, desc = "Diffview: Branch vs Main" },
      { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "Diffview: Current File History" },
      { "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "Diffview: Repo History" },
      { "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Diffview: Close" },
    },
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
          vim.opt_local.foldenable = false
          if vim.diagnostic.is_enabled({ bufnr = bufnr }) then
            vim.b[bufnr].diffview_diag_muted = true
            vim.diagnostic.enable(false, { bufnr = bufnr })
          end
        end,
        view_enter = function()
          for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
            if vim.wo[win].diff then
              local bufnr = vim.api.nvim_win_get_buf(win)
              if vim.diagnostic.is_enabled({ bufnr = bufnr }) then
                vim.b[bufnr].diffview_diag_muted = true
                vim.diagnostic.enable(false, { bufnr = bufnr })
              end
            end
          end
        end,
        view_leave = function()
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
        },
        file_panel = {
          { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } },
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
