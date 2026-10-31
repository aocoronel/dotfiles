# Do not load if interactive
[[ $- != *i* ]] && return

# Simple prompt
export PS1='\w \$ '

# YYYY-MM-DD HH:MM:SS
HISTTIMEFORMAT="%F %T "

source "$HOME/.config/env"
source "$HOME/.config/secrets"
source "$HOME/.config/shalias"

if __tp_executable=$(command -v tp); then
  cd() {
    if __tp_path=$($__tp_executable "$@"); then
      [[ "$__tp_path" != "" ]] && \builtin cd "$__tp_path"
    fi
  }
fi
