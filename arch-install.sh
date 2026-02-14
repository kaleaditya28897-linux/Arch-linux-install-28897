#!/bin/bash
#
# Arch Linux Installation Script
# A comprehensive script to install Arch Linux from the live environment
# Inspired by omarchy's minimalist aesthetic approach
#
# Usage: Run from Arch Linux live USB environment
#        curl -LO https://raw.githubusercontent.com/YOUR_REPO/arch-install.sh
#        chmod +x arch-install.sh
#        ./arch-install.sh
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Default values
HOSTNAME="archbox"
USERNAME=""
USER_PASSWORD=""
ROOT_PASSWORD=""
TIMEZONE="UTC"
LOCALE="en_US.UTF-8"
KEYMAP="us"
DISK=""
MOUNT_POINT="/mnt"
SWAP_SIZE="8G"
EFI_SIZE="512M"
BOOT_SIZE="1G"
DEFAULT_SHELL="/bin/zsh"

# Feature flags
INSTALL_DESKTOP=true
INSTALL_DEV_TOOLS=true
INSTALL_PENTEST_TOOLS=true
INSTALL_OFFICE=true

# Detect boot mode
is_uefi() {
    [ -d /sys/firmware/efi/efivars ]
}

# Print functions
print_banner() {
    clear
    echo -e "${PURPLE}"
    echo "╔══════════════════════════════════════════════════════════════════╗"
    echo "║                                                                  ║"
    echo "║     █████╗ ██████╗  ██████╗██╗  ██╗    ██╗     ██╗███╗   ██╗    ║"
    echo "║    ██╔══██╗██╔══██╗██╔════╝██║  ██║    ██║     ██║████╗  ██║    ║"
    echo "║    ███████║██████╔╝██║     ███████║    ██║     ██║██╔██╗ ██║    ║"
    echo "║    ██╔══██║██╔══██╗██║     ██╔══██║    ██║     ██║██║╚██╗██║    ║"
    echo "║    ██║  ██║██║  ██║╚██████╗██║  ██║    ███████╗██║██║ ╚████║    ║"
    echo "║    ╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝╚═╝  ╚═╝    ╚══════╝╚═╝╚═╝  ╚═══╝    ║"
    echo "║                                                                  ║"
    echo "║              Arch Linux Installation Script                      ║"
    echo "║                    Omarchy-Inspired Setup                        ║"
    echo "║                                                                  ║"
    echo "╚══════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_step() {
    echo ""
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}  $1${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
}

resolve_shell_path() {
    case "$1" in
        bash|/bin/bash) echo "/bin/bash" ;;
        fish|fsh|/usr/bin/fish|/bin/fish) echo "/usr/bin/fish" ;;
        zsh|/bin/zsh|"") echo "/bin/zsh" ;;
        *) print_warning "Unsupported shell '$1', defaulting to zsh"; echo "/bin/zsh" ;;
    esac
}

# Check if running as root
check_root() {
    if [ "$EUID" -ne 0 ]; then
        print_error "This script must be run as root"
        exit 1
    fi
}

# Check if running from Arch live environment
check_live_env() {
    if [ ! -f /etc/arch-release ]; then
        print_error "This script must be run from an Arch Linux live environment"
        exit 1
    fi
}

# Check internet connectivity
check_internet() {
    print_info "Checking internet connectivity..."
    if ! ping -c 1 archlinux.org &> /dev/null; then
        print_error "No internet connection. Please connect to the internet and try again."
        echo ""
        echo "For WiFi, use: iwctl"
        echo "  station wlan0 scan"
        echo "  station wlan0 get-networks"
        echo "  station wlan0 connect <SSID>"
        exit 1
    fi
    print_success "Internet connection verified"
}

# Update system clock
update_clock() {
    print_info "Updating system clock..."
    timedatectl set-ntp true
    sleep 2
    print_success "System clock synchronized"
}

# List available disks
list_disks() {
    echo ""
    echo -e "${YELLOW}Available disks:${NC}"
    echo ""
    lsblk -d -p -n -o NAME,SIZE,MODEL | grep -E "^/dev/(sd|nvme|vd)"
    echo ""
}

