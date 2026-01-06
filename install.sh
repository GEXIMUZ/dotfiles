#!/bin/bash

# Install yay if not present
if ! command -v yay &> /dev/null; then
    echo "Installing yay..."
    sudo pacman -S --needed git base-devel
    git clone https://aur.archlinux.org/yay.git
    cd yay
    makepkg -si
    cd ..
    rm -rf yay
fi

# Install packages
echo "Installing packages..."
yay -S --needed - < packages.txt

# Copy configs
echo "Restoring configurations..."
mkdir -p ~/.config
cp -r config/* ~/.config/

# Restore shell configs
cp .bashrc ~/.bashrc 2>/dev/null
cp .profile ~/.profile 2>/dev/null
if [ -f .zshrc ]; then cp .zshrc ~/.zshrc; fi
if [ -f .bash_profile ]; then cp .bash_profile ~/.bash_profile; fi

# Restore local share (fonts, icons)
echo "Restoring fonts and icons..."
mkdir -p ~/.local/share
cp -r .local/share/* ~/.local/share/

# Refresh font cache
fc-cache -fv

echo "Done! Please restart your shell or system."
