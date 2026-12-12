-- Tab-related keymaps

local M = {}

function M.setup()
  local tab_utils = require 'core.utils.tab'

  -- Tab operations
  vim.keymap.set('n', '<leader>tn', ':tabnew<CR>', { silent = true, desc = '[T]ab [N]ew' })
  vim.keymap.set('n', '<leader>tc', ':tabclose<CR>', { silent = true, desc = '[T]ab [C]lose' })

  -- Tab navigation
  vim.keymap.set('n', '<leader>t]', ':tabn<CR>', { silent = true, desc = '[T]ab ] (next)' })
  vim.keymap.set('n', '<leader>t[', ':tabp<CR>', { silent = true, desc = '[T]ab [ (previous)' })

  -- Tab movement
  vim.keymap.set('n', '<leader>tm', tab_utils.move_tab_to_window, { silent = true, desc = '[T]ab [M]ove to window' })
  vim.keymap.set('n', '<leader>tM', tab_utils.move_tab_to_tab_number, { silent = true, desc = '[T]ab [M]ove to tab number' })
  vim.keymap.set('n', '<leader>tT', '<C-w>T', { silent = true, desc = '[T]ab break window to new [T]ab' })
end

return M
