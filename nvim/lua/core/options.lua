vim.env.PATH = vim.env.HOME .. '/.local/share/mise/shims:' .. vim.env.PATH

vim.wo.number = true -- Make line numbers default (default: false)
vim.o.relativenumber = true -- Set relative numbered lines (default: false)
vim.o.clipboard = 'unnamedplus' -- Sync clipboard between OS and Neovim. (default: '')
vim.o.wrap = false -- Display lines as one long line (default: true)
vim.o.list = true -- Indent guides via listchars (replaces indent-blankline)
-- One '▏' per indent level, sized to the buffer's shiftwidth (vim-sleuth sets it before BufWinEnter).
-- ponytail: no guides across blank lines and no scope highlight; indent-blankline if those matter.
local function update_indent_guides()
  local lcs = vim.opt_global.listchars:get()
  lcs.leadmultispace = '▏' .. (' '):rep(vim.fn.shiftwidth() - 1)
  lcs.tab = '▏ '
  vim.opt_local.listchars = lcs
end
vim.api.nvim_create_autocmd('BufWinEnter', { callback = update_indent_guides })
vim.api.nvim_create_autocmd('OptionSet', { pattern = { 'shiftwidth', 'tabstop' }, callback = update_indent_guides })
vim.o.linebreak = true -- Companion to wrap, don't split words (default: false)
vim.o.mouse = 'a' -- Enable mouse mode (default: '')
vim.o.sidescroll = 1 -- The minimal number of columns to scroll horizontally (default: 0)
vim.o.scrolloff = 8 -- Keep 4 lines visible below cursor before scrolling (default: 0)
vim.o.sidescrolloff = 8 -- Keep cursor horizontally centered when possible (default: 0)
vim.o.ignorecase = true -- Case-insensitive searching UNLESS \C or capital in search (default: false)
vim.o.smartcase = true -- Smart case (default: false)
vim.o.shiftwidth = 2 -- The number of spaces inserted for each indentation (default: 8)
vim.o.tabstop = 2 -- Insert n spaces for a tab (default: 8)
vim.o.softtabstop = 2 -- Number of spaces that a tab counts for while performing editing operations (default: 0)
vim.o.expandtab = true -- Convert tabs to spaces (default: false)
vim.o.cursorline = true -- Highlight the current line (default: false)
vim.o.splitbelow = true -- Force all horizontal splits to go below current window (default: false)
vim.o.splitright = true -- Force all vertical splits to go to the right of current window (default: false)
vim.o.showmode = false -- We don't need to see things like -- INSERT -- anymore (default: true)
vim.opt.termguicolors = true -- Set termguicolors to enable highlight groups (default: false)
vim.opt.guicursor = table.concat({
  'n-v-c-o:block', -- normal / visual / command / operator-pending: block
  'i-ci-ve:ver25', -- insert / command-insert / visual-replace: thin bar
  'r-cr-sm:hor20', -- replace / command-replace / showmatch: underline
  'a:Cursor/lCursor', -- highlight group applied to all modes uniformly
  'a:blinkwait700-blinkoff400-blinkon250', -- consistent blink across modes
}, ',')
vim.o.whichwrap = 'bs<>[]hl' -- Which "horizontal" keys are allowed to travel to prev/next line (default: 'b,s')
vim.o.numberwidth = 2 -- Set number column width to 2 {default 4} (default: 4)
vim.o.swapfile = false -- Creates a swapfile (default: true)
vim.o.smartindent = true -- Make indenting smarter again (default: false)
vim.o.showtabline = 0 -- Never show the tabline
vim.o.backspace = 'indent,eol,start' -- Allow backspace on (default: 'indent,eol,start')
vim.o.pumheight = 10 -- Pop up menu height (default: 0)
vim.o.conceallevel = 0 -- So that `` is visible in markdown files (default: 1)
vim.o.laststatus = 3 -- Always display the status line (default: 2)
vim.wo.signcolumn = 'auto:3' -- Keep signcolumn on by default (default: 'auto')
vim.o.fileencoding = 'utf-8' -- The encoding written to a file (default: 'utf-8')
vim.o.breakindent = true -- Enable break indent (default: false)
vim.o.updatetime = 300 -- Decrease update time (default: 4000) - balanced for battery life
vim.o.timeoutlen = 300 -- Time to wait for a mapped sequence to complete (in milliseconds) (default: 1000)
vim.o.writebackup = false -- If a file is being edited by another program (or was written to file while editing with another program), it is not allowed to be edited (default: true)
vim.o.undofile = true -- Save undo history (default: false)
vim.opt.completeopt = { 'menuone', 'noselect', 'noinsert' }
vim.opt.shortmess:append 'c' -- Don't give |ins-completion-menu| messages (default: does not include 'c')
vim.opt.formatoptions:remove { 'c', 'r', 'o' } -- Don't insert the current comment leader automatically for auto-wrapping comments using 'textwidth', hitting <Enter> in insert mode, or hitting 'o' or 'O' in normal mode. (default: 'croql')
vim.opt.runtimepath:remove '/usr/share/vim/vimfiles' -- Separate Vim plugins from Neovim in case Vim still in use (default: includes this path if Vim is installed)
vim.o.winborder = 'single' -- Set window borders to single line (default: 'none')
vim.o.synmaxcol = 240 -- Maximum column to look for syntax items (default: 3000)
vim.o.sessionoptions = 'buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions'
vim.o.title = true -- Enable terminal title updates
vim.o.titlestring = 'NEOVIM :: %t' -- Base title; project root is injected by core.title

-- Re-assert global statusline on resize and force a full redraw.
-- Prevents the bottom statusline from drifting upward when resizing windows.
vim.api.nvim_create_autocmd('VimResized', {
  callback = function()
    vim.o.laststatus = 3
    vim.cmd 'redraw!'
  end,
})

-- Visual focus feedback: dim cursorline when Neovim loses focus (e.g. switching terminal splits).
vim.api.nvim_create_autocmd('FocusLost', {
  callback = function()
    vim.opt_local.cursorline = false
  end,
})
vim.api.nvim_create_autocmd('FocusGained', {
  callback = function()
    vim.opt_local.cursorline = true
  end,
})
