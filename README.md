# Arch Linux Installation Script

A comprehensive, opinionated Arch Linux installation script inspired by [omarchy](https://github.com/omarchy). This script automates the entire installation process from the live boot environment to a fully configured desktop system.

## Features

- **Automated base installation** with GRUB bootloader (UEFI & BIOS support)
- **Hyprland** (Wayland) and **i3** (X11) desktop environments
- **Alacritty** as the default terminal emulator
- **Tokyo Night** themed configurations throughout
- **Development tools** for software engineering
- **Penetration testing tools** from BlackArch repository
- **Office and productivity** applications
- **Selectable shell** during install (Bash, Zsh, or Fish)

## Quick Start

### From Arch Live Environment

```bash
# Connect to the internet (if using WiFi)
iwctl
# station wlan0 scan
# station wlan0 connect <SSID>

# Download and run the script
curl -LO https://raw.githubusercontent.com/kaleaditya28897-linux/Arch-linux-install/main/arch-install.sh
chmod +x arch-install.sh
./arch-install.sh
```

### Manual Clone Method

```bash
pacman -Sy git
git clone https://github.com/kaleaditya28897-linux/Arch-linux-install.git
cd Arch-linux-install
./arch-install.sh
```

## Installation Process

### Phase 1: Base Installation (`arch-install.sh`)

The main installation script handles:

1. **Pre-flight checks** - Verifies root access, live environment, and internet connectivity
2. **Disk partitioning** - Automatic partitioning with support for:
   - UEFI systems (GPT with EFI System Partition)
   - BIOS/Legacy systems (MBR)
   - Configurable swap size
3. **Base system installation** - Uses `pacstrap` to install:
   - Base system and Linux kernel
   - Essential utilities and drivers
   - NetworkManager for connectivity
   - GRUB bootloader
4. **System configuration** - Sets up:
   - Timezone and locale
   - Hostname and hosts file
   - User account with sudo access
   - GRUB bootloader installation

### Phase 2: Post-Installation (`post-install.sh`)

Run this after first boot to set up your desktop environment:

```bash
cd ~/arch-install
./post-install.sh
```

This script installs and configures:

#### Desktop Environment
- **Hyprland** - Modern Wayland compositor
- **i3** - X11 fallback window manager
- **Waybar** - Status bar for Hyprland
- **Wofi/Rofi** - Application launchers
- **Mako/Dunst** - Notification daemons
- **Alacritty** - GPU-accelerated terminal

#### Development Tools
- **Languages**: Python, Node.js, Rust, Go, Java, C/C++, Ruby, Lua
- **Editors**: Neovim, VS Code
- **Containers**: Docker, Podman, Kubernetes (kubectl)
- **Databases**: PostgreSQL, MariaDB, SQLite, Redis
- **Utilities**: Git, GitHub CLI, tmux, fzf, ripgrep, and more

#### Penetration Testing Tools
The script adds the [BlackArch](https://blackarch.org/) repository for security tools:

- **Reconnaissance**: nmap, masscan, rustscan, amass, subfinder
- **Web Testing**: Burp Suite, OWASP ZAP, sqlmap, gobuster, ffuf
- **Wireless**: aircrack-ng, wifite, reaver
- **Password Cracking**: john, hashcat, hydra
- **Exploitation**: Metasploit, exploitdb
- **Forensics**: Autopsy, Volatility, Wireshark
- **Network**: Wireshark, tcpdump, proxychains, Tor

#### Office & Productivity
- **Office Suite**: LibreOffice
- **Browsers**: Firefox, Chromium
- **Media**: VLC, OBS Studio, GIMP, Inkscape
- **Communication**: Thunderbird, Signal

## Configuration Files

Pre-configured dotfiles are included in the `configs/` directory:

```
configs/
├── alacritty.toml    # Terminal configuration
├── hyprland.conf     # Hyprland window manager
├── i3/config         # i3 window manager
├── waybar/
│   ├── config.jsonc  # Waybar modules
│   └── style.css     # Waybar styling
├── wofi/
│   ├── config        # Wofi settings
│   └── style.css     # Wofi styling
├── rofi/
│   └── config.rasi   # Rofi configuration
├── mako/config       # Notification daemon
├── starship.toml     # Shell prompt
└── zshrc             # Zsh configuration
```

## Keybindings

### Hyprland (Default)

| Keybinding | Action |
|------------|--------|
| `Super + Return` | Open terminal (Alacritty) |
| `Super + Q` | Close window |
| `Super + D` | Application launcher (Wofi) |
| `Super + E` | File manager (Thunar) |
| `Super + B` | Browser (Firefox) |
| `Super + F` | Toggle fullscreen |
| `Super + V` | Toggle floating |
| `Super + L` | Lock screen |
| `Super + 1-0` | Switch workspace |
| `Super + Shift + 1-0` | Move window to workspace |
| `Super + Arrow keys` | Move focus |
| `Print` | Screenshot (selection) |

### i3 (X11 Fallback)

| Keybinding | Action |
|------------|--------|
| `Super + Return` | Open terminal |
| `Super + Q` | Close window |
| `Super + D` | Application launcher (Rofi) |
| `Super + H/J/K/L` | Move focus (vim-style) |
| `Super + Shift + H/J/K/L` | Move window |
| `Super + R` | Resize mode |
| `Super + F` | Fullscreen |

## Starting the Desktop

After installation, log in and start your preferred environment:

```bash
# For Hyprland (Wayland)
Hyprland

# For i3 (X11)
startx
```

## Customization

### Changing Theme Colors

The configurations use the Tokyo Night color scheme. To change colors, edit:

- `configs/alacritty.toml` - Terminal colors
- `configs/waybar/style.css` - Status bar
- `configs/hyprland.conf` - Window borders
- `configs/i3/config` - i3 colors

### Adding Custom Keybindings

Edit the respective config files:
- Hyprland: `~/.config/hypr/hyprland.conf`
- i3: `~/.config/i3/config`

### Wallpaper

For Hyprland, wallpapers are managed by `swww`:
```bash
swww img /path/to/wallpaper.jpg
```

For i3, use `nitrogen` or `feh`:
```bash
nitrogen --set-zoom-fill /path/to/wallpaper.jpg
```

## Troubleshooting

### No display after boot

If using NVIDIA:
```bash
# Add nvidia modules to mkinitcpio
sudo nvim /etc/mkinitcpio.conf
# Add to MODULES: nvidia nvidia_modeset nvidia_uvm nvidia_drm
sudo mkinitcpio -P
```

### Audio not working

Ensure PipeWire services are running:
```bash
systemctl --user status pipewire pipewire-pulse wireplumber
systemctl --user enable --now pipewire pipewire-pulse wireplumber
```

### Bluetooth not connecting

```bash
sudo systemctl enable --now bluetooth
bluetoothctl
# power on
# scan on
# pair <MAC>
# connect <MAC>
```

### Hyprland crashes

Try the i3 fallback:
```bash
startx
```

Check Hyprland logs:
```bash
cat ~/.local/share/hyprland/hyprland.log
```

## Requirements

- Arch Linux live USB (latest version recommended)
- UEFI or BIOS system
- Internet connection
- At least 50GB disk space (100GB+ recommended for all tools)
- 8GB+ RAM recommended

## File Structure

```
.
├── arch-install.sh      # Main installation script
├── chroot-setup.sh      # Chroot configuration
├── post-install.sh      # Post-installation setup
├── configs/             # Configuration files
│   ├── alacritty.toml
│   ├── hyprland.conf
│   ├── i3/
│   ├── waybar/
│   ├── wofi/
│   ├── rofi/
│   ├── mako/
│   ├── starship.toml
│   └── zshrc
└── README.md
```

## Credits

- Inspired by [omarchy](https://github.com/omarchy) aesthetic
- [Arch Wiki](https://wiki.archlinux.org/) for installation documentation
- [Hyprland](https://hyprland.org/) for the Wayland compositor
- [BlackArch](https://blackarch.org/) for penetration testing tools
- [Tokyo Night](https://github.com/enkia/tokyo-night-vscode-theme) color scheme

## License

MIT License - See [LICENSE](LICENSE) for details.

## Disclaimer

This script is provided as-is. Always review scripts before running them, especially those that partition disks and modify system files. The author is not responsible for any data loss or system damage.

**For penetration testing tools**: Only use these tools on systems you own or have explicit permission to test. Unauthorized access to computer systems is illegal.
