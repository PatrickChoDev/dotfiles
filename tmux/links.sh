DESCRIPTION="tmux terminal multiplexer configuration"
# ~/.tmux/local.conf is rendered by chezmoi from home/dot_tmux/local.conf.tmpl
# (values come from [data.tmux] in ~/.config/chezmoi/chezmoi.toml), so it is not
# linked here.
LINKS=(
  "tmux.conf -> ~/.tmux.conf"
  "plugins   -> ~/.tmux/plugins"
  "scripts   -> ~/.tmux/scripts"
)
