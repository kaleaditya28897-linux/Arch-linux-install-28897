#!/bin/bash

log_shell_warning() {
    local message="$1"
    if declare -f print_warning >/dev/null 2>&1; then
        print_warning "$message"
    else
        echo "Warning: $message" >&2
    fi
}

resolve_shell_path() {
    local shell_input="$1"
    case "$shell_input" in
        bash|/bin/bash) echo "/bin/bash" ;;
        fish|/usr/bin/fish|/bin/fish)
            local fish_path
            fish_path=$(command -v fish 2>/dev/null || true)
            if [ -n "$fish_path" ]; then
                echo "$fish_path"
            elif [ -x /usr/bin/fish ]; then
                echo "/usr/bin/fish"
            elif [ -x /bin/fish ]; then
                echo "/bin/fish"
            else
                echo "/usr/bin/fish"
            fi
            ;;
        *)
            if [ -n "$shell_input" ]; then
                log_shell_warning "Unknown shell '$shell_input'. Defaulting to /bin/zsh. To change later, run: chsh -s <path>"
            fi
            echo "/bin/zsh" ;;
    esac
}

apply_default_shell_config() {
    local shell_path="$1"
    local user="$2"

    case "$shell_path" in
        /bin/zsh)
            cat > "/home/${user}/.zshrc" << 'ZSHRC'
# Basic zsh configuration - will be replaced by post-install
export PATH="$HOME/.local/bin:$HOME/bin:$PATH"
export EDITOR="vim"
export VISUAL="vim"

# History
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt appendhistory
setopt sharehistory
setopt hist_ignore_dups

# Basic aliases
alias ls='ls --color=auto'
alias ll='ls -la'
alias la='ls -A'
alias l='ls -CF'
alias grep='grep --color=auto'
alias df='df -h'
alias du='du -h'
alias free='free -h'
alias ..='cd ..'
alias ...='cd ../..'

# Basic prompt (will be enhanced later)
PS1='%F{green}%n@%m%f:%F{blue}%~%f$ '

# Run neofetch on login (if available)
command -v fastfetch &> /dev/null && fastfetch || command -v neofetch &> /dev/null && neofetch
ZSHRC
            chown "${user}:${user}" "/home/${user}/.zshrc"
            ;;
        /bin/bash)
            cat > "/home/${user}/.bashrc" << 'BASHRC'
# Basic bash configuration - will be replaced by post-install if needed
export PATH="$HOME/.local/bin:$HOME/bin:$PATH"
export EDITOR="vim"
export VISUAL="vim"

# Simple prompt
PS1='\[\e[32m\]\u@\h\[\e[0m\]:\[\e[34m\]\w\[\e[0m\]\\$ '

# Show system info on login
if command -v fastfetch >/dev/null 2>&1; then
    fastfetch
elif command -v neofetch >/dev/null 2>&1; then
    neofetch
fi
BASHRC
            chown "${user}:${user}" "/home/${user}/.bashrc"
            ;;
        /usr/bin/fish|/bin/fish)
            mkdir -p "/home/${user}/.config/fish"
            cat > "/home/${user}/.config/fish/config.fish" << 'FISH'
# Basic fish configuration - will be replaced by post-install if needed
set -gx PATH $HOME/.local/bin $HOME/bin $PATH

# Simple prompt
function fish_prompt
    set_color green
    printf '%s@%s' $USER (hostname -s)
    set_color normal
    printf ':'
    set_color blue
    printf '%s' (prompt_pwd)
    set_color normal
    printf '$ '
end

# Show system info on login
if type -q fastfetch
    fastfetch
else if type -q neofetch
    neofetch
end
FISH
            chown -R "${user}:${user}" "/home/${user}/.config/fish"
            ;;
    esac
}
