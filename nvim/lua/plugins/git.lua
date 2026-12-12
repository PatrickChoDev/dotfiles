-- Neogit (Magit-like staging, commits, rebase, merge) and Diffview (side-by-side diffs,
-- merge conflicts) are configured on the first <leader>g keypress, not at startup.
local loaded = false
local function setup()
  if loaded then
    return
  end
  loaded = true

  require('neogit').setup {
    graph_style = 'unicode',
    integrations = {
      diffview = true,
      telescope = true,
    },
  }

  require('diffview').setup {
    enhanced_diff_hl = true,
    view = {
      merge_tool = {
        layout = 'diff3_mixed',
        disable_diagnostics = true,
      },
    },
  }
end

local function neogit(popup)
  return function()
    setup()
    require('neogit').open(popup and { popup } or nil)
  end
end

local function cmd(command)
  return function()
    setup()
    vim.cmd(command)
  end
end

-- Main git workflow entry points
vim.keymap.set('n', '<leader>gg', neogit(), { desc = '[G]it open Neo[G]it' })
vim.keymap.set('n', '<leader>gm', neogit 'merge', { desc = '[G]it [M]erge' })
vim.keymap.set('n', '<leader>gR', neogit 'rebase', { desc = '[G]it [R]ebase' })
vim.keymap.set('n', '<leader>gp', neogit 'push', { desc = '[G]it [P]ush' })
vim.keymap.set('n', '<leader>gl', neogit 'pull', { desc = '[G]it pul[L]' })

-- Diffview operations
vim.keymap.set('n', '<leader>gd', cmd 'DiffviewOpen', { desc = '[G]it [D]iff all changes' })
vim.keymap.set('n', '<leader>gD', cmd 'DiffviewClose', { desc = '[G]it [D]iff close' })
vim.keymap.set('n', '<leader>gh', cmd 'DiffviewFileHistory %', { desc = '[G]it file [H]istory' })
vim.keymap.set('n', '<leader>gH', cmd 'DiffviewFileHistory', { desc = '[G]it repo [H]istory' })
