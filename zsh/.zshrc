export PROFILING_MODE=0
if [ $PROFILING_MODE -ne 0 ]; then
	zmodload zsh/zprof
fi

# Get the directory where this .zshrc file is located
ZSHRC_DIR=${${(%):-%x}:A:h}

fpath=(~/.zfunc $fpath)

source $(brew --prefix)/opt/antidote/share/antidote/antidote.zsh
antidote load ~/.zsh_plugins.txt

# User configuration

bindkey -v

# Helper to bind keys in all modes
bindkey-all() {
    bindkey "$@"
    bindkey -M viins "$@"
    bindkey -M vicmd "$@"
}

# Make ESC switch to vi command mode instantly
bindkey -M viins '^[' vi-cmd-mode

# Vi mode clipboard integration
vi-yank-to-clipboard() {
	zle vi-yank
	echo -n "$CUTBUFFER" | pbcopy
}
zle -N vi-yank-to-clipboard

vi-paste-from-clipboard() {
	CUTBUFFER=$(pbpaste)
	zle vi-put-after
}
zle -N vi-paste-from-clipboard

bindkey -M vicmd 'y' vi-yank-to-clipboard
bindkey -M vicmd 'p' vi-paste-from-clipboard
bindkey -M viins '^V' vi-paste-from-clipboard

# The builtin clear-screen widget (bound to ^L everywhere by default) erases
# the display, which tmux scrolls into pane history but Rex drops outright --
# confirmed live, `l (which sends a raw ^L into the shell, see init.lua)
# wiped scrollback instead of just scrolling the prompt to the top. Rex's own
# native clear action (com.superlogical.terminal.clear) is no better here --
# it wipes scrollback unconditionally by design, no flag to keep it. Printing
# blank lines instead only ever scrolls; it can't erase history on any
# terminal, so this is the only way to get tmux's behavior under Rex.
#
# Scrolling a full screen of blank lines leaves the cursor pinned on the
# bottom row -- once you're there, a linefeed scrolls instead of moving the
# cursor down -- so without the explicit cursor-home, reset-prompt draws the
# new prompt at the bottom instead of the top. CUP (cursor position) is a
# pure move, not an erase, so it's as safe as the blank lines themselves.
rex-safe-clear-screen() {
	local lines=${LINES:-$(tput lines 2>/dev/null)}
	local i
	for ((i = 0; i < lines; i++)); do
		print
	done
	print -n '\e[H'
	zle reset-prompt
}
zle -N clear-screen rex-safe-clear-screen

