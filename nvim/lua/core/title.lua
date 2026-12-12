local M = {}

local last_title = nil

-- Neo-tree's root, else cwd. pcall: setup() runs before plugins are on the runtimepath.
function M.root_dir()
  local ok, manager = pcall(require, 'neo-tree.sources.manager')
  local state = ok and manager.get_state 'filesystem'
  if state and state.path and state.path ~= '' then
    return state.path
  end
  return vim.fn.getcwd()
end

local function short_name(path)
  local name = vim.fn.fnamemodify(path, ':t')
  return name ~= '' and name or path
end

local function buffer_label(bufnr)
  if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then
    return '[No Name]'
  end

  local buftype = vim.bo[bufnr].buftype
  if buftype == 'terminal' then
    return 'Terminal: ' .. (vim.b[bufnr].term_title or '') -- Nvim always sets b:term_title
  end

  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == '' then
    return '[No Name]'
  end
  return (buftype == 'help' and 'help:' or '') .. short_name(name)
end

function M.update(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local title = string.format('NEOVIM %s :: %s', short_name(M.root_dir()), buffer_label(bufnr))
  if last_title ~= title then
    last_title = title
    vim.o.titlestring = title
  end
end

function M.setup()
  M.update()

  local group = vim.api.nvim_create_augroup('CoreTitle', { clear = true })
  vim.api.nvim_create_autocmd({ 'BufEnter', 'DirChanged', 'VimEnter', 'TabEnter', 'WinEnter', 'TermEnter', 'TermOpen', 'TermLeave', 'TermClose' }, {
    group = group,
    callback = function(event)
      M.update(event.buf)
    end,
  })
end

return M
