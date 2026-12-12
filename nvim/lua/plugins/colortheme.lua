require('catppuccin').setup {
  background = {
    light = 'latte',
    dark = 'mocha',
  },
  auto_integrations = true,
  highlight_overrides = {
    all = function(colors)
      return {
        Cursor = { fg = colors.base, bg = colors.text, style = { 'bold' } },
        lCursor = { fg = colors.base, bg = colors.text },
        TermCursor = { fg = colors.base, bg = colors.text },
        TermCursorNC = { fg = colors.text, bg = colors.surface0 },
        CursorLineNr = { fg = colors.text, style = { 'bold' } },
      }
    end,
  },
}
-- Light/dark follows the terminal: Nvim queries its background (OSC 11) and, via DEC mode 2031,
-- re-queries when the terminal's theme changes. Changing 'background' reloads the colorscheme, and
-- catppuccin's default flavour 'auto' maps it to latte/mocha. Don't set 'background' anywhere:
-- an explicit value pins it and stops the auto-update.
vim.cmd.colorscheme 'catppuccin-nvim'