# Edit command line in nvim, in a popup pane (Rex) or tmux popup, whichever
# this shell is running under.
edit-command-line-popup() {
	local tmpfile=$(mktemp)
	print -rn -- "$BUFFER" > "$tmpfile"
	if [[ -n "$REX_SESSION" ]]; then
		rex do edit_command_line file="$tmpfile"
	else
		tmux popup -E -w 90% -h 90% "nvim '+normal! G$' '$tmpfile'"
	fi
	if [[ -f "$tmpfile" ]]; then
		BUFFER=$(cat "$tmpfile")
		CURSOR=${#BUFFER}
		rm -f "$tmpfile"
	fi
	zle reset-prompt
}
zle -N edit-command-line-popup
bindkey -M vicmd 'v' edit-command-line-popup

setopt glob_dots
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' ignored-patterns '.git' 'node_modules'
zstyle ':completion:*' special-dirs false
zstyle ':completion:*:*:make:*' tag-order 'targets'
zstyle ':fzf-tab:*' fzf-command ftb-tmux-popup

# Check that the function `starship_zle-keymap-select()` is defined.
# xref: https://github.com/starship/starship/issues/3418
if [[ "${widgets[zle - keymap - select]#user:}" == "starship_zle-keymap-select" ||
	"${widgets[zle - keymap - select]#user:}" == "starship_zle-keymap-select-wrapped" ]]; then
	zle -N zle-keymap-select ""
fi
eval "$(starship init zsh)"

unsetopt BEEP

# shellcheck source=/dev/null
[[ -f "$HOME/.local/bin/env" ]] && source "$HOME/.local/bin/env"
[[ -f "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"

alias vim=nvim
alias gitroot='cd $(git rev-parse --show-toplevel)'
alias tmuxroot='cd $(tmux display-message -p -F "#{session_path}")'
# Was the same as tmuxroot, but that depends on tmux's session_path, which a
# bare Rex pane has no equivalent of at all. git's own repo root works the
# same way under both, and matches what this was actually used for anyway.
# unalias first: a shell that sourced the old alias-based version can't
# redefine it as a function otherwise (zsh expands the stale alias while
# parsing "root() {", which breaks the syntax).
unalias root 2>/dev/null
root() {
	local dir
	if dir=$(git rev-parse --show-toplevel 2>/dev/null); then
		cd "$dir"
	else
		cd "$(tmux display-message -p -F "#{session_path}")"
	fi
}

alias l='ls -lah'
alias la='ls -lAh'
alias ll='ls -lh'
alias ls='ls -G'
alias lsa='ls -lah'

alias g='git'
alias gs='git status'
alias gst='git stash'
alias ga='git add'
alias gc='git commit'
alias gco='git checkout'
alias gb='git branch'
alias gp='git push'
alias gu='git pull'
alias gd='git diff'

git() {
	if [ $# -eq 0 ]; then
		command git status
	else
		command git "$@"
	fi
}

alias lg='lazygit'
bindkey -s '^G' 'lazygit\n'

# Required for project level session set up
alias code='env -u TMUX -u VIRTUAL_ENV code'
alias cursor='env -u TMUX -u VIRTUAL_ENV cursor'

# Set up fzf key bindings and fuzzy completion
# Disable ctrl+r (handled by Atuin), disable alt+c (not used)
# shellcheck source=/dev/null
FZF_CTRL_R_COMMAND='' FZF_ALT_C_COMMAND='' source <(fzf --zsh)

# Rex sends ctrl+i as a disambiguated CSI-u sequence (ESC[105;5u) rather than
# the legacy byte Tab also uses, so the ^I binding above never matches it
# there and it falls through to zle's "unbound sequence" handling instead.
# Plain Tab is unaffected -- it has no ctrl held, so no disambiguation
# applies, and it still sends the legacy byte.
bindkey '^[[105;5u' fzf-completion

# Atuin + fzf integration
source ${ZSHRC_DIR}/atuin-fzf-integration.zsh

# FZF_DEFAULT_OPTS/FZF_DEFAULT_COMMAND live in .zshenv instead -- see the
# comment there for why.

export FZF_CTRL_T_COMMAND="fd --strip-cwd-prefix --hidden --follow --exclude .git"
export FZF_CTRL_T_OPTS="\
  --multi \
  --prompt '📄  ' \
  --walker-skip .git,node_modules,target,.venv \
  --header 'CTRL-D (zoxide) | CTRL-F (files) | CTRL-V (open) | CTRL-Y (copy)' \
  --preview 'fzf-preview {}' \
  --bind 'ctrl-/:change-preview-window(down|hidden|)' \
  --bind 'ctrl-y:execute-silent(readlink -f {} | pbcopy)+abort' \
  --bind 'ctrl-d:change-prompt(📁  )+reload(zoxide query -l)' \
  --bind 'ctrl-f:change-prompt(📄  )+reload($FZF_CTRL_T_COMMAND)' \
  --bind 'ctrl-v:become:nvim {+} > /dev/tty'"
bindkey-all "^u" kill-whole-line
bindkey-all "^f" forward-word

# Use fd (https://github.com/sharkdp/fd) for listing path candidates.
# - The first argument to the function ($1) is the base path to start traversal
# - See the source code (completion.{bash,zsh}) for the details.
_fzf_compgen_path() {
	fd --hidden --exclude .git . "$1"
}

# Use fd to generate the list for directory completion
_fzf_compgen_dir() {
	fd --type=d --hidden --exclude .git . "$1"
}

# Resolve symlinks when storing paths in zoxide
# https://man.archlinux.org/man/zoxide.1.en
export _ZO_RESOLVE_SYMLINKS=1
zsh-defer eval "$(zoxide init zsh --cmd cd)"

if [[ $- =~ i ]] && [[ -z "$TMUX" ]] && [[ -z "$REX_BLOCK" ]]; then
	session_name="default"
	if [[ "$PWD" != "$HOME" ]]; then
		session_name=$(basename "$PWD")
	fi
	tmux new -A -s "$session_name" && exit
fi

eval "$(mise activate zsh)"

zsh-defer source ${ZSHRC_DIR}/fzf-git-overrides.zsh
zsh-defer source ${ZSHRC_DIR}/pre-commit-auto-install.zsh

function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd <"$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && (builtin cd -- "$cwd" || exit 1)
	rm -f -- "$tmp"
}

if [ $PROFILING_MODE -ne 0 ]; then
	zprof
fi
