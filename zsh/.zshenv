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
# --popup requires tmux 3.3+ or Zellij 0.44+ (fzf --help) and has reproducibly
# hung under Rex, so it's gated to tmux only rather than always-on.
_fzf_popup_opt=""
[[ -n "$TMUX" ]] && _fzf_popup_opt="--popup 80%"
export FZF_DEFAULT_OPTS="--height=80% $_fzf_popup_opt --ansi --border --layout=reverse --margin=1 --padding=1 \
    --bind 'ctrl-b:preview-page-up' \
    --bind 'ctrl-d:preview-page-down' \
    --bind 'ctrl-f:preview-page-down' \
    --bind 'ctrl-y:execute-silent(readlink -f {} | pbcopy)+abort'"
unset _fzf_popup_opt
