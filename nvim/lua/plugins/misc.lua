-- vim-sleuth: detect tabstop/shiftwidth automatically (no config needed)

-- nvim-autopairs: lazy on InsertEnter
vim.api.nvim_create_autocmd('InsertEnter', {
  once = true,
  callback = function()
    require('nvim-autopairs').setup {}
  end,
})

-- todo-comments
require('todo-comments').setup { signs = false }

-- zen-mode
require('zen-mode').setup {
  window = {
    backdrop = 0.90,
    width = 0.7,
    height = 0.95,
    options = {
      number = false,
      relativenumber = false,
      signcolumn = 'no',
    },
  },
  plugins = {
    options = { laststatus = 3 },
    twilight = false,
    gitsigns = true,
  },
}
vim.keymap.set('n', '<leader>zm', '<cmd>ZenMode<CR>', { desc = '[Z]en [M]ode toggle' })

-- nvim-colorizer: set up just before the first file is read (its FileType hook then attaches)
vim.api.nvim_create_autocmd({ 'BufReadPre', 'BufNewFile' }, {
  once = true,
  callback = function()
    require('colorizer').setup()
  end,
})

-- Built-in commenting (gc / gcc). <C-/> keeps the old binding.
vim.keymap.set('n', '<C-/>', 'gcc', { remap = true, desc = 'Toggle comment line' })
vim.keymap.set('x', '<C-/>', 'gc', { remap = true, desc = 'Toggle comment selection' })

-- hbac: auto-close unpinned buffers; scope: per-tab buffer lists
-- (winshift needs no setup: it lazily applies its defaults)
require('hbac').setup {}
require('scope').setup {}
require('telescope').load_extension 'scope'
