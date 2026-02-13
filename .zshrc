# History
HISTSIZE=100000
SAVEHIST=100000
HISTFILE=~/.zsh_history
setopt SHARE_HISTORY
setopt HIST_IGNORE_ALL_DUPS

# Completions
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select

# Plugins (brew on macOS, /usr/share on Linux)
if [ -d "$(brew --prefix 2>/dev/null)/share/zsh-syntax-highlighting" ]; then
  source $(brew --prefix)/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
  source $(brew --prefix)/share/zsh-autosuggestions/zsh-autosuggestions.zsh
elif [ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]; then
  source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
  source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
fi

# Tools
eval "$(starship init zsh)"
eval "$(zoxide init zsh)"
source <(fzf --zsh)

# Aliases
alias ls="eza"
alias cat="bat"
[[ -o interactive ]] && alias cd="z"

export PATH="$HOME/.local/bin:$PATH"
export EDITOR=nvim

# Edit command line in nvim with Ctrl+X Ctrl+E
autoload -U edit-command-line
zle -N edit-command-line
bindkey '^X^E' edit-command-line

# Accept autosuggestion with Ctrl+Y (like lazyvim)
bindkey '^Y' autosuggest-accept
