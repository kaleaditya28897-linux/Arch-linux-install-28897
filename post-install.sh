#!/bin/bash
#
# Post-Installation Script for Arch Linux
# Run this after first boot to set up desktop environment and tools
#
# Usage: ./post-install.sh
#

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source variables if available
if [ -f "$SCRIPT_DIR/install-vars.sh" ]; then
    source "$SCRIPT_DIR/install-vars.sh"
else
    # Default values if no vars file
    INSTALL_DESKTOP=true
    INSTALL_DEV_TOOLS=true
    INSTALL_PENTEST_TOOLS=true
    INSTALL_OFFICE=true
fi
DEFAULT_SHELL=${DEFAULT_SHELL:-$SHELL}

# Print functions
print_banner() {
    clear
    echo -e "${PURPLE}"
    echo "╔══════════════════════════════════════════════════════════════════╗"
    echo "║                                                                  ║"
    echo "║              Arch Linux Post-Installation Setup                  ║"
    echo "║                    Omarchy-Inspired Desktop                      ║"
    echo "║                                                                  ║"
    echo "╚══════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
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

# Check if running as regular user (not root)
check_user() {
    if [ "$EUID" -eq 0 ]; then
        print_error "This script should NOT be run as root"
        print_info "Please run as regular user: ./post-install.sh"
        exit 1
    fi
}

# Update system
update_system() {
    print_step "Updating System"
    sudo pacman -Syu --noconfirm
    print_success "System updated"
}

# Install AUR helper (yay)
install_aur_helper() {
    print_step "Installing AUR Helper (yay)"

    if command -v yay &> /dev/null; then
        print_info "yay is already installed"
        return
    fi

    print_info "Installing yay from AUR..."

    # Install required dependencies
    sudo pacman -S --needed --noconfirm base-devel git

    # Clone and build yay
    cd /tmp
    rm -rf yay
    git clone https://aur.archlinux.org/yay.git
    cd yay
    makepkg -si --noconfirm
    cd ~
    rm -rf /tmp/yay

    print_success "yay installed successfully"
}

# Helper function to install packages (handles both pacman and AUR)
install_packages() {
    local packages=("$@")
    local pacman_packages=()
    local aur_packages=()

    # Check each package
    for pkg in "${packages[@]}"; do
        if pacman -Si "$pkg" &> /dev/null; then
            pacman_packages+=("$pkg")
        else
            aur_packages+=("$pkg")
        fi
    done

    # Install pacman packages
    if [ ${#pacman_packages[@]} -gt 0 ]; then
        print_info "Installing from official repos: ${pacman_packages[*]}"
        sudo pacman -S --needed --noconfirm "${pacman_packages[@]}" || true
    fi

    # Install AUR packages
    if [ ${#aur_packages[@]} -gt 0 ]; then
        print_info "Installing from AUR: ${aur_packages[*]}"
        yay -S --needed --noconfirm "${aur_packages[@]}" || true
    fi
}

# Install graphics drivers
install_graphics_drivers() {
    print_step "Installing Graphics Drivers"

    # Detect GPU
    if lspci | grep -i nvidia &> /dev/null; then
        print_info "NVIDIA GPU detected"
        sudo pacman -S --needed --noconfirm \
            nvidia \
            nvidia-utils \
            nvidia-settings \
            lib32-nvidia-utils \
            egl-wayland
    fi

    if lspci | grep -i "amd\|radeon" &> /dev/null; then
        print_info "AMD GPU detected"
        sudo pacman -S --needed --noconfirm \
            mesa \
            lib32-mesa \
            vulkan-radeon \
            lib32-vulkan-radeon \
            xf86-video-amdgpu \
            libva-mesa-driver \
            lib32-libva-mesa-driver
    fi

    if lspci | grep -i intel &> /dev/null; then
        print_info "Intel GPU detected"
        sudo pacman -S --needed --noconfirm \
            mesa \
            lib32-mesa \
            vulkan-intel \
            lib32-vulkan-intel \
            intel-media-driver
    fi

    # Common packages
    sudo pacman -S --needed --noconfirm \
        mesa-utils \
        vulkan-tools

    print_success "Graphics drivers installed"
}

# Install audio system
install_audio() {
    print_step "Installing Audio System (PipeWire)"

    sudo pacman -S --needed --noconfirm \
        pipewire \
        pipewire-alsa \
        pipewire-pulse \
        pipewire-jack \
        wireplumber \
        pavucontrol \
        alsa-utils \
        alsa-firmware \
        sof-firmware

    # Enable user services
    systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null || true

    print_success "Audio system installed"
}

# Install Hyprland desktop environment
install_hyprland() {
    print_step "Installing Hyprland Desktop Environment"

    # Core Hyprland packages (official repos)
    local hyprland_core=(
        hyprland
        xdg-desktop-portal-hyprland
        qt5-wayland
        qt6-wayland
        polkit-kde-agent
        hyprpaper
        hyprpicker
    )

    # Utilities and tools
    local hyprland_utils=(
        waybar
        wofi
        mako
        swww
        swaylock
        swayidle
        grim
        slurp
        wl-clipboard
        cliphist
        brightnessctl
        playerctl
        pamixer
        network-manager-applet
        bluez
        bluez-utils
        blueman
    )

    # File manager and GUI tools
    local gui_tools=(
        thunar
        thunar-archive-plugin
        thunar-volman
        gvfs
        gvfs-mtp
        tumbler
        ffmpegthumbnailer
        file-roller
        xdg-user-dirs
        xdg-utils
    )

    # Fonts
    local fonts=(
        ttf-jetbrains-mono-nerd
        ttf-firacode-nerd
        ttf-cascadia-code-nerd
        noto-fonts
        noto-fonts-cjk
        noto-fonts-emoji
        ttf-liberation
        ttf-dejavu
        ttf-font-awesome
        otf-font-awesome
    )

    # Install all packages
    install_packages "${hyprland_core[@]}"
    install_packages "${hyprland_utils[@]}"
    install_packages "${gui_tools[@]}"
    install_packages "${fonts[@]}"

    # AUR packages for Hyprland
    local aur_hyprland=(
        wlogout
        swaylock-effects
    )

    for pkg in "${aur_hyprland[@]}"; do
        yay -S --needed --noconfirm "$pkg" 2>/dev/null || print_warning "Could not install $pkg"
    done

    # Enable services
    sudo systemctl enable bluetooth

    print_success "Hyprland desktop environment installed"
}

# Install i3 as alternative/fallback window manager
install_i3() {
    print_step "Installing i3 Window Manager (X11 Fallback)"

    local i3_packages=(
        xorg-server
        xorg-xinit
        xorg-xrandr
        xorg-xsetroot
        i3-wm
        i3status
        i3lock
        dmenu
        rofi
        feh
        picom
        dunst
        xclip
        xsel
        arandr
        lxappearance
        nitrogen
        autorandr
    )

    install_packages "${i3_packages[@]}"

    print_success "i3 window manager installed"
}

# Install Alacritty terminal
install_alacritty() {
    print_step "Installing Alacritty Terminal"

    sudo pacman -S --needed --noconfirm alacritty

    # Create config directory
    mkdir -p ~/.config/alacritty

    # Copy config if exists, otherwise create default
    if [ -f "$SCRIPT_DIR/configs/alacritty.toml" ]; then
        cp "$SCRIPT_DIR/configs/alacritty.toml" ~/.config/alacritty/alacritty.toml
    fi

    print_success "Alacritty terminal installed"
}

# Install development tools
install_dev_tools() {
    print_step "Installing Development Tools"

    # Version control
    local vcs_tools=(
        git
        git-lfs
        github-cli
        lazygit
    )

    # Editors and IDEs
    local editors=(
        neovim
        vim
        nano
        code
    )

    # Programming languages
    local languages=(
        # Python
        python
        python-pip
        python-pipx
        python-virtualenv
        ipython

        # Node.js
        nodejs
        npm
        yarn

        # Rust
        rustup

        # Go
        go

        # Java/JVM
        jdk-openjdk
        maven
        gradle

        # C/C++
        gcc
        clang
        cmake
        make
        ninja
        gdb
        valgrind

        # Other
        ruby
        perl
        lua
        luarocks
    )

    # Containers and virtualization
    local containers=(
        docker
        docker-compose
        podman
        buildah
        kubectl
    )

    # Database tools
    local databases=(
        postgresql
        mariadb
        sqlite
        redis
    )

    # Development utilities
    local dev_utils=(
        jq
        yq
        ripgrep
        fd
        fzf
        bat
        eza
        zoxide
        starship
        tmux
        tokei
        httpie
        curlie
        diff-so-fancy
        shellcheck
        shfmt
    )

    # Install all
    install_packages "${vcs_tools[@]}"
    install_packages "${editors[@]}"
    install_packages "${languages[@]}"
    install_packages "${containers[@]}"
    install_packages "${databases[@]}"
    install_packages "${dev_utils[@]}"

    # VS Code from AUR if not installed
    if ! command -v code &> /dev/null; then
        yay -S --needed --noconfirm visual-studio-code-bin 2>/dev/null || \
        yay -S --needed --noconfirm code 2>/dev/null || true
    fi

    # Setup Rust
    if command -v rustup &> /dev/null; then
        print_info "Setting up Rust toolchain..."
        rustup default stable
        rustup component add rust-analyzer rust-src clippy rustfmt
    fi

    # Enable Docker
    sudo systemctl enable docker
    sudo usermod -aG docker "$USER"

    print_success "Development tools installed"
}

# Install penetration testing tools
install_pentest_tools() {
    print_step "Installing Penetration Testing & Ethical Hacking Tools"

    # Add BlackArch repository for pentesting tools
    print_info "Adding BlackArch repository..."
    if ! grep -q "\[blackarch\]" /etc/pacman.conf; then
        curl -s https://blackarch.org/strap.sh | sudo bash
    fi

    # Network reconnaissance
    local recon_tools=(
        nmap
        masscan
        rustscan
        netdiscover
        arp-scan
        dnsenum
        dnsrecon
        fierce
        whois
        theharvester
        recon-ng
        amass
        subfinder
        assetfinder
    )

    # Vulnerability scanning
    local vuln_tools=(
        nikto
        wpscan
        sqlmap
        nuclei
    )

    # Web application testing
    local web_tools=(
        burpsuite
        zaproxy
        gobuster
        dirb
        dirbuster
        ffuf
        feroxbuster
        wfuzz
        httpx
        whatweb
    )

    # Wireless testing
    local wireless_tools=(
        aircrack-ng
        wifite
        reaver
        bully
        pixiewps
        cowpatty
        hostapd
        macchanger
        iw
        wireless_tools
    )

    # Password cracking
    local password_tools=(
        john
        hashcat
        hashcat-utils
        hydra
        medusa
        ncrack
        crunch
        cewl
        wordlists
    )

    # Exploitation frameworks
    local exploit_tools=(
        metasploit
        exploitdb
    )

    # Post-exploitation
    local post_exploit=(
        evil-winrm
        impacket
        bloodhound
        mimikatz
        powersploit
    )

    # Reverse engineering
    local reverse_eng=(
        ghidra
        radare2
        binwalk
        foremost
        steghide
        perl-image-exiftool
        binutils
    )

    # Forensics
    local forensics=(
        autopsy
        sleuthkit
        volatility3
        scalpel
        bulk-extractor
    )

    # Network utilities
    local network_utils=(
        wireshark-qt
        tcpdump
        tshark
        gnu-netcat
        socat
        proxychains-ng
        tor
        nyx
        openvpn
        wireguard-tools
        sshuttle
        ettercap
        bettercap
        responder
    )

    # OSINT (most available via BlackArch)
    local osint_tools=(
        spiderfoot
        social-engineer-toolkit
        sherlock-git
    )

    # Install tools (with error handling for unavailable packages)
    print_info "Installing reconnaissance tools..."
    install_packages "${recon_tools[@]}"

    print_info "Installing vulnerability scanning tools..."
    install_packages "${vuln_tools[@]}"

    print_info "Installing web application testing tools..."
    install_packages "${web_tools[@]}"

    print_info "Installing wireless testing tools..."
    install_packages "${wireless_tools[@]}"

    print_info "Installing password cracking tools..."
    install_packages "${password_tools[@]}"

    print_info "Installing exploitation frameworks..."
    install_packages "${exploit_tools[@]}"

    print_info "Installing post-exploitation tools..."
    install_packages "${post_exploit[@]}"

    print_info "Installing reverse engineering tools..."
    install_packages "${reverse_eng[@]}"

    print_info "Installing forensics tools..."
    install_packages "${forensics[@]}"

    print_info "Installing network utilities..."
    install_packages "${network_utils[@]}"

    print_info "Installing OSINT tools..."
    install_packages "${osint_tools[@]}"

    # Add user to wireshark group
    sudo usermod -aG wireshark "$USER"

    # Configure Metasploit database
    print_info "Setting up Metasploit database..."
    sudo systemctl enable postgresql
    sudo systemctl start postgresql
    sudo -u postgres createuser -s "$USER" 2>/dev/null || true
    msfdb init 2>/dev/null || true

    print_success "Penetration testing tools installed"
}

# Install office and productivity tools
install_office() {
    print_step "Installing Office & Productivity Tools"

    local office_packages=(
        # Office suite
        libreoffice-fresh

        # PDF tools
        okular
        evince
        pdfarranger
        poppler

        # Image editing
        gimp
        inkscape
        imagemagick

        # Communication
        thunderbird
        signal-desktop

        # Browser
        firefox
        chromium

        # Media players
        vlc
        mpv
        celluloid

        # Utilities
        flameshot
        obs-studio
        kdenlive
        audacity
        keepassxc
        qbittorrent
        syncthing
        rclone
    )

    install_packages "${office_packages[@]}"

    # Additional AUR packages
    local aur_office=(
        zoom
        slack-desktop
        spotify
        obsidian
    )

    for pkg in "${aur_office[@]}"; do
        yay -S --needed --noconfirm "$pkg" 2>/dev/null || print_warning "Could not install $pkg"
    done

    print_success "Office and productivity tools installed"
}

# Install and configure shell (Zsh with plugins)
setup_shell() {
    print_step "Setting Up Shell Environment"

    local shell_path
    shell_path=$(resolve_shell_path "$DEFAULT_SHELL")
    DEFAULT_SHELL="$shell_path"

    case "$shell_path" in
        /bin/bash)
            sudo pacman -S --needed --noconfirm bash bash-completion starship
            [ "$SHELL" != "$shell_path" ] && chsh -s "$shell_path"
            ;;
        /usr/bin/fish)
            sudo pacman -S --needed --noconfirm fish starship
            mkdir -p ~/.config/fish
            if [ -f "$SCRIPT_DIR/configs/config.fish" ]; then
                cp "$SCRIPT_DIR/configs/config.fish" ~/.config/fish/config.fish
            fi
            [ "$SHELL" != "$shell_path" ] && chsh -s "$shell_path"
            ;;
        *)
            sudo pacman -S --needed --noconfirm \
                zsh \
                zsh-autosuggestions \
                zsh-syntax-highlighting \
                zsh-completions \
                starship

            if [ -f "$SCRIPT_DIR/configs/zshrc" ]; then
                cp "$SCRIPT_DIR/configs/zshrc" ~/.zshrc
            fi

            [ "$SHELL" != "$shell_path" ] && chsh -s "$shell_path"
            ;;
    esac

    print_success "Shell environment configured for $shell_path"
}

# Setup configuration files
setup_configs() {
    print_step "Setting Up Configuration Files"

    # Create config directories
    mkdir -p ~/.config/{hypr,waybar,wofi,mako,alacritty,nvim,i3,rofi,dunst,picom}

    # Copy configs if they exist
    if [ -d "$SCRIPT_DIR/configs" ]; then
        print_info "Copying configuration files..."

        # Alacritty
        [ -f "$SCRIPT_DIR/configs/alacritty.toml" ] && \
            cp "$SCRIPT_DIR/configs/alacritty.toml" ~/.config/alacritty/

        # Hyprland
        [ -f "$SCRIPT_DIR/configs/hyprland.conf" ] && \
            cp "$SCRIPT_DIR/configs/hyprland.conf" ~/.config/hypr/

        # Waybar
        [ -f "$SCRIPT_DIR/configs/waybar/config.jsonc" ] && \
            cp -r "$SCRIPT_DIR/configs/waybar" ~/.config/

        # Wofi
        [ -f "$SCRIPT_DIR/configs/wofi/config" ] && \
            cp -r "$SCRIPT_DIR/configs/wofi" ~/.config/

        # i3
        [ -f "$SCRIPT_DIR/configs/i3/config" ] && \
            cp -r "$SCRIPT_DIR/configs/i3" ~/.config/

        # Starship prompt
        [ -f "$SCRIPT_DIR/configs/starship.toml" ] && \
            cp "$SCRIPT_DIR/configs/starship.toml" ~/.config/
    fi

    # Generate XDG user directories
    xdg-user-dirs-update

    print_success "Configuration files set up"
}

# Create system info script
create_sysinfo() {
    print_step "Creating System Info Scripts"

    mkdir -p ~/Scripts

    cat > ~/Scripts/sysinfo.sh << 'SYSINFO'
#!/bin/bash
# System Information Script

echo "╔══════════════════════════════════════════╗"
echo "║           System Information             ║"
echo "╚══════════════════════════════════════════╝"
echo ""
echo "Hostname: $(hostname)"
echo "Kernel:   $(uname -r)"
echo "Uptime:   $(uptime -p)"
echo "CPU:      $(lscpu | grep 'Model name' | cut -d':' -f2 | xargs)"
echo "Memory:   $(free -h | awk '/^Mem:/ {print $3 "/" $2}')"
echo "Disk:     $(df -h / | awk 'NR==2 {print $3 "/" $2 " (" $5 " used)"}')"
echo "GPU:      $(lspci | grep -i vga | cut -d':' -f3 | xargs)"
echo ""
SYSINFO

    chmod +x ~/Scripts/sysinfo.sh

    print_success "System info scripts created"
}

# Final cleanup and message
final_setup() {
    print_step "Final Setup"

    # Update font cache
    print_info "Updating font cache..."
    fc-cache -fv

    # Update mlocate database
    print_info "Updating file database..."
    sudo updatedb 2>/dev/null || true

    # Create .xinitrc for i3
    cat > ~/.xinitrc << 'XINITRC'
#!/bin/sh
# X11 initialization file

# Load Xresources
[ -f ~/.Xresources ] && xrdb -merge ~/.Xresources

# Start i3
exec i3
XINITRC
    chmod +x ~/.xinitrc

    print_success "Final setup complete"
}

# Print completion message
print_completion() {
    echo ""
    echo -e "${GREEN}"
    echo "╔══════════════════════════════════════════════════════════════════╗"
    echo "║                                                                  ║"
    echo "║              Post-Installation Complete!                         ║"
    echo "║                                                                  ║"
    echo "╚══════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
    echo "Your system is now configured with:"
    echo ""
    if [ "$INSTALL_DESKTOP" = true ]; then
        echo "  Desktop Environment:"
        echo "    - Hyprland (Wayland compositor)"
        echo "    - i3 (X11 fallback)"
        echo "    - Alacritty terminal"
        echo "    - Waybar, Wofi, Mako"
        echo ""
    fi
    if [ "$INSTALL_DEV_TOOLS" = true ]; then
        echo "  Development Tools:"
        echo "    - Git, GitHub CLI, Lazygit"
        echo "    - Neovim, VS Code"
        echo "    - Python, Node.js, Rust, Go, Java"
        echo "    - Docker, Podman, Kubernetes"
        echo ""
    fi
    if [ "$INSTALL_PENTEST_TOOLS" = true ]; then
        echo "  Penetration Testing Tools:"
        echo "    - Nmap, Masscan, Rustscan"
        echo "    - Metasploit, Burp Suite, OWASP ZAP"
        echo "    - Wireshark, Aircrack-ng"
        echo "    - John, Hashcat, Hydra"
        echo "    - And many more from BlackArch..."
        echo ""
    fi
    if [ "$INSTALL_OFFICE" = true ]; then
        echo "  Office & Productivity:"
        echo "    - LibreOffice"
        echo "    - Firefox, Chromium"
        echo "    - GIMP, Inkscape"
        echo "    - VLC, OBS Studio"
        echo ""
    fi
    echo ""
    echo "To start the desktop environment:"
    echo "  - For Hyprland (Wayland): Hyprland"
    echo "  - For i3 (X11): startx"
    echo ""
    echo -e "${YELLOW}Please log out and log back in for all changes to take effect.${NC}"
    echo -e "${YELLOW}You may need to reboot for some services to work correctly.${NC}"
    echo ""
}

# Error handler
handle_error() {
    print_error "An error occurred on line $1"
    print_warning "The script will continue, but some packages may not be installed."
}

# Main function
main() {
    print_banner
    check_user

    # Feature selection if not from vars file
    if [ ! -f "$SCRIPT_DIR/install-vars.sh" ]; then
        echo "Select features to install:"
        echo ""
        read -p "Install desktop environment (Hyprland/i3)? [Y/n]: " install_de
        [[ "$install_de" =~ ^[Nn]$ ]] && INSTALL_DESKTOP=false

        read -p "Install development tools? [Y/n]: " install_dev
        [[ "$install_dev" =~ ^[Nn]$ ]] && INSTALL_DEV_TOOLS=false

        read -p "Install penetration testing tools? [Y/n]: " install_pentest
        [[ "$install_pentest" =~ ^[Nn]$ ]] && INSTALL_PENTEST_TOOLS=false

        read -p "Install office suite? [Y/n]: " install_office
        [[ "$install_office" =~ ^[Nn]$ ]] && INSTALL_OFFICE=false
        echo ""
    fi

    # Set error handler (don't exit on error for optional packages)
    set +e
    trap 'handle_error $LINENO' ERR

    update_system
    install_aur_helper

    if [ "$INSTALL_DESKTOP" = true ]; then
        install_graphics_drivers
        install_audio
        install_hyprland
        install_i3
        install_alacritty
    fi

    if [ "$INSTALL_DEV_TOOLS" = true ]; then
        install_dev_tools
    fi

    if [ "$INSTALL_PENTEST_TOOLS" = true ]; then
        install_pentest_tools
    fi

    if [ "$INSTALL_OFFICE" = true ]; then
        install_office
    fi

    setup_shell
    setup_configs
    create_sysinfo
    final_setup
    print_completion
}

# Run main
main "$@"
