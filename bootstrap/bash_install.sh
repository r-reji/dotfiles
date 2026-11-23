#!/usr/bin/env bash

# ===================
# WIP Bootsrap does not work 100% yet
# ===================

# Exit immediately if a command exits with a non-zero status
set -e 

# Define colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Helper functions for logging
info() { echo -e "${BLUE}[*] $1${NC}"; }
success() { echo -e "${GREEN}[+] $1${NC}"; }
warn() { echo -e "${YELLOW}[!] $1${NC}"; }
error() { echo -e "${RED}[x] $1${NC}"; exit 1; }

# ==============================================================================
# System Updates & Base Packages
# ==============================================================================
info "Requesting sudo privileges..."
sudo -v

info "Updating system packages..."
sudo apt update && sudo apt upgrade -y

info "Installing core CLI tools..."
# Added curl, wget, unzip, and build-essential (needed for Pyenv)
sudo apt install -y curl wget unzip git stow tmux neovim build-essential tmuxinator libssl-dev zlib1g-dev libbz2-dev \
libreadline-dev libsqlite3-dev wget llvm libncurses5-dev libncursesw5-dev \
xz-utils tk-dev libffi-dev liblzma-dev python3-openssl

info "Installing eza..."
sudo mkdir -p /etc/apt/keyrings
wget -qO- https://raw.githubusercontent.com/eza-community/eza/main/deb.asc | sudo gpg --dearmor -o /etc/apt/keyrings/gierens.gpg
echo "deb [signed-by=/etc/apt/keyrings/gierens.gpg] http://deb.gierens.de stable main" | sudo tee /etc/apt/sources.list.d/gierens.list
sudo chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list
sudo apt update
sudo apt install -y eza

# ==============================================================================
# File Searchers & Utilities
# ==============================================================================
echo "Installing fzf..."
# Remove apt version if it exists to prevent conflicts
sudo apt remove -y fzf 

# Only clone and install if the directory doesn't already exist
if [ ! -d "$HOME/dev/.fzf" ]; then
    git clone --depth 1 https://github.com/junegunn/fzf.git "$HOME/dev/.fzf"
    
    # Run the installer silently, accepting all defaults (--all) 
    # This enables fuzzy auto-completion and keybindings
    "$HOME/dev/.fzf/install" --all
else
    echo "fzf is already installed in ~/dev/.fzf. Skipping clone."
fi

echo "Installing fd and bat..."
sudo apt update
sudo apt install -y fd-find bat

# Create standard symlinks in ~/.local/bin
mkdir -p "$HOME/.local/bin"
ln -sf /usr/bin/fdfind "$HOME/.local/bin/fd"
ln -sf /usr/bin/batcat "$HOME/.local/bin/bat"

# Symlink the sessioniser script
echo "Linking tmux-sessioniser..."
chmod +x $HOME/dev/personal/dotfiles/scripts/tmux-sessioniser
ln -sf "$HOME/dev/personal/dotfiles/scripts/tmux-sessioniser" "$HOME/.local/bin/tmux-sessioniser"

# Symlink the Zed sessioniser script
echo "Linking zed-sessioniser..."
chmod +x $HOME/dev/personal/dotfiles/scripts/zed-sessioniser
ln -sf "$HOME/dev/personal/dotfiles/scripts/zed-sessioniser" "$HOME/.local/bin/zed-sessioniser"

# Symlink the worktree picker
echo "Linking tmux-worktree..."
chmod +x $HOME/dev/personal/dotfiles/scripts/tmux-worktrees/tmux-worktree
ln -sf "$HOME/dev/personal/dotfiles/scripts/tmux-worktrees/tmux-worktree" "$HOME/.local/bin/tmux-worktree"

# Symlink the global worktree picker
echo "Linking tmux-worktree-all..."
chmod +x $HOME/dev/personal/dotfiles/scripts/tmux-worktrees/tmux-worktree-all
ln -sf "$HOME/dev/personal/dotfiles/scripts/tmux-worktrees/tmux-worktree-all" "$HOME/.local/bin/tmux-worktree-all"

# Symlink the starship prompt directory helper
echo "Linking starship-repo-path..."
chmod +x $HOME/dev/personal/dotfiles/scripts/starship-repo-path
ln -sf "$HOME/dev/personal/dotfiles/scripts/starship-repo-path" "$HOME/.local/bin/starship-repo-path"

# ==============================================================================
# Install System Utilities (GNOME Tweaks, Ulauncher)
# ==============================================================================
info "Installing GNOME Tweaks and required packages..."
# Note: Adjust 'apt' if using Fedora/Arch.
sudo apt update
sudo apt install -y gnome-tweaks unzip wget

info "Setting up Ulauncher..."
if ! command -v ulauncher &> /dev/null; then
    sudo add-apt-repository universe -y
    sudo add-apt-repository ppa:agornostal/ulauncher -y
    sudo apt update
    sudo apt install -y ulauncher
    success "Ulauncher installed!"
else
    warn "Ulauncher is already installed, skipping installation..."
fi

info "Setting Ulauncher to autostart on login..."
mkdir -p "$HOME/.config/autostart"
if [ -f /usr/share/applications/ulauncher.desktop ]; then
    cp /usr/share/applications/ulauncher.desktop "$HOME/.config/autostart/"