# Get user configuration
get_user_config() {
    print_step "System Configuration"

    # Hostname
    read -p "Enter hostname [archbox]: " input_hostname
    HOSTNAME=${input_hostname:-$HOSTNAME}

    # Username
    while [ -z "$USERNAME" ]; do
        read -p "Enter username: " USERNAME
        if [ -z "$USERNAME" ]; then
            print_warning "Username cannot be empty"
        fi
    done

    # User password
    while [ -z "$USER_PASSWORD" ]; do
        read -s -p "Enter password for $USERNAME: " USER_PASSWORD
        echo ""
        read -s -p "Confirm password: " confirm_pass
        echo ""
        if [ "$USER_PASSWORD" != "$confirm_pass" ]; then
            print_warning "Passwords do not match"
            USER_PASSWORD=""
        fi
    done

    # Root password
    while [ -z "$ROOT_PASSWORD" ]; do
        read -s -p "Enter root password: " ROOT_PASSWORD
        echo ""
        read -s -p "Confirm root password: " confirm_root
        echo ""
        if [ "$ROOT_PASSWORD" != "$confirm_root" ]; then
            print_warning "Passwords do not match"
            ROOT_PASSWORD=""
        fi
    done

    # Timezone
    echo ""
    echo "Common timezones: America/New_York, America/Los_Angeles, Europe/London, Asia/Tokyo"
    read -p "Enter timezone [UTC]: " input_tz
    TIMEZONE=${input_tz:-$TIMEZONE}

    # Keyboard layout
    read -p "Enter keyboard layout [us]: " input_keymap
    KEYMAP=${input_keymap:-$KEYMAP}

    # Shell selection
    read -p "Choose default shell [zsh/bash/fish] [zsh]: " input_shell
    DEFAULT_SHELL=$(resolve_shell_path "${input_shell:-zsh}")

    # Disk selection
    list_disks
    while [ -z "$DISK" ] || [ ! -b "$DISK" ]; do
        read -p "Enter disk to install to (e.g., /dev/sda or /dev/nvme0n1): " DISK
        if [ ! -b "$DISK" ]; then
            print_warning "Invalid disk: $DISK"
            DISK=""
        fi
    done

    # Swap size
    read -p "Enter swap size [8G]: " input_swap
    SWAP_SIZE=${input_swap:-$SWAP_SIZE}
    # Normalize swap size (ensure it ends with G)
    SWAP_SIZE="${SWAP_SIZE^^}"  # Convert to uppercase
    SWAP_SIZE="${SWAP_SIZE%GB}"  # Remove GB suffix if present
    SWAP_SIZE="${SWAP_SIZE%G}"   # Remove G suffix if present
    SWAP_SIZE="${SWAP_SIZE}G"    # Add G suffix

    # Feature selection
    echo ""
    echo -e "${YELLOW}Feature Selection:${NC}"
    read -p "Install desktop environment (Hyprland/i3)? [Y/n]: " install_de
    [[ "$install_de" =~ ^[Nn]$ ]] && INSTALL_DESKTOP=false

    read -p "Install development tools? [Y/n]: " install_dev
    [[ "$install_dev" =~ ^[Nn]$ ]] && INSTALL_DEV_TOOLS=false

    read -p "Install penetration testing tools? [Y/n]: " install_pentest
    [[ "$install_pentest" =~ ^[Nn]$ ]] && INSTALL_PENTEST_TOOLS=false

    read -p "Install office suite? [Y/n]: " install_office
    [[ "$install_office" =~ ^[Nn]$ ]] && INSTALL_OFFICE=false
}

# Confirm installation
confirm_install() {
    print_step "Installation Summary"

    echo -e "  Hostname:     ${GREEN}$HOSTNAME${NC}"
    echo -e "  Username:     ${GREEN}$USERNAME${NC}"
    echo -e "  Timezone:     ${GREEN}$TIMEZONE${NC}"
    echo -e "  Keymap:       ${GREEN}$KEYMAP${NC}"
    echo -e "  Target Disk:  ${RED}$DISK${NC}"
    echo -e "  Swap Size:    ${GREEN}$SWAP_SIZE${NC}"
    echo -e "  Boot Mode:    ${GREEN}$(is_uefi && echo 'UEFI' || echo 'BIOS/Legacy')${NC}"
    echo ""
    echo -e "  Features:"
    echo -e "    Desktop Environment: $([ "$INSTALL_DESKTOP" = true ] && echo "${GREEN}Yes${NC}" || echo "${RED}No${NC}")"
    echo -e "    Development Tools:   $([ "$INSTALL_DEV_TOOLS" = true ] && echo "${GREEN}Yes${NC}" || echo "${RED}No${NC}")"
    echo -e "    Pentest Tools:       $([ "$INSTALL_PENTEST_TOOLS" = true ] && echo "${GREEN}Yes${NC}" || echo "${RED}No${NC}")"
    echo -e "    Office Suite:        $([ "$INSTALL_OFFICE" = true ] && echo "${GREEN}Yes${NC}" || echo "${RED}No${NC}")"
    echo ""
    echo -e "${RED}WARNING: All data on $DISK will be erased!${NC}"
    echo ""

    read -p "Proceed with installation? [y/N]: " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        print_info "Installation cancelled"
        exit 0
    fi
}

