# ls after every directory change; skipped in subshells and when output is not a terminal
_ls_after_cd() { [[ -t 1 ]] && (( ! ZSH_SUBSHELL )) && ls; }
autoload -Uz add-zsh-hook && add-zsh-hook chpwd _ls_after_cd
