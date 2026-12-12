local icons = {
  [vim.diagnostic.severity.ERROR] = '',
  [vim.diagnostic.severity.WARN] = '',
  [vim.diagnostic.severity.HINT] = '',
  [vim.diagnostic.severity.INFO] = '',
}

vim.diagnostic.config {
  signs = false,
  virtual_text = {
    spacing = 4,
    prefix = '',
    format = function(diagnostic)
      local title = vim.split(diagnostic.message, '\n')[1]
      if #title > 30 then
        return string.format(' %s %s...', icons[diagnostic.severity], string.sub(title, 1, 30))
      end
      return string.format(' %s %s', icons[diagnostic.severity], title)
    end,
  },
  underline = true,
  severity_sort = true,
  update_in_insert = true,
  float = {
    border = 'single',
    source = 'if_many',
    header = '',
    prefix = '',
    scope = 'line',
  },
}

vim.api.nvim_create_autocmd('CursorHold', {
  callback = function()
    vim.diagnostic.open_float(nil, {
      focusable = false,
      close_events = { 'CursorMoved', 'CursorMovedI', 'BufHidden', 'InsertCharPre' },
    })
  end,
})

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
  callback = function(event)
    local map = function(keys, func, desc, mode)
      mode = mode or 'n'
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = desc })
    end

    map('gd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')
    map('gr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')
    map('gI', require('telescope.builtin').lsp_implementations, '[G]oto [I]mplementation')
    map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
    map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })
    map('<leader>cp', function()
      -- Peek definition: open definition in a floating preview
      local params = vim.lsp.util.make_position_params(0, 'utf-16')
      vim.lsp.buf_request(event.buf, 'textDocument/definition', params, function(_, result)
        if not result or vim.tbl_isempty(result) then return end
        vim.lsp.util.preview_location(vim.islist(result) and result[1] or result, {
          border = 'single',
          max_width = 80,
        })
      end)
    end, '[C]ode [P]eek definition')
    map('<leader>cr', vim.lsp.buf.rename, '[C]ode [R]ename')
    map('<leader>cf', function() vim.lsp.buf.format { async = true } end, '[C]ode [F]ormat')
    map('<leader>ct', require('telescope.builtin').lsp_type_definitions, '[C]ode [T]ype definition')
    map('<leader>cS', require('telescope.builtin').lsp_document_symbols, '[C]ode [S]ymbols in document')
    map('<leader>cw', require('telescope.builtin').lsp_dynamic_workspace_symbols, '[C]ode symbols in [W]orkspace')

    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint) then
      map('<leader>Th', function()
        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
      end, '[T]oggle inlay [H]ints')
    end
  end,
})

-- Mason registry + server enabling cost ~25 ms, so run them right after startup instead of
-- during it. Safe: vim.lsp.enable() re-fires FileType for buffers that are already open.
vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = vim.schedule_wrap(function()
    require('mason-lspconfig').setup {
      ensure_installed = {
        'lua_ls', 'ts_ls', 'denols', 'html', 'cssls', 'pylsp', 'jsonls',
        'tailwindcss', 'dockerls', 'sqlls', 'terraformls', 'yamlls',
        'rust_analyzer', 'clangd',
      },
    }

    require('mason-tool-installer').setup {
      ensure_installed = {
        'stylua', 'prettier', 'black', 'isort', 'shfmt', 'taplo',
        'ruff', 'eslint_d', 'hadolint', 'clang-format', 'shellcheck',
      },
    }
  end),
})

vim.lsp.enable 'gleam'

vim.lsp.config('lua_ls', {
  settings = {
    Lua = {
      diagnostics = { globals = { 'vim' } },
      format = { enable = false },
    },
  },
  -- Scan runtimepath only when lua_ls actually starts, not on every nvim launch
  before_init = function(_, config)
    config.settings.Lua.workspace = { library = vim.api.nvim_get_runtime_file('', true) }
  end,
})

vim.lsp.config('pylsp', {
  settings = {
    pylsp = {
      plugins = {
        pyflakes = { enabled = false }, pycodestyle = { enabled = false },
        autopep8 = { enabled = false }, yapf = { enabled = false },
      },
    },
  },
})

vim.lsp.config('rust_analyzer', {
  settings = {
    ['rust-analyzer'] = {
      cargo = { allFeatures = true },
      check = { command = 'clippy' },
    },
  },
})

-- LSP toggle keymaps (set lazily once commands are registered)
vim.api.nvim_create_autocmd('User', {
  pattern = 'LspToggleReady',
  once = true,
  callback = function()
    vim.keymap.set('n', '<leader>cT', '<cmd>LspToggleAuto<CR>', { desc = '[C]ode toggle LSP (auto)', silent = true })
    vim.keymap.set('n', '<leader>cB', '<cmd>LspToggleBuffer<CR>', { desc = '[C]ode toggle LSP (buffer)', silent = true })
  end,
})

-- Elixir tools (elixirls dropped: its self-compiling installer repopped an output panel every launch)
require('elixir').setup {
  nextls = { enable = true },
  projectionist = { enable = true },
}

-- neoconf (project-local LSP settings)
require('neoconf').setup {
  import = { vscode = true, coc = false, nlsp = false },
}

-- lsp-toggle
require('lsp-toggle').setup { create_cmds = true, telescope = true }