# Partition the disk
partition_disk() {
    print_step "Partitioning Disk: $DISK"

    # Wipe existing partition table
    print_info "Wiping existing partition table..."
    wipefs -af "$DISK"
    sgdisk -Z "$DISK"

    if is_uefi; then
        print_info "Creating GPT partition table for UEFI..."

        # Create GPT partition table
        parted -s "$DISK" mklabel gpt

        # Determine partition naming (nvme vs sda)
        if [[ "$DISK" == *"nvme"* ]]; then
            PART_PREFIX="${DISK}p"
        else
            PART_PREFIX="${DISK}"
        fi

        # Create partitions
        # 1: EFI System Partition (512MB)
        # 2: Swap partition
        # 3: Root partition (rest of disk)

        parted -s "$DISK" mkpart "EFI" fat32 1MiB "${EFI_SIZE}"
        parted -s "$DISK" set 1 esp on
        parted -s "$DISK" mkpart "swap" linux-swap "${EFI_SIZE}" "$((512 + ${SWAP_SIZE%G} * 1024))MiB"
        parted -s "$DISK" mkpart "root" ext4 "$((512 + ${SWAP_SIZE%G} * 1024))MiB" 100%

        EFI_PART="${PART_PREFIX}1"
        SWAP_PART="${PART_PREFIX}2"
        ROOT_PART="${PART_PREFIX}3"

        # Format partitions
        print_info "Formatting partitions..."
        mkfs.fat -F32 "$EFI_PART"
        mkswap "$SWAP_PART"
        mkfs.ext4 -F "$ROOT_PART"

        # Mount partitions
        print_info "Mounting partitions..."
        mount "$ROOT_PART" "$MOUNT_POINT"
        mkdir -p "$MOUNT_POINT/boot/efi"
        mount "$EFI_PART" "$MOUNT_POINT/boot/efi"
        swapon "$SWAP_PART"

    else
        print_info "Creating MBR partition table for BIOS..."

        # Create MBR partition table
        parted -s "$DISK" mklabel msdos

        # Determine partition naming
        if [[ "$DISK" == *"nvme"* ]]; then
            PART_PREFIX="${DISK}p"
        else
            PART_PREFIX="${DISK}"
        fi

        # Create partitions
        # 1: Boot partition (1GB)
        # 2: Swap partition
        # 3: Root partition (rest of disk)

        parted -s "$DISK" mkpart primary ext4 1MiB "${BOOT_SIZE}"
        parted -s "$DISK" set 1 boot on
        parted -s "$DISK" mkpart primary linux-swap "${BOOT_SIZE}" "$((1024 + ${SWAP_SIZE%G} * 1024))MiB"
        parted -s "$DISK" mkpart primary ext4 "$((1024 + ${SWAP_SIZE%G} * 1024))MiB" 100%

        BOOT_PART="${PART_PREFIX}1"
        SWAP_PART="${PART_PREFIX}2"
        ROOT_PART="${PART_PREFIX}3"

        # Format partitions
        print_info "Formatting partitions..."
        mkfs.ext4 -F "$BOOT_PART"
        mkswap "$SWAP_PART"
        mkfs.ext4 -F "$ROOT_PART"

        # Mount partitions
        print_info "Mounting partitions..."
        mount "$ROOT_PART" "$MOUNT_POINT"
        mkdir -p "$MOUNT_POINT/boot"
        mount "$BOOT_PART" "$MOUNT_POINT/boot"
        swapon "$SWAP_PART"
    fi

    print_success "Disk partitioned and mounted successfully"
    lsblk "$DISK"
}

