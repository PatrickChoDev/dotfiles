-- Window-related keymaps

local M = {}
local opts = { silent = true }

function M.setup()
  local window_utils = require 'core.utils.window'
  local terminal_utils = require 'core.terminal'

  -- Window splits
  vim.keymap.set('n', '<leader>wv', '<C-w>v', { silent = true, desc = '[W]indow split [V]ertical' })
  vim.keymap.set('n', '<leader>wh', '<C-w>s', { silent = true, desc = '[W]indow split [H]orizontal' })

  -- Window management
  vim.keymap.set('n', '<leader>wc', window_utils.smart_close_window, { silent = true, desc = '[W]indow [C]lose' })
  vim.keymap.set('n', '<leader>wca', window_utils.close_all_windows, { silent = true, desc = '[W]indow [C]lose [A]ll' })
  vim.keymap.set('n', '<leader>wco', window_utils.close_other_windows, { silent = true, desc = '[W]indow [C]lose [O]thers' })
  vim.keymap.set('n', '<leader>wcu', window_utils.close_unmodified_windows, { silent = true, desc = '[W]indow [C]lose [U]nmodified' })
  vim.keymap.set('n', '<leader>we', window_utils.equalize_windows, { silent = true, desc = '[W]indow [E]qualize' })

  -- Window swapping and rotation
  vim.keymap.set('n', '<leader>wS', window_utils.smart_swap_window, { silent = true, desc = '[W]indow [S]wap' })
  vim.keymap.set('n', '<leader>wr', function()
    window_utils.rotate_windows 'clockwise'
  end, { silent = true, desc = '[W]indow [R]otate clockwise' })
  vim.keymap.set('n', '<leader>wR', function()
    window_utils.rotate_windows 'counter-clockwise'
  end, { silent = true, desc = '[W]indow [R]otate counter-clockwise' })

  vim.keymap.set('n', '<leader>wm', window_utils.winshift_move_mode, { silent = true, desc = '[W]indow [M]ove mode' })

  -- Window navigation
  vim.keymap.set('n', '<leader>wp', window_utils.focus_previous_regular_window, { silent = true, desc = '[W]indow [P]revious' })
  vim.keymap.set('n', '<C-w><C-p>', window_utils.focus_previous_regular_window, opts)

  -- Navigate between splits (Ctrl + hjkl), also from terminal mode
  for _, dir in ipairs { 'h', 'j', 'k', 'l' } do
    vim.keymap.set('n', '<C-' .. dir .. '>', '<C-w>' .. dir, opts)
    vim.keymap.set('t', '<C-' .. dir .. '>', '<C-\\><C-n><C-w>' .. dir, opts)
  end

  -- Terminal mode: exit to normal
  vim.keymap.set('t', '<C-\\>', '<C-\\><C-n>', opts)

  -- Terminal: splits and the toggleable bottom terminal
  vim.keymap.set('n', '<leader>tv', terminal_utils.open_terminal_vsplit, { silent = true, desc = '[T]erminal [V]ertical split' })
  vim.keymap.set('n', '<leader>th', terminal_utils.open_terminal_hsplit, { silent = true, desc = '[T]erminal [H]orizontal split' })
  vim.keymap.set('n', '<leader>tt', terminal_utils.toggle_terminal, { silent = true, desc = '[T]erminal [T]oggle bottom split' })

  -- Terminal: select session via vim.ui.select (telescope-ui-select)
  vim.keymap.set('n', '<leader>ts', terminal_utils.pick_terminal, { silent = true, desc = '[T]erminal [S]elect session' })
end

return M
