-- Buffer-related keymaps

local M = {}
local opts = { silent = true }

function M.setup()
  local buffer_utils = require 'core.utils.buffer'
  -- No-op in terminal buffers
  local function guarded(fn)
    return function()
      if vim.bo.buftype ~= 'terminal' then
        fn()
      end
    end
  end

  -- Buffer navigation
  vim.keymap.set('n', '<Tab>', guarded(buffer_utils.next_buffer), { silent = true, desc = 'Next buffer (skip visible)' })
  vim.keymap.set('n', '<S-Tab>', guarded(buffer_utils.previous_buffer), { silent = true, desc = 'Previous buffer (skip visible)' })
  vim.keymap.set('n', '<leader>bn', ':bnext<CR>', { silent = true, desc = '[B]uffer [N]ext' })
  vim.keymap.set('n', '<leader>bp', ':bprevious<CR>', { silent = true, desc = '[B]uffer [P]revious' })
  vim.keymap.set('n', '<leader>bb', buffer_utils.goto_previous_buffer, { silent = true, desc = '[B]uffer [B]ack (recent)' })

  -- Buffer operations
  vim.keymap.set('n', '<leader>x', buffer_utils.smart_close_buffer, { silent = true, desc = 'Close buffer' })
  vim.keymap.set('n', '<leader>bN', '<cmd>enew<CR>', { silent = true, desc = '[B]uffer [N]ew' })
  vim.keymap.set('n', '<leader>bca', buffer_utils.close_all_buffers, { silent = true, desc = '[B]uffer [C]lose [A]ll' })
  vim.keymap.set('n', '<leader>bco', buffer_utils.close_other_buffers, { silent = true, desc = '[B]uffer [C]lose [O]thers' })
  vim.keymap.set('n', '<leader>bcu', buffer_utils.close_unmodified_buffers, { silent = true, desc = '[B]uffer [C]lose [U]nmodified' })
end

return M