# Install base system
install_base() {
    print_step "Installing Base System"

    print_info "Updating mirrorlist with fastest mirrors..."
    reflector --latest 20 --protocol https --sort rate --save /etc/pacman.d/mirrorlist

    print_info "Installing base packages..."
    pacstrap -K "$MOUNT_POINT" \
        base \
        base-devel \
        linux \
        linux-firmware \
        linux-headers \
        intel-ucode \
        amd-ucode \
        networkmanager \
        network-manager-applet \
        wireless_tools \
        wpa_supplicant \
        dialog \
        os-prober \
        mtools \
        dosfstools \
        ntfs-3g \
        grub \
        efibootmgr \
        sudo \
        vim \
        nano \
        git \
        wget \
        curl \
        reflector \
        rsync \
        man-db \
        man-pages \
        texinfo \
        bash-completion \
        zsh \
        fish \
        openssh \
        htop \
        btop \
        neofetch \
        fastfetch \
        unzip \
        unrar \
        p7zip \
        lsof \
        tree \
        which \
        usbutils \
        pciutils

    print_success "Base system installed"
}

# Generate fstab
generate_fstab() {
    print_step "Generating fstab"
    genfstab -U "$MOUNT_POINT" >> "$MOUNT_POINT/etc/fstab"
    print_info "Generated /etc/fstab:"
    cat "$MOUNT_POINT/etc/fstab"
    print_success "fstab generated"
}

