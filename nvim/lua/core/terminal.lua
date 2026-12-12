local M = {}

local HEIGHT_PCT = 30 -- horizontal terminal height (% of screen)

local terminal_counter = 0
local pending_direction = nil
local active_terminals = {} -- bufnr -> 'vertical' | 'horizontal' | 'other'

local function refresh_statusline()
  require('lualine').refresh { place = { 'statusline' }, trigger = 'core_terminal_update' }
end

local function get_terminal_root()
  return require('core.title').root_dir() -- falls back to getcwd()
end

local function untrack(bufnr)
  if active_terminals[bufnr] then
    active_terminals[bufnr] = nil
    refresh_statusline()
  end
end

local function resize_horizontal(win)
  local height = math.floor((vim.o.lines - vim.o.cmdheight) * HEIGHT_PCT / 100)
  pcall(vim.api.nvim_win_resize, win, -1, math.max(3, height))
end

local function focus_terminal_buffer(bufnr)
  local win = vim.fn.bufwinid(bufnr)
  if win ~= -1 then
    vim.api.nvim_set_current_win(win)
  else
    vim.cmd 'botright split'
    vim.api.nvim_set_current_buf(bufnr)
  end
end

local function set_title(bufnr, root, direction)
  terminal_counter = terminal_counter + 1
  local suffix = ({ vertical = ' (vsplit)', horizontal = ' (hsplit)' })[direction] or ''
  vim.b[bufnr].term_title = string.format('Terminal %02d [%s]%s', terminal_counter, vim.fn.fnamemodify(root, ':t'), suffix)
end

function M.setup()
  local group = vim.api.nvim_create_augroup('CoreTerminal', { clear = true })

  vim.api.nvim_create_autocmd('TermOpen', {
    group = group,
    callback = function(event)
      local bufnr, direction = event.buf, pending_direction or 'other'
      pending_direction = nil

      vim.bo[bufnr].buflisted = false
      vim.bo[bufnr].filetype = 'terminal'
      local root = get_terminal_root()
      pcall(vim.cmd, 'lcd ' .. vim.fn.fnameescape(root))
      set_title(bufnr, root, direction)

      active_terminals[bufnr] = direction
      refresh_statusline()
      vim.schedule(function()
        if vim.api.nvim_get_current_buf() == bufnr then
          vim.cmd 'startinsert'
        end
      end)
    end,
  })

  vim.api.nvim_create_autocmd({ 'BufEnter', 'WinEnter' }, {
    group = group,
    callback = function()
      if vim.bo.buftype == 'terminal' and vim.api.nvim_get_mode().mode ~= 't' then
        vim.cmd 'startinsert'
      end
    end,
  })

  -- Close the terminal's windows and buffer when its job exits
  vim.api.nvim_create_autocmd('TermClose', {
    group = group,
    callback = function(event)
      untrack(event.buf)
      vim.schedule(function()
        for _, win in ipairs(vim.fn.win_findbuf(event.buf)) do
          pcall(vim.api.nvim_win_close, win, true)
        end
        pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
      end)
    end,
  })

  vim.api.nvim_create_autocmd({ 'BufDelete', 'BufWipeout' }, {
    group = group,
    callback = function(event)
      untrack(event.buf)
    end,
  })
end

local function open_terminal_split(direction)
  pending_direction = direction
  vim.cmd(direction == 'vertical' and 'vsplit' or 'split')
  if direction == 'horizontal' then
    resize_horizontal(0)
  end

  local ok, err = pcall(vim.cmd, 'terminal')
  if not ok then
    pending_direction = nil
    vim.notify('Failed to open terminal: ' .. err, vim.log.levels.ERROR)
  end
end

function M.open_terminal_vsplit()
  open_terminal_split 'vertical'
end

function M.open_terminal_hsplit()
  open_terminal_split 'horizontal'
end

-- Hide the visible horizontal terminal, else show a hidden one, else open one.
function M.toggle_terminal()
  local hidden
  for bufnr, direction in pairs(active_terminals) do
    if direction == 'horizontal' and vim.api.nvim_buf_is_valid(bufnr) then
      local win = vim.fn.bufwinid(bufnr)
      if win ~= -1 then
        pcall(vim.api.nvim_win_close, win, false)
        return
      end
      hidden = bufnr
    end
  end

  if hidden then
    focus_terminal_buffer(hidden)
    resize_horizontal(0)
  else
    open_terminal_split 'horizontal'
  end
end

function M.count(direction)
  local total = 0
  for _, d in pairs(active_terminals) do
    if d == direction then
      total = total + 1
    end
  end
  return total
end

local function format_terminal_entry(entry)
  local icon = entry.running and '' or '󱂬'
  local direction = entry.direction == 'vertical' and '[vsplit]' or entry.direction == 'horizontal' and '[hsplit]' or ''
  return string.format('%s %s %s', icon, entry.label, direction):gsub('%s%s+', ' ')
end

-- vim.ui.select routes to telescope through telescope-ui-select
function M.pick_terminal()
  local entries = {}
  for bufnr, direction in pairs(active_terminals) do
    local job_id = vim.b[bufnr].terminal_job_id
    table.insert(entries, {
      bufnr = bufnr,
      direction = direction,
      running = job_id ~= nil and vim.fn.jobwait({ job_id }, 0)[1] == -1,
      label = vim.b[bufnr].term_title or vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ':t'),
    })
  end

  if #entries == 0 then
    vim.notify('No terminal sessions available', vim.log.levels.INFO)
    return
  end

  table.sort(entries, function(a, b)
    if a.running ~= b.running then
      return a.running
    end
    return a.label < b.label
  end)

  vim.ui.select(entries, {
    prompt = 'Select terminal session',
    format_item = format_terminal_entry,
  }, function(choice)
    if choice then
      focus_terminal_buffer(choice.bufnr)
    end
  end)
end

return M
