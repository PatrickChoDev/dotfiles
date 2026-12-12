-- Diagnostics-related keymaps ([d / ]d are Nvim defaults; CursorHold in plugins/lsp.lua shows the float)

local M = {}

function M.setup()
  vim.keymap.set('n', '<leader>cd', vim.diagnostic.open_float, { silent = true, desc = '[C]ode [D]iagnostic float' })
  vim.keymap.set('n', '<leader>cD', vim.diagnostic.setloclist, { silent = true, desc = '[C]ode [D]iagnostics list' })
end

return M
