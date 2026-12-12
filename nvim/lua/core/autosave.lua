local SAVE_DELAY_MS = 3000

local autosave_group = vim.api.nvim_create_augroup('CustomAutoSave', { clear = true })
local timers = {}

local function clear_timer(bufnr)
  local timer = timers[bufnr]
  if timer then
    timer:stop()
    timer:close()
    timers[bufnr] = nil
  end
end

local function should_save(bufnr)
  local bo = vim.bo[bufnr]
  return vim.api.nvim_buf_is_loaded(bufnr)
    and bo.modified
    and bo.modifiable
    and not bo.readonly
    and bo.buftype == ''
    and vim.api.nvim_buf_get_name(bufnr) ~= ''
end

local function save_buffer(bufnr)
  clear_timer(bufnr)
  if should_save(bufnr) then
    vim.api.nvim_buf_call(bufnr, function()
      vim.cmd 'silent! write'
    end)
  end
end

local function schedule_save(bufnr)
  clear_timer(bufnr)
  if should_save(bufnr) then
    timers[bufnr] = vim.defer_fn(function()
      timers[bufnr] = nil -- defer_fn closes its own timer once fired
      save_buffer(bufnr)
    end, SAVE_DELAY_MS)
  end
end

-- Save right away when leaving a buffer, SAVE_DELAY_MS after leaving insert mode
vim.api.nvim_create_autocmd('BufLeave', {
  group = autosave_group,
  callback = function(event)
    save_buffer(event.buf)
  end,
})

vim.api.nvim_create_autocmd('InsertLeave', {
  group = autosave_group,
  callback = function(event)
    schedule_save(event.buf)
  end,
})

-- Normal-mode activity pushes a pending save back (debounce)
vim.api.nvim_create_autocmd({ 'CursorMoved', 'TextChanged' }, {
  group = autosave_group,
  callback = function(event)
    if timers[event.buf] then
      schedule_save(event.buf)
    end
  end,
})

vim.api.nvim_create_autocmd({ 'InsertEnter', 'BufDelete', 'BufWipeout' }, {
  group = autosave_group,
  callback = function(event)
    clear_timer(event.buf)
  end,
})
