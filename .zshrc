# History
HISTSIZE=100000
SAVEHIST=100000
HISTFILE=~/.zsh_history
setopt SHARE_HISTORY
setopt HIST_IGNORE_ALL_DUPS

# Completions
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select

# PATH (set before tool inits so zoxide/fzf/nvim are found on login shells)
export PATH="$HOME/.local/bin:$PATH"
[ -d /opt/nvim-linux-x86_64/bin ] && export PATH="$PATH:/opt/nvim-linux-x86_64/bin"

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

export EDITOR=nvim

# Edit command line in nvim with Ctrl+X Ctrl+E
autoload -U edit-command-line
zle -N edit-command-line
bindkey '^X^E' edit-command-line

# Accept autosuggestion with Ctrl+Y (like lazyvim)
bindkey '^Y' autosuggest-accept
alias cr="claude --dangerously-skip-permissions --resume"
alias cc="claude --dangerously-skip-permissions"

# System updates: no background installs (see /etc/apt/apt.conf.d/20auto-upgrades).
# apt-daily.timer refreshes the package cache. Warn at shell start; apply with `sysup`.
if [[ -o interactive && -x /usr/lib/update-notifier/apt-check ]]; then
    # apt-check spawns Python and parses the whole apt cache (~2s) — far too slow to
    # run inline on every shell. Instead read a cached "TOTAL;SECURITY" value and
    # refresh it in the background when older than 1h (apt-daily.timer keeps apt's
    # own cache current regardless). First shell after boot may show nothing until
    # the background refresh lands; the next shell picks it up.
    _apt_cache="${XDG_CACHE_HOME:-$HOME/.cache}/apt-check-count"
    [[ -d ${_apt_cache:h} ]] || mkdir -p ${_apt_cache:h}
    if [[ ! -f "$_apt_cache" || -n $(find "$_apt_cache" -mmin +60 2>/dev/null) ]]; then
        ( /usr/lib/update-notifier/apt-check 2>&1 | tail -n 1 > "$_apt_cache.tmp" 2>/dev/null \
            && mv "$_apt_cache.tmp" "$_apt_cache" ) &!
    fi
    if [[ -f "$_apt_cache" ]]; then
        _apt_check=$(<"$_apt_cache")
        _apt_total=${_apt_check%;*}
        _apt_sec=${_apt_check#*;}
        if [[ "$_apt_total" == <-> && "$_apt_total" -gt 0 ]]; then
            print -P "%F{yellow}⚠ ${_apt_total} package update(s) pending (${_apt_sec} security). Run %F{cyan}sysup%F{yellow} to apply.%f"
        fi
        unset _apt_check _apt_total _apt_sec
    fi
    unset _apt_cache
fi

sysup() {
    echo "â Refreshing package list..."
    sudo apt-get update -qq || return $?
    local upgradable
    upgradable=$(apt list --upgradable 2>/dev/null | tail -n +2)
    if [[ -z "$upgradable" ]]; then
        echo "â Already up to date."
        return 0
    fi
    echo
    echo "Packages to upgrade:"
    echo "$upgradable" | sed 's/^/  /'
    echo
    if echo "$upgradable" | grep -qE '^(linux-image|linux-headers|linux-generic|nvidia-)'; then
        echo "⚠  Kernel and/or NVIDIA in this list â reboot required after install."
        echo "   Make sure no training jobs are running before continuing."
        echo
    fi
    local ans
    read "ans?Apply? [y/N] "
    [[ "$ans" == [Yy]* ]] || { echo "Aborted."; return 1; }
    sudo apt-get full-upgrade -y
    echo
    if [[ -f /var/run/reboot-required ]]; then
        echo "⚠  Reboot required: $(cat /var/run/reboot-required 2>/dev/null)"
        [[ -f /var/run/reboot-required.pkgs ]] && echo "   Triggering packages:" && sed 's/^/     /' /var/run/reboot-required.pkgs
    fi
}


# Conda — lazy init. The stock `conda init` block spawns Python TWICE per shell
# (shell.zsh hook + auto-activate base): ~1.2s warm, ~4.5s cold — ~95% of shell
# startup. Instead defer all of it: the shim below replaces itself with the real
# conda integration on the first `conda` call. auto_activate_base is set false
# (conda config), so no env auto-activates and `python` stays the system python.
# NOTE: re-running `conda init zsh` will re-append the slow eager block — if startup
# ever regresses, delete the `>>> conda initialize >>>` block it adds and keep this.
_conda_lazy_init() {
    unset -f conda _conda_lazy_init 2>/dev/null
    __conda_setup="$('/home/dani/miniconda3/bin/conda' 'shell.zsh' 'hook' 2> /dev/null)"
    if [ $? -eq 0 ]; then
        eval "$__conda_setup"
    elif [ -f "/home/dani/miniconda3/etc/profile.d/conda.sh" ]; then
        . "/home/dani/miniconda3/etc/profile.d/conda.sh"
    else
        export PATH="/home/dani/miniconda3/bin:$PATH"
    fi
    unset __conda_setup
}
conda() { _conda_lazy_init; conda "$@"; }


# The next line updates PATH for the Google Cloud SDK.
if [ -f '/home/dani/google-cloud-sdk/path.zsh.inc' ]; then . '/home/dani/google-cloud-sdk/path.zsh.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/home/dani/google-cloud-sdk/completion.zsh.inc' ]; then . '/home/dani/google-cloud-sdk/completion.zsh.inc'; fi
