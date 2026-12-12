# Dotfiles

Personal configuration for zsh, vim, neovim, ghostty, rex, and mise, deployed with
[chezmoi](https://www.chezmoi.io/).

## Quick Start

```bash
git clone --recursive https://github.com/PatrickChoDev/dotfiles.git ~/dotfiles

brew install chezmoi   # or: sh -c "$(curl -fsLS get.chezmoi.io)"
mkdir -p ~/.config/chezmoi
cat > ~/.config/chezmoi/chezmoi.toml <<'TOML'
sourceDir = "~/dotfiles"

[edit]
command = "nvim"

[data.ghostty]
font-size = 12
TOML

chezmoi diff    # review what would change
chezmoi apply   # create symlinks and render machine-local overrides
```

`--recursive` matters: plugins and themes are git submodules, and chezmoi does not
initialize them. If the clone predates this, run
`git submodule update --init --recursive` in `~/dotfiles`.

## Prerequisites

- macOS with Homebrew
- `chezmoi`, `git`, `neovim`
- zsh dependencies: `fzf`, `lsd`, `mise`, `zoxide`

## What chezmoi manages

Source state lives in `home/` (`.chezmoiroot` → `home`); everything else in the
repo (`README.md`, `zsh/`, `nvim/`, …) is just the content the entries point at.

| Target | Source entry | Type |
| --- | --- | --- |
| `~/.zshrc`, `~/.zshenv`, `~/.zprofile`, `~/.zsh` | `home/symlink_dot_zsh*.tmpl` | symlink → `zsh/` |
| `~/.vimrc`, `~/.vim` | `home/symlink_dot_vim*.tmpl` | symlink → `vim/` |
| `~/.config/nvim` | `home/dot_config/symlink_nvim.tmpl` | symlink → `nvim/` |
| `~/.config/ghostty/{config,themes}` | `home/dot_config/ghostty/symlink_*.tmpl` | symlink → `ghostty/` |
| `~/.config/ghostty/local` | `home/dot_config/ghostty/local.tmpl` | rendered |
| `~/.config/mise/{config.toml,config.local.toml}` | `home/dot_config/mise/symlink_*.tmpl` | symlink → `mise/` |
| `~/.config/rex/init.lua` | `home/dot_config/rex/symlink_init.lua.tmpl` | symlink → `rex/` |

Symlink entries contain a single expression, e.g.
`home/symlink_dot_zshrc.tmpl` → `{{ joinPath .chezmoi.workingTree "zsh" ".zshrc" }}`,
so the links are absolute paths into the clone.

## Daily use

| Command | Purpose |
| --- | --- |
| `chezmoi status` / `chezmoi diff` | Show drift between `$HOME` and `home/` |
| `chezmoi apply` | Create/update symlinks and rendered files |
| `chezmoi apply --dry-run --verbose` | Narrate changes without writing |
| `chezmoi managed` | List every target chezmoi owns |
| `chezmoi verify` | Non-zero exit when `$HOME` differs from the source state |
| `chezmoi update` | `git pull --rebase` in `~/dotfiles`, then apply |
| `chezmoi cd` | Shell into the source state |
| `chezmoi doctor` | Health checks |

Editing rules:

- Symlinked configs: edit the repo file (`~/dotfiles/zsh/.zshrc`, or the same file
  through `~/.zshrc`) and commit. Do not use `chezmoi edit ~/.zshrc` — that opens
  the one-line symlink template.
- Rendered files: `chezmoi edit --apply ~/.config/ghostty/local`, or change
  `[data.ghostty]` with `chezmoi edit-config` and re-apply.

## Machine-Local Overrides

Keep shared defaults on `main` and put machine-specific values in untracked files.

- `zsh/.zsh/local/env.zsh` or `zsh/.zsh/local/pre/*.zsh` for early env knobs
- `zsh/.zsh/local/*.zsh` for machine-local zsh settings
- `nvim/local.lua` for machine-local Neovim settings
- `mise/local.toml` (linked to `~/.config/mise/config.local.toml`) for machine-local
  mise tools; add with `mise use --path ~/.config/mise/config.local.toml <tool>`
- `[data.ghostty]` in `~/.config/chezmoi/chezmoi.toml` → rendered
  `~/.config/ghostty/local`

```bash
mkdir -p zsh/.zsh/local
printf 'export WORKSPACE="$HOME/Developer"\n' > zsh/.zsh/local/10-paths.zsh

cat > nvim/local.lua <<'EOF'
vim.opt.colorcolumn = '100'
EOF

chezmoi edit-config   # e.g. font-size under [data.ghostty]
chezmoi apply
```

### Zsh Prompt

The zsh prompt uses Powerlevel10k from `zsh/.zsh/plugins/powerlevel10k` with a
small config at `zsh/.zsh/.p10k.zsh`. It starts from P10k's bundled Pure preset
and uses the custom arrow for success and custom cross for failed commands.

- `POWERLEVEL9K_PROMPT_CHAR_OK_*_CONTENT_EXPANSION=''` controls the success symbol
- `POWERLEVEL9K_PROMPT_CHAR_ERROR_*_CONTENT_EXPANSION=''` controls the failed-command symbol
- `POWERLEVEL9K_COMMAND_EXECUTION_TIME_THRESHOLD=2` controls when command duration is shown

## Adding a New Program

1. Create the content directory: `mkdir dotfiles/newprogram`
2. Declare the target under `home/`, mirroring its path:

```bash
printf '{{ joinPath .chezmoi.workingTree "newprogram" "config" }}\n' \
  > dotfiles/home/dot_config/newprogram/symlink_config.tmpl
```

3. Review and apply:

```bash
cd ~/dotfiles
chezmoi diff
chezmoi apply
```

For a file that should be copied or templated instead of linked, use
`chezmoi add ~/.newprogram/config` (copy) or `chezmoi add --template …`, then
`chezmoi chattr` to adjust attributes. Source-state naming: `dot_` = leading `.`,
`symlink_` = symlink, `private_` = `0600`, `executable_` = `+x`, `.tmpl` = render.

## Git Submodules

Plugins and themes are git submodules.

### Update Submodules

```bash
git submodule update --remote
```

### Add New Submodule

```bash
git submodule add <repository-url> <program>/ext/<name>
```

## Uninstall

```bash
chezmoi purge --dry-run   # show what would be deleted
chezmoi purge             # delete targets, config, and state
chezmoi destroy ~/.zshrc  # or delete a single target
```

The symlinks point into `~/dotfiles`, so removing the clone breaks them unless the
links are removed first.

## License

MIT
