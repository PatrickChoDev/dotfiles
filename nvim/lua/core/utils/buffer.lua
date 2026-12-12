-- Buffer utility functions

local M = {}

function M.is_only_neotree_window()
  local is_neotree = require('core.utils.window').is_neotree_window
  local editor_windows = 0
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if not is_neotree(win) then
      editor_windows = editor_windows + 1
    end
  end
  return editor_windows <= 1
end

-- Prompt to save unsaved changes. Returns false if the caller should abort.
function M.prompt_save_changes(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if not vim.bo[bufnr].modified then
    return true
  end

  local filename = vim.api.nvim_buf_get_name(bufnr)
  local short_name = filename == '' and '[No Name]' or vim.fn.fnamemodify(filename, ':t')
  local choice = vim.fn.confirm('Save changes to "' .. short_name .. '"?', '&Yes\n&No\n&Cancel', 1)

  if choice == 2 then
    return true -- No: continue without saving
  elseif choice ~= 1 then
    return false -- Cancel or ESC
  elseif filename ~= '' then
    vim.cmd 'write'
    return true
  end

  local save_name = vim.fn.input('Save as: ', '', 'file')
  if save_name == '' then
    return false
  end
  vim.cmd('write ' .. vim.fn.fnameescape(save_name))
  return true
end

-- Switch to the alternate (`#`) buffer if it's listed
function M.goto_previous_buffer()
  local alt = vim.fn.bufnr '#'
  if alt ~= -1 and vim.fn.buflisted(alt) == 1 then
    vim.cmd 'buffer #'
    return true
  end
  return false
end

-- Move the editor window off current_buf (previous buffer, else next, else a new one), then delete it.
function M.replace_and_delete(current_buf)
  local total_buffers = #vim.fn.getbufinfo { buflisted = 1 }

  if not M.goto_previous_buffer() then
    vim.cmd(total_buffers <= 1 and 'enew' or 'bnext')
  end

  if vim.api.nvim_buf_is_valid(current_buf) and current_buf ~= vim.api.nvim_get_current_buf() then
    pcall(vim.cmd, 'bdelete! ' .. current_buf)
  end
end

-- Smart buffer close (switch to another buffer, then delete this one)
function M.smart_close_buffer()
  local current_buf = vim.api.nvim_get_current_buf()
  if not M.prompt_save_changes(current_buf) then
    return
  end
  M.replace_and_delete(current_buf)
end

-- :bnext / :bprevious, skipping buffers already shown in another window.
-- Terminals are unlisted (core.terminal), so :bnext never lands on them.
local function cycle_buffer(cmd)
  local count = #vim.fn.getbufinfo { buflisted = 1 }
  if count <= 1 then
    return
  end

  local visible = {}
  local current_win = vim.api.nvim_get_current_win()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if win ~= current_win then
      visible[vim.api.nvim_win_get_buf(win)] = true
    end
  end

  local start_buf = vim.api.nvim_get_current_buf()
  for _ = 1, count do
    vim.cmd(cmd)
    local current = vim.api.nvim_get_current_buf()
    if current == start_buf or not visible[current] then
      return
    end
  end
end

function M.next_buffer()
  cycle_buffer 'bnext'
end

function M.previous_buffer()
  cycle_buffer 'bprevious'
end

-- Close all buffers, leaving one empty buffer
function M.close_all_buffers()
  for _, buf in ipairs(vim.fn.getbufinfo { buflisted = 1 }) do
    pcall(vim.cmd, 'bdelete! ' .. buf.bufnr)
  end
  vim.cmd 'enew'
end

-- Close all listed buffers except the current one
function M.close_other_buffers()
  local current = vim.api.nvim_get_current_buf()
  for _, buf in ipairs(vim.fn.getbufinfo { buflisted = 1 }) do
    if buf.bufnr ~= current then
      pcall(vim.cmd, 'bdelete! ' .. buf.bufnr)
    end
  end
end

-- Close all listed buffers whose content is unmodified
function M.close_unmodified_buffers()
  for _, buf in ipairs(vim.fn.getbufinfo { buflisted = 1 }) do
    if not vim.bo[buf.bufnr].modified then
      pcall(vim.cmd, 'bdelete ' .. buf.bufnr)
    end
  end
end

return M
