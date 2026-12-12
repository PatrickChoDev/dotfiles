-- Helper utilities to coordinate Neo-tree and regular buffers/windows

local M = {}

local window_utils = require 'core.utils.window'

local git_status_pending = false

local function get_state()
  return require('neo-tree.sources.manager').get_state 'filesystem'
end

local function exec(opts)
  require('neo-tree.command').execute(opts)
end

local function get_window()
  local state = get_state()
  if state and state.winid and vim.api.nvim_win_is_valid(state.winid) then
    return state.winid
  end
  return vim.iter(vim.api.nvim_list_wins()):find(window_utils.is_neotree_window)
end

local function schedule_git_status_refresh()
  if git_status_pending then
    return
  end
  git_status_pending = true
  vim.defer_fn(function()
    git_status_pending = false
    exec { action = 'refresh', source = 'git_status', position = 'float' }
  end, 150)
end

local function open(opts)
  opts = opts or {}
  local focus_tree = opts.focus ~= false
  opts.focus = nil -- do not forward this flag to neo-tree

  local previous_win
  if not focus_tree then
    previous_win = vim.api.nvim_get_current_win()
  end

  exec(vim.tbl_extend('force', { action = 'focus', source = 'filesystem', position = 'float' }, opts))
  schedule_git_status_refresh()

  if previous_win and vim.api.nvim_win_is_valid(previous_win) then
    pcall(vim.api.nvim_set_current_win, previous_win)
  end
end

local function focus_or_open(opts)
  local win = get_window()
  if win then
    vim.api.nvim_set_current_win(win)
  else
    open(opts)
  end
end

local function close()
  local state = get_state()
  if not state or not state.winid or not vim.api.nvim_win_is_valid(state.winid) then
    return false
  end

  exec { action = 'close', source = 'filesystem', position = state.current_position or 'float' }
  return true
end

---Toggle between Neo-tree and the previously focused regular window
function M.toggle_focus()
  if window_utils.is_neotree_window() then
    if not window_utils.focus_previous_regular_window() then
      close()
    end
    return
  end
  focus_or_open { reveal = true }
end

---Toggle Neo-tree visibility entirely
function M.toggle()
  if not close() then
    open { reveal = true, focus = false }
  end
end

---Reveal the current buffer in Neo-tree, focusing the tree if needed
function M.reveal_current_file()
  open { reveal = true, focus = true }
end

function M.session_post_restore()
  vim.defer_fn(close, 50)
  vim.defer_fn(window_utils.focus_first_regular_window, 100)
end

M.session_open_if_needed = focus_or_open

return M
