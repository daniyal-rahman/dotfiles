#!/usr/bin/env bash
set -e

DOTFILES="$(cd "$(dirname "$0")" && pwd)"

# --- Detect OS ---
OS="$(uname -s)"
echo "Detected OS: $OS"

# --- Install packages ---
if [ "$OS" = "Darwin" ]; then
  if ! command -v brew &>/dev/null; then
    echo "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv zsh)"
  fi
  brew install zsh neovim tmux starship fzf zoxide eza bat fd ripgrep \
    zsh-syntax-highlighting zsh-autosuggestions

elif [ "$OS" = "Linux" ]; then
  if command -v apt &>/dev/null; then
    sudo apt update
    sudo apt install -y zsh tmux git curl unzip
    # zsh plugins via apt
    sudo apt install -y zsh-syntax-highlighting zsh-autosuggestions 2>/dev/null || true
  elif command -v dnf &>/dev/null; then
    sudo dnf install -y zsh tmux git curl unzip
    sudo dnf install -y zsh-syntax-highlighting zsh-autosuggestions 2>/dev/null || true
  fi

  # Install tools not in distro repos
  if ! command -v starship &>/dev/null; then
    echo "Installing starship..."
    curl -sS https://starship.rs/install.sh | sh -s -- -y
  fi
  if ! command -v fzf &>/dev/null; then
    echo "Installing fzf..."
    git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf
    ~/.fzf/install --key-bindings --completion --no-update-rc --no-bash --no-fish
  fi
  if ! command -v zoxide &>/dev/null; then
    echo "Installing zoxide..."
    curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
  fi
  if ! command -v eza &>/dev/null; then
    echo "Installing eza..."
    cargo install eza 2>/dev/null || echo "Install cargo first (rustup) or install eza manually"
  fi
  if ! command -v bat &>/dev/null; then
    sudo apt install -y bat 2>/dev/null && mkdir -p ~/.local/bin && ln -sf /usr/bin/batcat ~/.local/bin/bat || true
    sudo dnf install -y bat 2>/dev/null || true
  fi
  if ! command -v fd &>/dev/null; then
    sudo apt install -y fd-find 2>/dev/null && ln -sf /usr/bin/fdfind ~/.local/bin/fd || true
    sudo dnf install -y fd-find 2>/dev/null || true
  fi
  if ! command -v rg &>/dev/null; then
    sudo apt install -y ripgrep 2>/dev/null || sudo dnf install -y ripgrep 2>/dev/null || true
  fi
  if ! command -v nvim &>/dev/null; then
    echo "Installing neovim..."
    curl -LO https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
    sudo tar -C /opt -xzf nvim-linux-x86_64.tar.gz
    sudo ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim
    rm nvim-linux-x86_64.tar.gz
  fi
fi

# --- Symlink configs ---
echo "Linking dotfiles..."

ln -sf "$DOTFILES/.zshrc" ~/.zshrc
ln -sf "$DOTFILES/.tmux.conf" ~/.tmux.conf

mkdir -p ~/.config/starship
ln -sf "$DOTFILES/.config/starship/starship.toml" ~/.config/starship.toml

# Nvim: remove existing config dir and link ours
if [ -d ~/.config/nvim ] && [ ! -L ~/.config/nvim ]; then
  echo "Backing up existing nvim config to ~/.config/nvim.bak"
  mv ~/.config/nvim ~/.config/nvim.bak
fi
ln -sfn "$DOTFILES/.config/nvim" ~/.config/nvim

# --- Set default shell to zsh ---
if [ "$SHELL" != "$(which zsh)" ]; then
  echo "Setting zsh as default shell..."
  chsh -s "$(which zsh)"
fi

echo "Done! Open a new terminal or run: exec zsh"