# Copy scripts to new system
copy_scripts() {
    print_step "Copying Installation Scripts"

    mkdir -p "$MOUNT_POINT/root/arch-install"

    # Copy all scripts and configs
    cp -r "$SCRIPT_DIR"/* "$MOUNT_POINT/root/arch-install/" 2>/dev/null || true

    # Create variables file for chroot script
    cat > "$MOUNT_POINT/root/arch-install/install-vars.sh" << VARS
#!/bin/bash
HOSTNAME="$HOSTNAME"
USERNAME="$USERNAME"
USER_PASSWORD="$USER_PASSWORD"
ROOT_PASSWORD="$ROOT_PASSWORD"
TIMEZONE="$TIMEZONE"
LOCALE="$LOCALE"
KEYMAP="$KEYMAP"
DISK="$DISK"
DEFAULT_SHELL="$DEFAULT_SHELL"
INSTALL_DESKTOP=$INSTALL_DESKTOP
INSTALL_DEV_TOOLS=$INSTALL_DEV_TOOLS
INSTALL_PENTEST_TOOLS=$INSTALL_PENTEST_TOOLS
INSTALL_OFFICE=$INSTALL_OFFICE
IS_UEFI=$(is_uefi && echo "true" || echo "false")
VARS

    chmod +x "$MOUNT_POINT/root/arch-install/"*.sh 2>/dev/null || true

    print_success "Scripts copied to new system"
}

# Configure system in chroot
configure_system() {
    print_step "Configuring System (chroot)"

    # Copy the chroot script if it exists, otherwise create inline
    if [ -f "$SCRIPT_DIR/chroot-setup.sh" ]; then
        cp "$SCRIPT_DIR/chroot-setup.sh" "$MOUNT_POINT/root/chroot-setup.sh"
        chmod +x "$MOUNT_POINT/root/chroot-setup.sh"
        arch-chroot "$MOUNT_POINT" /root/chroot-setup.sh
    else
        # Inline chroot configuration
        arch-chroot "$MOUNT_POINT" /bin/bash << CHROOT
#!/bin/bash
set -e

# Source variables
source /root/arch-install/install-vars.sh

echo "Setting timezone..."
ln -sf /usr/share/zoneinfo/\$TIMEZONE /etc/localtime
hwclock --systohc

echo "Setting locale..."
sed -i "s/#\$LOCALE/\$LOCALE/" /etc/locale.gen
locale-gen
echo "LANG=\$LOCALE" > /etc/locale.conf
echo "KEYMAP=\$KEYMAP" > /etc/vconsole.conf

echo "Setting hostname..."
echo "\$HOSTNAME" > /etc/hostname
cat > /etc/hosts << HOSTS
127.0.0.1   localhost
::1         localhost
127.0.1.1   \$HOSTNAME.localdomain \$HOSTNAME
HOSTS

echo "Setting root password..."
echo "root:\$ROOT_PASSWORD" | chpasswd

SHELL_PATH="\$DEFAULT_SHELL"
case "\$SHELL_PATH" in
    bash|/bin/bash) SHELL_PATH="/bin/bash" ;;
    fish|fsh|/usr/bin/fish|/bin/fish) SHELL_PATH="/usr/bin/fish" ;;
    zsh|/bin/zsh|"") SHELL_PATH="/bin/zsh" ;;
    *) SHELL_PATH="/bin/zsh" ;;
esac

echo "Creating user \$USERNAME..."
useradd -m -G wheel,audio,video,storage,optical,network,power -s "\$SHELL_PATH" "\$USERNAME"
echo "\$USERNAME:\$USER_PASSWORD" | chpasswd

echo "Configuring sudo..."
sed -i 's/# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

echo "Installing GRUB bootloader..."
if [ "\$IS_UEFI" = "true" ]; then
    grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB
else
    grub-install --target=i386-pc "\$DISK"
fi
grub-mkconfig -o /boot/grub/grub.cfg

echo "Enabling services..."
systemctl enable NetworkManager
systemctl enable sshd

case "\$SHELL_PATH" in
    /bin/zsh)
        cat > "/home/\${USERNAME}/.zshrc" << 'ZSHRC'
# Basic zsh configuration - will be replaced by post-install
export PATH="\$HOME/.local/bin:\$HOME/bin:\$PATH"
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
        chown "\${USERNAME}:\${USERNAME}" "/home/\${USERNAME}/.zshrc"
        ;;
    /bin/bash)
        cat > "/home/\${USERNAME}/.bashrc" << 'BASHRC'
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
        chown "\${USERNAME}:\${USERNAME}" "/home/\${USERNAME}/.bashrc"
        ;;
    /usr/bin/fish)
        mkdir -p "/home/\${USERNAME}/.config/fish"
        cat > "/home/\${USERNAME}/.config/fish/config.fish" << 'FISH'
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
        chown -R "\${USERNAME}:\${USERNAME}" "/home/\${USERNAME}/.config/fish"
        ;;
esac

echo "System configuration complete!"
CHROOT
    fi

    print_success "System configured in chroot"
}

# Cleanup and unmount
cleanup() {
    print_step "Cleaning Up"

    print_info "Unmounting filesystems..."
    umount -R "$MOUNT_POINT" 2>/dev/null || true
    swapoff -a 2>/dev/null || true

    print_success "Cleanup complete"
}

# Final message
final_message() {
    print_step "Installation Complete!"

    echo -e "${GREEN}"
    echo "╔══════════════════════════════════════════════════════════════════╗"
    echo "║                                                                  ║"
    echo "║                    Installation Complete!                        ║"
    echo "║                                                                  ║"
    echo "╚══════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Remove the installation media"
    echo "  2. Reboot: reboot"
    echo "  3. After reboot, log in as '$USERNAME'"
    echo "  4. Run the post-installation script:"
    echo "     cd ~/arch-install && ./post-install.sh"
    echo ""
    echo "The post-install script will set up:"
    if [ "$INSTALL_DESKTOP" = true ]; then
        echo "  - Hyprland/i3 desktop environment with Alacritty terminal"
    fi
    if [ "$INSTALL_DEV_TOOLS" = true ]; then
        echo "  - Development tools (Docker, VS Code, languages, etc.)"
    fi
    if [ "$INSTALL_PENTEST_TOOLS" = true ]; then
        echo "  - Penetration testing tools (nmap, Metasploit, Burp Suite, etc.)"
    fi
    if [ "$INSTALL_OFFICE" = true ]; then
        echo "  - Office suite (LibreOffice, PDF tools, etc.)"
    fi
    echo ""
    echo -e "${YELLOW}Don't forget to run 'post-install.sh' after first boot!${NC}"
    echo ""
}

# Error handler
handle_error() {
    print_error "An error occurred on line $1"
    print_error "Installation failed. Please check the error above."
    cleanup
    exit 1
}

# Set trap for error handling
trap 'handle_error $LINENO' ERR

# Main installation function
main() {
    print_banner

    check_root
    check_live_env
    check_internet
    update_clock

    get_user_config
    confirm_install

    partition_disk
    install_base
    generate_fstab
    copy_scripts
    configure_system

    # Copy post-install to user home
    mkdir -p "$MOUNT_POINT/home/$USERNAME/arch-install"
    cp -r "$SCRIPT_DIR"/* "$MOUNT_POINT/home/$USERNAME/arch-install/" 2>/dev/null || true
    cp "$MOUNT_POINT/root/arch-install/install-vars.sh" "$MOUNT_POINT/home/$USERNAME/arch-install/"
    arch-chroot "$MOUNT_POINT" chown -R "$USERNAME:$USERNAME" "/home/$USERNAME/arch-install"

    cleanup
    final_message
}

# Run main function
main "$@"
