export ZSH="$HOME/.oh-my-zsh"
export EDITOR="nvim"
export CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN=1

# practically-unlimited history; zsh has no literal "infinite" value, oh-my-zsh's
# lib/history.zsh only raises HISTSIZE/SAVEHIST to a floor, so this sticks
HISTSIZE=999999999
SAVEHIST=999999999

ZSH_THEME="agnoster"

setopt glob_dots null_glob
setopt extendedhistory
setopt extendedglob

plugins=(git brew history aws history-substring-search kubectx kubectl azure)

# both completion fpath entries land BEFORE oh-my-zsh sources, so its
# single compinit run picks them up (avoids a second redundant compinit)
fpath+=${ZSH_CUSTOM:-${ZSH:-~/.oh-my-zsh}/custom}/plugins/zsh-completions/src
fpath+=(~/.docker/completions)
source "$ZSH/oh-my-zsh.sh"

# hide user@host when on DEFAULT_USER; over ssh always show a distinct "ssh host"
# segment. A pane on a remote Rex host starts from the Rex server, not from sshd,
# so SSH_CONNECTION is not set there; every Rex pane on Linux counts as remote.
prompt_context() {
  local who=""
  [[ "$USERNAME" != "$DEFAULT_USER" ]] && who="%n@"
  if [[ -n "$SSH_CONNECTION" || ( -n "$REX_BLOCK" && "$OSTYPE" != darwin* ) ]]; then
    prompt_segment magenta black "🌐 ${who}%m"
  elif [[ -n "$who" ]]; then
    prompt_segment "$AGNOSTER_CONTEXT_BG" "$AGNOSTER_CONTEXT_FG" "%(!.%{%F{$AGNOSTER_STATUS_ROOT_FG}%}.)%n@%m"
  fi
}

# Current kubectl context, like the AWS profile segment. Reads current-context from
# the kubeconfig (first file in $KUBECONFIG that sets one, as kubectl does) instead of
# running kubectl, which costs ~40ms on every prompt.
prompt_kube() {
  local cfg ctx
  for cfg in ${(s.:.)${KUBECONFIG:-$HOME/.kube/config}}; do
    [[ -r $cfg ]] || continue
    ctx=${${(M)${(f)"$(<$cfg)"}:#current-context:*}#current-context:}
    ctx=${ctx//[[:space:]\"\']/}
    [[ -n $ctx ]] && break
  done
  [[ -n $ctx ]] && prompt_segment cyan black "K8S: ${ctx:gs/%/%%}"
}

# agnoster's build_prompt has no slot for it: same segments, prompt_kube after AWS
build_prompt() {
  RETVAL=$?
  prompt_status
  prompt_virtualenv
  prompt_aws
  prompt_kube
  prompt_terraform
  prompt_context
  prompt_dir
  prompt_git
  prompt_bzr
  prompt_hg
  prompt_end
}

# arrow-up/down substring-search through history
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down

alias vim="nvim"
alias vimdiff="nvim -d"
alias cat="bat --paging=never -pp --style='plain' --theme=TwoDark"
alias la="ls -lAht"
alias psql="docker run -ti --rm alpine/psql"
tailf() { tail -f "$@" | bat --paging=never -l log --style='plain' --theme=TwoDark; }

# yazi's official cd-on-exit wrapper: without this, quitting yazi leaves
# the shell in the directory it started from, not the one you navigated to.
function y() {
	local tmp cwd
	tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
	command yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd" || builtin true
	command rm -f -- "$tmp"
}

export PATH="$HOME/.local/bin:$HOME/go/bin:$PATH"

# put brew on PATH (Apple Silicon: /opt/homebrew; Intel: /usr/local)
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

[[ -f ~/.fzf.zsh ]] && source ~/.fzf.zsh
command -v zoxide &>/dev/null && eval "$(zoxide init zsh)"
command -v mise   &>/dev/null && eval "$(mise activate zsh)"
