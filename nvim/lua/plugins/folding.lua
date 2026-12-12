vim.opt.viewoptions = { 'folds', 'cursor' } -- default adds curdir, which would :lcd on loadview

local fold_group =vim.api.nvim_create_augroup('PersistFolds', { clear = true })

local function valid_buf()
  return vim.bo.buftype == '' and vim.fn.expand '%' ~= ''
end

local function has_closed_folds()
  local line_count = vim.api.nvim_buf_line_count(0)
  for i = 1, line_count do
    if vim.fn.foldclosed(i) == i then return true end
  end
  return false
end

local function save_view()
  if not valid_buf() then return end
  if has_closed_folds() then
    pcall(vim.cmd, 'mkview')
  end
end

local function restore_view()
  if not valid_buf() then return end
  -- loadview silently fails (pcall) when no view file exists → all folds stay open
  pcall(vim.cmd, 'loadview')
end

-- Save only when there are closed folds; no view = no restore = all open
vim.api.nvim_create_autocmd('BufWinLeave', {
  group = fold_group,
  pattern = '*',
  callback = save_view,
})

-- Defer so treesitter folds are computed before we apply saved state
vim.api.nvim_create_autocmd('BufWinEnter', {
  group = fold_group,
  pattern = '*',
  callback = function()
    vim.defer_fn(restore_view, 150)
  end,
})

-- Built-in treesitter folding (replaces nvim-ufo). Buffers without a parser get no folds.
vim.opt.foldmethod = 'expr'
vim.opt.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99
vim.opt.foldenable = true
