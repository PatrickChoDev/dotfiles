-- Tab utility functions

local M = {}

-- Close the current tab and reopen its buffer in a vsplit of the tab that takes over.
-- target: optional 1-based tab number to land on before the split.
local function move_current_tab(target)
  local current_tab = vim.fn.tabpagenr()
  local total_tabs = vim.fn.tabpagenr '$'

  if total_tabs == 1 then
    vim.notify('Only one tab exists', vim.log.levels.WARN)
    return
  end

  local current_buf = vim.api.nvim_get_current_buf()
  vim.cmd 'tabclose'

  if target then
    -- Closing a tab before the target shifts the target's index down by one
    vim.cmd('tabn ' .. (current_tab < target and target - 1 or target))
  end

  vim.cmd 'vsplit'
  vim.api.nvim_set_current_buf(current_buf)
end

function M.move_tab_to_window()
  move_current_tab(nil)
end

function M.move_tab_to_tab_number()
  local total_tabs = vim.fn.tabpagenr '$'

  if total_tabs == 1 then
    vim.notify('Only one tab exists', vim.log.levels.WARN)
    return
  end

  local target = tonumber(vim.fn.input('Move to tab number (1-' .. total_tabs .. '): '))

  if not target or target < 1 or target > total_tabs then
    vim.notify('Invalid tab number', vim.log.levels.ERROR)
    return
  end

  if target == vim.fn.tabpagenr() then
    vim.notify('Already in tab ' .. target, vim.log.levels.WARN)
    return
  end

  move_current_tab(target)
end

return M
