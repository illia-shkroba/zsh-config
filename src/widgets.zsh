#!/usr/bin/env zsh

SCRIPT_DIR="$(dirname "$(readlink -e "$0")")"

source "$SCRIPT_DIR/aliases.sh"

fzf-c-widget() {
  setopt localoptions pipefail no_aliases 2> /dev/null
  local dir="$(
    FZF_DEFAULT_COMMAND=${FZF_CTRL_F_COMMAND:-} \
      FZF_DEFAULT_OPTS=$(__fzf_defaults "--reverse --walker=dir,follow,hidden --scheme=path" "${FZF_CTRL_F_OPTS-} +m") \
      FZF_DEFAULT_OPTS_FILE='' $(__fzfcmd) < /dev/tty
  )"
  if [[ -z $dir ]]; then
    zle redisplay
    return 0
  fi
  zle push-line # Clear buffer. Auto-restored on next prompt.
  BUFFER=" c -- ${(q)dir:a}"
  zle accept-line
  local ret=$?
  unset dir # ensure this doesn't end up appearing in prompt expansion
  zle reset-prompt
  return $ret
}

zle -N fzf-c-widget

FZF_TMUX_BINDS='--bind ctrl-x:"execute-silent(tmux split-window -v -c {})+abort" --bind ctrl-v:"execute-silent(tmux split-window -h -c {})+abort" --bind ctrl-t:"execute-silent(tmux new-window -c {})+abort"'

FZF_CTRL_F_COMMAND='find -L -mindepth 1 -maxdepth 1 -type d'
if builtin type eza > /dev/null; then
  FZF_CTRL_F_OPTS='--preview "eza -ldgF --color=always --icons=auto {}"'
else
  FZF_CTRL_F_OPTS='--preview "ls -ldF --color=always {}"'
fi
FZF_CTRL_F_OPTS+=" $FZF_TMUX_BINDS"
FZF_CTRL_T_COMMAND='find -L -mindepth 1 -maxdepth 1'
if builtin type fzf-preview.sh > /dev/null; then
  FZF_CTRL_T_OPTS='--preview "fzf-preview.sh {}"'
else
  FZF_CTRL_T_OPTS='--preview "bat -n --color=always {}"'
fi
FZF_ALT_C_OPTS=$FZF_TMUX_BINDS

command-widget() {
  zle push-line # Clear buffer. Auto-restored on next prompt.
  BUFFER=" $*"
  zle accept-line
  local ret=$?
  zle reset-prompt
  return $ret
}

c-up-widget() {
  command-widget "c .."
}

zle -N c-up-widget

c-last-widget() {
  command-widget "c -"
}

zle -N c-last-widget

ATUIN_CWD_HISTORY_COMMAND='atuin search --cwd=. --print0 --format "{command}"'
ATUIN_HISTORY_COMMAND='atuin search --print0 --format "{command}"'

ATUIN_HISTORY_SWITCH_BIND="alt-s:transform:
  if [ \"\$FZF_PROMPT\" = 'cwd> ' ]; then
    echo 'change-prompt(global> )+reload($ATUIN_HISTORY_COMMAND)'
  else
    echo 'change-prompt(cwd> )+reload($ATUIN_CWD_HISTORY_COMMAND)'
  fi"

cwd-history-widget() {
  local query=$LBUFFER
  LBUFFER="$(fzf < /dev/null \
    --bind "start:reload($ATUIN_CWD_HISTORY_COMMAND)" \
    --scheme history \
    --no-sort \
    --delimiter '\t' \
    --read0 \
    --ansi \
    --height "${FZF_TMUX_HEIGHT:-40%}" \
    --min-height 20+ \
    --highlight-line \
    --wrap \
    --wrap-sign ' ↳ ' \
    --tac \
    --prompt 'cwd> ' \
    "--query=${query:+^$query }" \
    --bind alt-e:"execute(nvim <<<{})" \
    --bind ctrl-r:toggle-sort \
    --bind ctrl-z:ignore \
    --bind "$ATUIN_HISTORY_SWITCH_BIND")"
  local ret=$?

  # `fzf` got closed without picking any entry.
  # Initial query has to be restored.
  if [ "$ret" -eq 130 ]; then
    LBUFFER=$query
  fi

  zle reset-prompt
  return $ret
}

zle -N cwd-history-widget

history-widget() {
  local query=$LBUFFER
  LBUFFER="$(fzf < /dev/null \
    --bind "start:reload($ATUIN_HISTORY_COMMAND)" \
    --scheme history \
    --no-sort \
    --delimiter '\t' \
    --read0 \
    --ansi \
    --height "${FZF_TMUX_HEIGHT:-40%}" \
    --min-height 20+ \
    --highlight-line \
    --wrap \
    --wrap-sign ' ↳ ' \
    --tac \
    --prompt 'global> ' \
    "--query=${query:+^$query }" \
    --bind alt-e:"execute(nvim <<<{})" \
    --bind ctrl-r:toggle-sort \
    --bind ctrl-z:ignore \
    --bind "$ATUIN_HISTORY_SWITCH_BIND")"
  local ret=$?

  # `fzf` got closed without picking any entry. Initial query has to be restored.
  if [ "$ret" -eq 130 ]; then
    LBUFFER=$query
  fi

  zle reset-prompt
  return $ret
}

zle -N history-widget

status-widget() {
  command-widget "if git rev-parse --is-inside-git-dir > /dev/null 2>&1; then git status; else c_ls -A; fi"
}

zle -N status-widget

zi-widget() {
  command-widget "zi"
}

zle -N zi-widget

autoload edit-command-line
zle -N edit-command-line
zstyle :zle:edit-command-line editor nvim \
  '+setlocal filetype=sh' \
  '+History' \
  '+normal p'
