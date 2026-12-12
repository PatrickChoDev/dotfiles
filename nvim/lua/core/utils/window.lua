-- Window utility functions

local M = {}

function M.is_neotree_window(win)
  local filetype = vim.bo[vim.api.nvim_win_get_buf(win or 0)].filetype
  return filetype == 'neo-tree' or filetype == 'neo-tree-popup'
end

-- Non-floating window in the current tab showing a file or terminal (not neo-tree / help / quickfix)
local function is_regular_window(win)
  if win == 0 or not vim.api.nvim_win_is_valid(win) then
    return false
  end
  if vim.api.nvim_win_get_tabpage(win) ~= vim.api.nvim_get_current_tabpage() then
    return false
  end
  if vim.api.nvim_win_get_config(win).relative ~= '' or M.is_neotree_window(win) then
    return false
  end
  local buftype = vim.bo[vim.api.nvim_win_get_buf(win)].buftype
  return buftype == '' or buftype == 'terminal' or buftype == 'acwrite'
end

local function close_neotree()
  local state = require('neo-tree.sources.manager').get_state 'filesystem'
  local winid = state and state.winid
  if not winid or winid == 0 or not vim.api.nvim_win_is_valid(winid) then
    return false, nil
  end

  local position = state.current_position or 'float'
  require('neo-tree.command').execute { action = 'close', source = 'filesystem', position = position }
  return true, position
end

local function reopen_neotree(position)
  local previous_win = vim.api.nvim_get_current_win()
  require('neo-tree.command').execute { action = 'focus', source = 'filesystem', position = position or 'float' }
  pcall(vim.api.nvim_set_current_win, previous_win)
end

-- Focus the first regular window
function M.focus_first_regular_window()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if is_regular_window(win) then
      vim.api.nvim_set_current_win(win)
      return true
    end
  end
  return false
end

-- Focus the previous window (`wincmd p`) if it's regular, else the first regular window
function M.focus_previous_regular_window()
  local prev = vim.fn.win_getid(vim.fn.winnr '#')
  if is_regular_window(prev) then
    vim.api.nvim_set_current_win(prev)
    return true
  end
  return M.focus_first_regular_window()
end

-- Smart window close (prevent neo-tree glitch when closing last editor window)
function M.smart_close_window()
  local buffer_utils = require 'core.utils.buffer'
  local current_buf = vim.api.nvim_get_current_buf()

  if not buffer_utils.prompt_save_changes(current_buf) then
    return
  end

  -- Last editor window (only neo-tree left): replace its buffer instead of closing the window
  if buffer_utils.is_only_neotree_window() then
    buffer_utils.replace_and_delete(current_buf)
  else
    pcall(vim.cmd, 'close')
  end
end

-- WinShift move mode (temporarily hides neo-tree)
function M.winshift_move_mode()
  local was_closed, position = close_neotree()

  local ok_cmd, err = pcall(vim.cmd, 'WinShift')
  if not ok_cmd then
    vim.notify('Failed to enter WinShift move mode: ' .. err, vim.log.levels.ERROR)
  end

  if was_closed then
    reopen_neotree(position)
  end
end

-- Rotate buffers (and cursors) through the regular windows, skipping neo-tree
function M.rotate_windows(direction)
  if M.is_neotree_window() then
    vim.notify('Cannot rotate from neo-tree window', vim.log.levels.WARN)
    return
  end

  local wins = vim.tbl_filter(is_regular_window, vim.api.nvim_list_wins())
  local n = #wins
  if n < 2 then
    vim.notify('Need at least 2 regular windows to rotate', vim.log.levels.WARN)
    return
  end

  local info = {}
  for i, win in ipairs(wins) do
    info[i] = { vim.api.nvim_win_get_buf(win), vim.api.nvim_win_get_cursor(win) }
  end

  -- clockwise: window i takes window i-1's buffer; counter-clockwise: window i+1's
  local shift = direction == 'clockwise' and -1 or 1
  for i, win in ipairs(wins) do
    local src = info[(i - 1 + shift) % n + 1]
    vim.api.nvim_win_set_buf(win, src[1])
    vim.api.nvim_win_set_cursor(win, src[2])
  end
end

-- `wincmd x` (swap with next window, or previous if last), refusing when neo-tree is involved
function M.smart_swap_window()
  local nr = vim.fn.winnr()
  local target = nr < vim.fn.winnr '$' and nr + 1 or nr - 1
  if M.is_neotree_window() or (target > 0 and M.is_neotree_window(vim.fn.win_getid(target))) then
    vim.notify('Cannot swap with neo-tree window', vim.log.levels.WARN)
    return
  end
  vim.cmd 'wincmd x'
end

-- Equalize window sizes, keeping a split neo-tree at 40 columns
function M.equalize_windows()
  vim.cmd 'wincmd ='
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if M.is_neotree_window(win) and vim.api.nvim_win_get_config(win).relative == '' then
      vim.api.nvim_win_resize(win, 40, -1)
    end
  end
end

-- Close all windows (including current), leaving a single empty buffer
function M.close_all_windows()
  vim.cmd 'enew | only'
end

-- Close all windows except the current one
function M.close_other_windows()
  local current = vim.api.nvim_get_current_win()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if win ~= current and not M.is_neotree_window(win) then
      pcall(vim.api.nvim_win_close, win, false)
    end
  end
end

-- Close all windows whose buffer is unmodified
function M.close_unmodified_windows()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if not M.is_neotree_window(win) and not vim.bo[vim.api.nvim_win_get_buf(win)].modified then
      pcall(vim.api.nvim_win_close, win, false)
    end
  end
end

return M
