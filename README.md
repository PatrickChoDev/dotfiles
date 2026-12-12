# Dotfiles

Personal configuration files for vim, neovim, ghostty, rex, and zsh.

## Quick Start

This repo is managed with [chezmoi](https://www.chezmoi.io/). The deployable tree
lives in `home/` (see `.chezmoiroot`); a host config decides where it lands.

```bash
git clone --recursive https://github.com/PatrickChoDev/dotfiles.git ~/dotfiles

# One-time host setup
brew install chezmoi   # or: sh -c "$(curl -fsLS get.chezmoi.io)"
mkdir -p ~/.config/chezmoi
cat > ~/.config/chezmoi/chezmoi.toml <<'TOML'
sourceDir = "~/dotfiles"

[edit]
command = "nvim"

[data.ghostty]
font-size = 12

[data.tmux]
status-interval = 5
TOML

chezmoi diff    # review what would change
chezmoi apply   # create symlinks and render machine-local overrides
```

Without chezmoi (plain symlinks only, no per-machine templating):

```bash
cd ~/dotfiles
./install.sh --list   # programs and their status
./install.sh          # install everything
./install.sh vim      # or a single program
./uninstall.sh        # remove the symlinks again
```

## chezmoi Layout

- `.chezmoiroot` contains `home`, so only `home/` is deployed. `install.sh`,
  `uninstall.sh`, `lib/`, and the module directories stay repo-only.
- Symlinks are declared as templates, e.g. `home/symlink_dot_zshrc.tmpl` holds
  `{{ joinPath .chezmoi.workingTree "zsh" ".zshrc" }}`. Targets are absolute
  paths into the clone, identical to the ones `install.sh` creates.
- Source paths mirror the target paths: `home/dot_config/ghostty/symlink_config.tmpl`
  becomes `~/.config/ghostty/config` (`dot_` = leading `.`, `symlink_` = symlink,
  `.tmpl` = render).
- Machine-local overrides are rendered, not linked:
  `home/dot_config/ghostty/local.tmpl` → `~/.config/ghostty/local` and
  `home/dot_tmux/local.conf.tmpl` → `~/.tmux/local.conf`, fed by `[data.ghostty]`
  and `[data.tmux]` in the host config. They are excluded from the `links.sh`
  files so the fallback installer never overwrites them.
- `~/.config/chezmoi/chezmoi.toml` is machine-specific and untracked; keep
  `sourceDir` and the `[data.*]` values there.

Common commands:

| Command | Purpose |
| --- | --- |
| `chezmoi status` / `chezmoi diff` | Show drift between `$HOME` and `home/` |
| `chezmoi apply` | Create/update symlinks and rendered files |
| `chezmoi edit --apply ~/.tmux/local.conf` | Edit a rendered file through the source |
| `chezmoi add --template ~/.foo` | Start managing an existing file |
| `chezmoi verify` | Non-zero exit when `$HOME` differs from the source state |

To manage a new file: add the source entry (e.g.
`home/symlink_dot_config_new.tmpl`), run `chezmoi diff`, then `chezmoi apply`.
Add a matching `<module>/links.sh` entry only if the plain-symlink fallback must
know about it.

## What It Does

- Creates symlinks from your home directory to this repository
- Automatically initializes git submodules (plugins/themes)
- Detects conflicts and creates timestamped backups
- All backups in one session share the same timestamp

## Status Indicators

- **✓ installed** - Already correctly linked
- **⚠ conflict** - File exists but not linked correctly
- **○ not installed** - Ready to install

## Features

- ✅ Automatic git submodule initialization
- ✅ Conflict detection with backup creation
- ✅ Shared backup timestamp per session
- ✅ Individual or bulk installation
- ✅ Idempotent (safe to run multiple times)

## Machine-Local Overrides

Keep shared defaults on the main branch and put machine-specific patches in ignored
local override files. Use branches for experiments, not long-lived per-machine
configuration.

Supported local hooks:

- `zsh/.zsh/local/env.zsh` or `zsh/.zsh/local/pre/*.zsh` for early env knobs
- `zsh/.zsh/local/*.zsh` for machine-local zsh settings
- `nvim/local.lua` for machine-local Neovim settings
- `mise/local.toml` (linked to `~/.config/mise/config.local.toml`) for machine-local mise tools; add with `mise use --path ~/.config/mise/config.local.toml <tool>`
- `[data.tmux]` in `~/.config/chezmoi/chezmoi.toml` → rendered `~/.tmux/local.conf`
- `[data.ghostty]` in `~/.config/chezmoi/chezmoi.toml` → rendered `~/.config/ghostty/local`

Examples:

```bash
mkdir -p zsh/.zsh/local
printf 'export WORKSPACE="$HOME/Developer"\n' > zsh/.zsh/local/10-paths.zsh
printf 'typeset -g POWERLEVEL9K_COMMAND_EXECUTION_TIME_THRESHOLD=2\n' > zsh/.zsh/local/env.zsh

cat > nvim/local.lua <<'EOF'
vim.opt.colorcolumn = '100'
EOF
```

Per-machine tmux/ghostty overrides go through chezmoi data instead of repo files:

```bash
chezmoi edit-config   # add e.g. status-interval under [data.tmux]
chezmoi apply
```

### Zsh Prompt

The zsh prompt uses Powerlevel10k from `zsh/.zsh/plugins/powerlevel10k` with a
small config at `zsh/.zsh/.p10k.zsh`. It starts from P10k's bundled Pure preset
and uses the custom arrow for success and custom cross for failed commands.

- `POWERLEVEL9K_PROMPT_CHAR_OK_*_CONTENT_EXPANSION=''` controls the success symbol
- `POWERLEVEL9K_PROMPT_CHAR_ERROR_*_CONTENT_EXPANSION=''` controls the failed-command symbol
- `POWERLEVEL9K_COMMAND_EXECUTION_TIME_THRESHOLD=2` controls when command duration is shown

## Adding New Programs

1. Create directory: `mkdir dotfiles/newprogram`
2. Add install script:

```bash
#!/usr/bin/env bash
# Description: Your program description
# Installs: ~/.config/newprogram/config

set -e

PROGRAM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(dirname "$PROGRAM_DIR")"

if [ -f "$DOTFILES_DIR/lib/common.sh" ]; then
    source "$DOTFILES_DIR/lib/common.sh"
else
    echo "Error: Cannot find common.sh library"
    exit 1
fi

print_info "Installing newprogram..."
init_submodules "$PROGRAM_DIR"
create_symlink "$PROGRAM_DIR/config" "$HOME/.config/newprogram/config"
print_success "Newprogram installation completed!"
```

3. Make executable: `chmod +x dotfiles/newprogram/install.sh`
4. Add to `PROGRAMS` array in `install.sh`

## Git Submodules

Plugins and themes are managed as git submodules. The install scripts automatically clone them if missing.

### Update Submodules

```bash
git submodule update --remote
```

### Add New Submodule

```bash
git submodule add <repository-url> <program>/ext/<name>
```

## License

MIT
