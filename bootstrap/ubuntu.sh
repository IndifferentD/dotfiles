#!/usr/bin/env bash
set -euo pipefail

confirm() {
  read -r -p "$1 [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]]
}

echo "Ubuntu bootstrap"

if confirm "Install base packages, build tools, Zsh, Kitty, and btop?"; then
  sudo apt update
  # Use Ubuntu's btop so GPU monitoring can access the system driver libraries.
  sudo apt install -y \
    build-essential \
    btop \
    curl \
    ca-certificates \
    git \
    kitty \
    zsh

  echo "Base packages installed."
fi

if confirm "Install Google Chrome from Google's official .deb package?"; then
  (
    CHROME_ARCH="$(dpkg --print-architecture)"
    case "$CHROME_ARCH" in
      amd64|arm64) ;;
      *)
        echo "Google Chrome is unavailable for $CHROME_ARCH, skipping."
        exit 0
        ;;
    esac

    sudo apt update
    sudo apt install -y curl ca-certificates

    CHROME_DIR="$(mktemp -d)"
    trap 'rm -rf -- "$CHROME_DIR"' EXIT
    # Allow apt's sandbox user to read the downloaded package.
    chmod 755 "$CHROME_DIR"
    curl -fsSL \
      "https://dl.google.com/linux/direct/google-chrome-stable_current_${CHROME_ARCH}.deb" \
      -o "$CHROME_DIR/google-chrome-stable.deb"
    chmod 644 "$CHROME_DIR/google-chrome-stable.deb"
    sudo apt install -y "$CHROME_DIR/google-chrome-stable.deb"

    echo "Google Chrome installed."
  )
fi

if confirm "Install Telegram Desktop from the official Snap package?"; then
  if ! command -v snap >/dev/null 2>&1; then
    sudo apt update
    sudo apt install -y snapd
  fi
  sudo systemctl enable --now snapd.socket
  sudo snap install telegram-desktop

  echo "Telegram Desktop installed."
fi

NVIM_CONFIG="$HOME/.config/nvim"

if [[ ! -e "$NVIM_CONFIG" ]]; then
  if confirm "Clone Neovim config to $NVIM_CONFIG?"; then
    git clone \
      https://github.com/IndifferentD/kickstart.nvim.git \
      "$NVIM_CONFIG"

    echo "Neovim config cloned."
  fi
else
  echo "Neovim config already exists at $NVIM_CONFIG, skipping."
fi

if ! command -v nix >/dev/null 2>&1; then
  if confirm "Install Nix?"; then
    curl -L https://nixos.org/nix/install | sh -s -- --daemon
  fi
fi

if confirm "Enable Nix flakes?"; then
  sudo mkdir -p /etc/nix
  echo 'experimental-features = nix-command flakes' \
    | sudo tee -a /etc/nix/nix.conf >/dev/null

  sudo systemctl restart nix-daemon
fi

ZSH_PATH="$(command -v zsh || true)"

if [[ -n "$ZSH_PATH" && "$SHELL" != "$ZSH_PATH" ]]; then
  if confirm "Change your login shell to $ZSH_PATH?"; then
    chsh -s "$ZSH_PATH"
    echo "Login shell changed. Log out and back in later."
  fi
fi

if confirm "Install Docker Engine from Docker's official apt repository?"; then
  echo "Removing potentially conflicting Docker packages..."

  sudo apt remove -y \
    docker.io \
    docker-compose \
    docker-compose-v2 \
    docker-doc \
    docker-buildx \
    podman-docker \
    containerd \
    runc \
    2>/dev/null || true

  echo "Adding Docker apt repository..."

  sudo apt update
  sudo apt install -y ca-certificates curl

  sudo install -m 0755 -d /etc/apt/keyrings

  sudo curl -fsSL \
    https://download.docker.com/linux/ubuntu/gpg \
    -o /etc/apt/keyrings/docker.asc

  sudo chmod a+r /etc/apt/keyrings/docker.asc

  sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

  sudo apt update

  if confirm "Install Docker Engine packages now?"; then
    sudo apt install -y \
      docker-ce \
      docker-ce-cli \
      containerd.io \
      docker-buildx-plugin \
      docker-compose-plugin

    sudo systemctl enable --now docker

    echo "Docker installed."
  fi

  if confirm "Add current user to docker group?"; then
    sudo usermod -aG docker "$USER"
    echo "Added $USER to docker group."
    echo "Log out and back in before using docker without sudo."
  fi
fi

if confirm "Install niri and DankMaterialShell from Ubuntu PPAs?"; then
  "$(dirname "$0")/ubuntu-niri-dms.sh"
fi

echo
echo "Bootstrap finished."
echo "Log out and back in to pick up the new shell, Nix, and group membership."
echo "If you installed Nix, then apply the Home Manager profile:"
echo '  nix run github:nix-community/home-manager/master -- switch --flake "path:$HOME/dotfiles#personal"'
echo "For the current user instead, use the any profile:"
echo '  nix run github:nix-community/home-manager/master -- switch --impure --flake "path:$HOME/dotfiles#any"'
