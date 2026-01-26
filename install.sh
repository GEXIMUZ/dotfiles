#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"

# Install yay if not present
if ! command -v yay &> /dev/null; then
    echo "Installing yay..."
    sudo pacman -S --needed git base-devel
    tmpdir="$(mktemp -d)"
    git clone https://aur.archlinux.org/yay.git "$tmpdir/yay"
    (cd "$tmpdir/yay" && makepkg -si)
    rm -rf "$tmpdir"
fi

# Pull submodules if present
if [ -f "$ROOT_DIR/.gitmodules" ]; then
    git -C "$ROOT_DIR" submodule update --init --recursive
fi

# Install packages
echo "Installing packages..."
yay -S --needed - < "$ROOT_DIR/packages.txt"

# Full restore if a home snapshot exists
if [ -d "$ROOT_DIR/home" ]; then
    echo "Restoring full home snapshot..."
    "$ROOT_DIR/scripts/restore-full.sh"
else
    # Copy configs
    echo "Restoring configurations..."
    mkdir -p "$HOME/.config"
    cp -a "$ROOT_DIR/config/." "$HOME/.config/"

    # Restore shell configs
    cp -a "$ROOT_DIR/.bashrc" "$HOME/.bashrc" 2>/dev/null || true
    cp -a "$ROOT_DIR/.profile" "$HOME/.profile" 2>/dev/null || true
    if [ -f "$ROOT_DIR/.zshrc" ]; then cp -a "$ROOT_DIR/.zshrc" "$HOME/.zshrc"; fi
    if [ -f "$ROOT_DIR/.bash_profile" ]; then cp -a "$ROOT_DIR/.bash_profile" "$HOME/.bash_profile"; fi

    # Restore local share (fonts, icons)
    echo "Restoring fonts and icons..."
    mkdir -p "$HOME/.local/share"
    cp -a "$ROOT_DIR/.local/share/." "$HOME/.local/share/"
fi

# Add user to expected groups
EXPECTED_GROUPS=(
    sys network i2c docker nopasswdlogin rfkill users video storage lp input audio wheel
)
for grp in "${EXPECTED_GROUPS[@]}"; do
    if getent group "$grp" >/dev/null 2>&1; then
        sudo usermod -aG "$grp" "$USER"
    fi
done

# Enable system services if available
SYSTEM_UNITS=(
    grub-btrfs-snapper.path
    ananicy-cpp.service
    avahi-daemon.service
    bluetooth.service
    bpftune.service
    docker.service
    NetworkManager-dispatcher.service
    NetworkManager-wait-online.service
    NetworkManager.service
    ollama.service
    sddm.service
    sshd.service
    systemd-oomd.service
    systemd-resolved.service
    systemd-timesyncd.service
    ufw.service
    avahi-daemon.socket
    systemd-oomd.socket
    systemd-resolved-monitor.socket
    systemd-resolved-varlink.socket
    systemd-userdbd.socket
    remote-fs.target
    fstrim.timer
    snapper-cleanup.timer
)
for unit in "${SYSTEM_UNITS[@]}"; do
    if systemctl list-unit-files "$unit" >/dev/null 2>&1; then
        sudo systemctl enable --now "$unit" || true
    fi
done

# Enable user services if available
USER_UNITS=(
    arch-update-tray.service
    psd.service
    wireplumber.service
    xdg-user-dirs.service
    ydotool.service
    gnome-keyring-daemon.socket
    p11-kit-server.socket
    pipewire-pulse.socket
    pipewire.socket
    arch-update.timer
)
for unit in "${USER_UNITS[@]}"; do
    if systemctl --user list-unit-files "$unit" >/dev/null 2>&1; then
        systemctl --user enable --now "$unit" || true
    fi
done

# Set default shell to fish if available
if command -v fish &> /dev/null; then
    if [ "${SHELL:-}" != "$(command -v fish)" ]; then
        echo "Setting default shell to fish..."
        chsh -s "$(command -v fish)" "$USER" || echo "chsh failed; set manually."
    fi
fi

# Refresh font cache
if command -v fc-cache &> /dev/null; then
    fc-cache -fv
fi

# Post-install hints for user data not tracked in git
if [ ! -d "$HOME/Pictures/Wallpapers" ]; then
    echo "Note: ~/Pictures/Wallpapers is missing (wallpapers expected)."
fi
if [ ! -f "$HOME/Pictures/gexz.png" ]; then
    echo "Note: ~/Pictures/gexz.png is missing (fastfetch logo expected)."
fi
if [ ! -f "$HOME/.config/illogical-impulse/config.json" ]; then
    echo "Note: ~/.config/illogical-impulse/config.json is missing."
fi

echo "Done! Please restart your shell or system."
