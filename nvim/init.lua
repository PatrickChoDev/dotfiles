require 'core.options' -- Load general options
require 'core.keymaps' -- Load general keymaps
require 'core.snippets' -- Custom code snippets
require 'core.autosave' -- Auto save helpers
require('core.title').setup() -- Keep window title in sync with project root
require('core.terminal').setup() -- Terminal helpers

-- Install and load all plugins via vim.pack (Neovim 0.12 built-in)
require 'pack'

-- Configure plugins in dependency order
require 'plugins.colortheme' -- theme must come first
require 'plugins.noice' -- cmdline/messages UI; vim.notify falls back to noice's mini view
require 'plugins.treesitter'
require 'plugins.telescope'
require 'plugins.mason'
require 'plugins.lsp'
require 'plugins.autocompletion'
require 'plugins.lualine'
require 'plugins.image' -- before neotree so its filesystem preview picks it up
require 'plugins.neotree'
require 'plugins.debugger'
require 'plugins.gitsigns'
require 'plugins.git'
require 'plugins.alpha'
require 'plugins.misc' -- small setups: autopairs, todo, zen, colorizer, comment keys, hbac, scope
require 'plugins.resession'
require 'plugins.conform'
require 'plugins.nvim-lint'
require 'plugins.folding'
require 'plugins.ide' -- trouble, fidget, illuminate, which-key

pcall(dofile, vim.fn.stdpath 'config' .. '/local.lua')