fi

# ==============================================================================
# Install Custom Tools (Alacritty, Starship, Pyenv)
# ==============================================================================
info "Setting up Alacritty..."
if ! command -v alacritty &> /dev/null; then
    sudo add-apt-repository ppa:aslatter/ppa -y
    sudo apt update
    sudo apt install -y alacritty
else
    warn "Alacritty already installed, skipping..."
fi

info "Setting up Starship prompt..."
if ! command -v starship &> /dev/null; then
    curl -sS https://starship.rs/install.sh | sh -s -- -y
else
    warn "Starship already installed, skipping..."
fi

info "Setting up Pyenv..."
if [ ! -d "$HOME/.pyenv" ]; then
    curl https://pyenv.run | bash
else
    warn "Pyenv already installed, skipping..."
fi

# ==============================================================================
# GNOME Keybinds
# ==============================================================================
echo "Configuring GNOME Desktop settings..."

if command -v gsettings &> /dev/null; then
    gsettings set org.gnome.mutter dynamic-workspaces false
    gsettings set org.gnome.shell.extensions.dash-to-dock hot-keys false
    NUM_WORKSPACES=5
    gsettings set org.gnome.desktop.wm.preferences num-workspaces $NUM_WORKSPACES
    echo "Unbinding Ubuntu dock app shortcuts and routing to workspaces..."

    for i in {1..9}; do
        gsettings set org.gnome.shell.keybindings switch-to-application-$i "[]"
        
        if [ "$i" -le "$NUM_WORKSPACES" ]; then
            gsettings set org.gnome.desktop.wm.keybindings switch-to-workspace-$i "['<Super>$i']"
            gsettings set org.gnome.desktop.wm.keybindings move-to-workspace-$i "['<Super><Shift>$i']"
        fi
    done

    echo "GNOME workspaces configured"
else
    echo "gsettings not found. Skipping GNOME configuration (likely a headless environment)."
fi

# ==============================================================================
# Install and Configure keyd
# ==============================================================================
info "Setting up keyd (Caps Lock to Esc/Ctrl)..."

if ! command -v keyd &> /dev/null; then
    info "keyd not found. Cloning and building from source..."

    # Move to the temp directory
    cd /tmp

    # Remove any old cloned folders 
    rm -rf keyd

    # Clone, build, and install
    git clone https://github.com/rvaiya/keyd
    cd keyd
    make
    sudo make install

    # Clean up the temp directory
    cd /tmp
    rm -rf keyd

    success "keyd compiled and installed!"
else
    warn "keyd is already installed, skipping build..."
fi

info "Linking keyd configuration to /etc/keyd..."
# Ensure the directory exists
sudo mkdir -p /etc/keyd

# Create the symlink pointing to your dotfiles repo
# NEEDS FIXING, SYMLINKS DON'T WORK, NEED TO MANUALLY COPY
sudo ln -sf "$HOME/dev/personal/dotfiles/keyd-config/default.conf" /etc/keyd/default.conf

info "Enabling and starting the keyd background daemon..."
# Reload in case the config changed, and ensure the service is enabled on boot
sudo keyd reload
sudo systemctl enable --now keyd

success "keyd is fully configured"

# ==============================================================================
# Install Fonts
# ==============================================================================
info "Installing JetBrains Mono Nerd Font..."
FONT_DIR="$HOME/.local/share/fonts"
if ! fc-list | grep -qi "JetBrainsMono NFM"; then
    mkdir -p "$FONT_DIR"
    cd /tmp
    wget -q https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
    unzip -q JetBrainsMono.zip -d "$FONT_DIR/JetBrainsMono"
    rm JetBrainsMono.zip
    fc-cache -fv
    success "Font installed!"
else
    warn "JetBrains Mono Nerd Font already installed, skipping..."
fi

# ==============================================================================
# Symlink Dotfiles with GNU Stow
# ==============================================================================
info "Stowing dotfiles..."
DOTFILES_DIR="$HOME/dev/personal/dotfiles"

if [ -d "$DOTFILES_DIR" ]; then
    cd "$DOTFILES_DIR"
    
    # Safely stow specific directories instead of using '*'
    # Add or remove folders based on your actual dotfiles repo structure
    STOW_FOLDERS=("alacritty" "bash" "starship" "tmux" "zed")
    
    for folder in "${STOW_FOLDERS[@]}"; do
        if [ -d "$folder" ]; then
            stow -R "$folder"
            success "Stowed $folder"
        else
            warn "Folder $folder not found in dotfiles, skipping..."
        fi
    done
else
    error "Dotfiles directory not found at $DOTFILES_DIR"
fi

# ==============================================================================
# Secure Secrets Check
# ==============================================================================
info "Checking for .secrets file..."
if [ ! -f "$HOME/.secrets" ]; then
    touch "$HOME/.secrets"
    chmod 600 "$HOME/.secrets"
    warn "Created a blank ~/.secrets file. Don't forget to paste your tokens inside!"
fi

# ==============================================================================
# GNOME Settings
# ==============================================================================
info "Applying GNOME theme preferences..."
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'

success "Bootstrap complete! Please restart your terminal."
