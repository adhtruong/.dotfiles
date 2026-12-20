export GOPATH=$HOME/go
export XDG_CONFIG_HOME="$HOME/.config"

if [[ -n $SSH_CONNECTION ]]; then
	export EDITOR='vim'
else
	export EDITOR='nvim'
fi

# .zshenv (not .zshrc) because these are plain env vars, not aliases/
# functions -- this runs for every zsh invocation, including the
# non-interactive popup shells a multiplexer spawns, with no special-casing
# needed.
export FZF_DEFAULT_COMMAND='fd --type f --strip-cwd-prefix --hidden --follow --exclude .git'
# No --popup/--tmux here: it self-invokes `tmux display-popup` from inside
# fzf's own process, which only completes when fzf is already a real
# interactive shell's foreground process -- a tmux keybinding's `run-shell`
# never gives it one, so it hangs forever instead of erroring. Scripts that
# need an actual popup are bound via tmux's own `display-popup` (tmux.conf)
# or Rex's popup() (rex/.config/rex/init.lua) instead, both of which give
# fzf a real pty directly -- no flag needed here at all.
# --height=80% --margin=1 suit fzf run inline in a normal pane (keeps prior
# terminal output visible above it). A script bound inside a dedicated
# popup -- tmux's display-popup (tmux.conf), Rex's popup()
# (rex/.config/rex/init.lua), or tmux-pick's pick.tmux -- overrides these
# with its own explicit --height=100% --margin=0, since an already-sized
# popup would otherwise shrink again inside itself, leaving a gap.
export FZF_DEFAULT_OPTS="--height=80% --ansi --border --layout=reverse --margin=1 --padding=1 \
    --bind 'ctrl-b:preview-page-up' \
    --bind 'ctrl-d:preview-page-down' \
    --bind 'ctrl-f:preview-page-down' \
    --bind 'ctrl-y:execute-silent(readlink -f {} | pbcopy)+abort'"
