#!/bin/bash
#
# Chroot Setup Script
# Runs inside the chroot environment during installation
#

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() {
    echo -e "${BLUE}[CHROOT]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[CHROOT]${NC} $1"
}

print_error() {
    echo -e "\033[0;31m[ERROR]\033[0m $1"
}

# Source variables from main installer
if [ -f /root/arch-install/install-vars.sh ]; then
    source /root/arch-install/install-vars.sh
else
    echo "Error: install-vars.sh not found!"
    exit 1
fi
DEFAULT_SHELL=${DEFAULT_SHELL:-/bin/zsh}
case "$DEFAULT_SHELL" in
    bash|/bin/bash) SHELL_PATH="/bin/bash" ;;
    fish|fsh|/usr/bin/fish|/bin/fish) SHELL_PATH="/usr/bin/fish" ;;
    zsh|/bin/zsh|"") SHELL_PATH="/bin/zsh" ;;
    *) SHELL_PATH="/bin/zsh" ;;
esac

# Set timezone
print_info "Setting timezone to $TIMEZONE..."
ln -sf "/usr/share/zoneinfo/${TIMEZONE}" /etc/localtime
hwclock --systohc

# Set locale
print_info "Setting locale to $LOCALE..."
sed -i "s/#$LOCALE/$LOCALE/" /etc/locale.gen
sed -i "s/#en_US.UTF-8/en_US.UTF-8/" /etc/locale.gen  # Always enable en_US.UTF-8
locale-gen
echo "LANG=$LOCALE" > /etc/locale.conf
echo "KEYMAP=$KEYMAP" > /etc/vconsole.conf

# Set hostname
print_info "Setting hostname to $HOSTNAME..."
echo "$HOSTNAME" > /etc/hostname
cat > /etc/hosts << EOF
127.0.0.1   localhost
::1         localhost
127.0.1.1   $HOSTNAME.localdomain $HOSTNAME
EOF

# Configure pacman
print_info "Configuring pacman..."
sed -i 's/#Color/Color/' /etc/pacman.conf
sed -i 's/#ParallelDownloads/ParallelDownloads/' /etc/pacman.conf
sed -i 's/#VerbosePkgLists/VerbosePkgLists/' /etc/pacman.conf

# Add multilib repository (needed for some 32-bit packages)
if ! grep -q "^\[multilib\]" /etc/pacman.conf; then
    cat >> /etc/pacman.conf << EOF

[multilib]
Include = /etc/pacman.d/mirrorlist
EOF
fi

pacman -Sy

# Set root password
print_info "Setting root password..."
echo "root:$ROOT_PASSWORD" | chpasswd

# Create user
print_info "Creating user $USERNAME..."
useradd -m -G wheel,audio,video,storage,optical,network,power,uucp,input -s "$SHELL_PATH" "$USERNAME"
echo "$USERNAME:$USER_PASSWORD" | chpasswd

# Configure sudo
print_info "Configuring sudo..."
sed -i 's/# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers
# Allow wheel group to use sudo without password for specific commands (optional)
echo "$USERNAME ALL=(ALL) NOPASSWD: /usr/bin/pacman" >> /etc/sudoers.d/10-installer

# Install and configure GRUB
print_info "Installing GRUB bootloader..."
if [ "$IS_UEFI" = "true" ]; then
    print_info "Detected UEFI system"
    grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB --recheck
else
    print_info "Detected BIOS/Legacy system"
    grub-install --target=i386-pc --recheck "$DISK"
fi

# Configure GRUB
print_info "Configuring GRUB..."
sed -i 's/GRUB_TIMEOUT=5/GRUB_TIMEOUT=3/' /etc/default/grub
sed -i 's/#GRUB_DISABLE_OS_PROBER=false/GRUB_DISABLE_OS_PROBER=false/' /etc/default/grub

# Generate GRUB config
grub-mkconfig -o /boot/grub/grub.cfg

# Enable essential services
print_info "Enabling essential services..."
systemctl enable NetworkManager
systemctl enable sshd
systemctl enable fstrim.timer  # For SSD TRIM support

# Configure mkinitcpio
print_info "Regenerating initramfs..."
mkinitcpio -P

# Create directories for user
print_info "Setting up user directories..."
mkdir -p "/home/${USERNAME}"/{Documents,Downloads,Pictures,Videos,Projects,Scripts}
chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}"

print_info "Setting up shell configuration..."
case "$SHELL_PATH" in
    /bin/zsh)
        cat > "/home/${USERNAME}/.zshrc" << 'ZSHRC'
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
        chown "${USERNAME}:${USERNAME}" "/home/${USERNAME}/.zshrc"
        ;;
    /bin/bash)
        cat > "/home/${USERNAME}/.bashrc" << 'BASHRC'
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
        chown "${USERNAME}:${USERNAME}" "/home/${USERNAME}/.bashrc"
        ;;
    /usr/bin/fish)
        mkdir -p "/home/${USERNAME}/.config/fish"
        cat > "/home/${USERNAME}/.config/fish/config.fish" << 'FISH'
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
        chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}/.config/fish"
        ;;
esac

print_success "Chroot configuration complete!"
echo ""
echo "The system will continue with the main installer."
