DISABLE_MAGIC_FUNCTIONS="true"
COMPLETION_WAITING_DOTS="true"

function sesh-sessions() {
  {
    exec </dev/tty
    exec <&1
    sesh picker
    zle reset-prompt > /dev/null 2>&1 || true
  }
}

zle -N sesh-sessions
bindkey -M emacs '\es' sesh-sessions
bindkey -M vicmd '\es' sesh-sessions
bindkey -M viins '\es' sesh-sessions

() {
  local -a opts
  opts=(${(z)FZF_DEFAULT_OPTS})
  opts=("${(@)opts:#--color=*}")
  export FZF_DEFAULT_OPTS="${(j: :)opts}${opts:+ }--color=base16,fg:-1,bg:-1,preview-fg:-1,preview-bg:-1"
}

eval "$(fnm env --shell zsh)"

[[ -f "$HOME/.config/zsh/local.zsh" ]] && source "$HOME/.config/zsh/local.zsh"

codex() {
  local proxy="${CODEX_PROXY:-}"

  if [[ -n "$proxy" ]]; then
    ALL_PROXY="$proxy" \
    HTTPS_PROXY="$proxy" \
    HTTP_PROXY="$proxy" \
    NO_PROXY="localhost,127.0.0.1,::1,192.168.0.0/16,10.0.0.0/8,172.16.0.0/12" \
    command codex "$@"
  else
    printf 'CODEX_PROXY is not set. Run Codex without proxy? [y/N] '
    read -r reply

    if [[ "$reply" == [yY] ]]; then
      command codex "$@"
    else
      return 1
    fi
  fi
}
