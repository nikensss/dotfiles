#!/usr/bin/env bash

# Ubuntu Setup Script
# This script installs all development tools and packages from Darwin.sh, adapted for Ubuntu
#
# Package Installation Sources:
# - APT (Ubuntu repos): git, curl, wget, zsh, ripgrep, jq, hexedit, tmux, fzf, cmake,
#   exiftool, erlang, rebar3, llvm, boost, gcal, duff, luarocks, tidy, lua, fd-find, bat
# - APT (Official repos): neovim (PPA), httpie, postgresql-16, ngrok, gh
# - NPM: diff-so-fancy, fx, tree-sitter-cli, neovim, @nikensss/sauna, supabase, @railway/cli
# - Cargo: silicon, fnm, hexyl, cargo-nextest, tailspin, nixpacks
# - Snap: sleek
# - Install scripts: Rust, Deno, Bun, pyenv
# - Manual downloads: Go, Gleam
# - Skipped (macOS only): iterm2, xcode-build-server, swiftformat

# Check if running on Ubuntu
if ! grep -qi ubuntu /etc/os-release 2>/dev/null; then
  echo "Error: This script is designed for Ubuntu only."
  echo "Detected OS: $(cat /etc/os-release 2>/dev/null | grep PRETTY_NAME || echo 'Unknown')"
  exit 1
fi

source "$(dirname "${BASH_SOURCE[0]}")/setup-common.sh"

echo "${GREEN}Running Ubuntu setup script${RESET}"
echo "${LBLUE}Ubuntu version: $(lsb_release -d | cut -f2)${RESET}"

# Add necessary PPAs and repositories
echo "${BLUE}Adding repositories...${RESET}"

# Neovim PPA for latest version
sudo add-apt-repository ppa:neovim-ppa/unstable -y

# HTTPie official repository
curl -SsL https://packages.httpie.io/deb/KEY.gpg | sudo gpg --dearmor -o /usr/share/keyrings/httpie.gpg 2>/dev/null || true
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/httpie.gpg] https://packages.httpie.io/deb ./" | sudo tee /etc/apt/sources.list.d/httpie.list > /dev/null

# PostgreSQL official repository
sudo sh -c 'echo "deb http://apt.postgresql.org/pub/repos/apt $(lsb_release -cs)-pgdg main" > /etc/apt/sources.list.d/pgdg.list'
wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | sudo apt-key add -

# ngrok official repository
curl -s https://ngrok-agent.s3.amazonaws.com/ngrok.asc | sudo tee /etc/apt/trusted.gpg.d/ngrok.asc >/dev/null
echo "deb https://ngrok-agent.s3.amazonaws.com buster main" | sudo tee /etc/apt/sources.list.d/ngrok.list

# GitHub CLI official repository - gh is not in the Ubuntu repos, and Darwin.sh has
# installed it since the beginning, so a Linux box was the only one without it.
curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /etc/apt/trusted.gpg.d/githubcli-archive-keyring.gpg >/dev/null
echo "deb https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list

echo "${BLUE}Updating package lists...${RESET}"
sudo apt-get update

echo "${BLUE}Installing core packages via apt...${RESET}"
sudo apt-get install -y \
  curl wget zsh git gh neovim ripgrep jq hexedit tmux fzf cmake exiftool \
  erlang rebar3 llvm libboost-all-dev gcal duff luarocks tidy \
  lua5.4 liblua5.4-dev luajit libluajit-5.1-dev \
  librsvg2-bin fd-find bat httpie ngrok postgresql-16 \
  build-essential libssl-dev zlib1g-dev libbz2-dev libreadline-dev \
  libsqlite3-dev libncursesw5-dev xz-utils tk-dev libxml2-dev libxmlsec1-dev \
  libffi-dev liblzma-dev unzip ninja-build gettext pkg-config \
  software-properties-common

# Optional: install hexyl and tailspin via apt if Ubuntu 19.10+/24.04+
# Uncomment if you prefer apt over cargo for these tools
# sudo apt-get install -y hexyl 2>/dev/null || echo "hexyl not available via apt, will install via cargo"
# sudo apt-get install -y tailspin 2>/dev/null || echo "tailspin not available via apt, will install via cargo"

# Install tldr (available on Ubuntu 20.04+)
sudo apt-get install -y tldr 2>/dev/null || echo "${YELLOW}tldr not available via apt, will install via npm${RESET}"

# Create symlinks for fd and bat (Ubuntu renames them)
sudo ln -sf $(which fdfind) /usr/local/bin/fd 2>/dev/null || true
sudo ln -sf $(which batcat) /usr/local/bin/bat 2>/dev/null || true

# Install pyenv
echo "${BLUE}Installing pyenv...${RESET}"
if [ ! -d "$HOME/.pyenv" ]; then
  curl https://pyenv.run | bash
else
  echo "${LBLUE}pyenv already installed${RESET}"
fi

# rust and cargo
echo "${GREEN}Installing Rust and Cargo...${RESET}"
if ! command -v rustc &> /dev/null; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
  source "$HOME/.cargo/env"
else
  echo "${LBLUE}Rust already installed${RESET}"
fi

rustup component add rustfmt clippy

# Install Rust-based tools via Cargo
echo "${BLUE}Installing Rust packages via Cargo...${RESET}"
cargo install --locked \
  silicon \
  fnm \
  hexyl \
  cargo-nextest \
  tailspin \
  nixpacks

# Note: sleek is better installed via snap
echo "${BLUE}Installing sleek via snap...${RESET}"
sudo snap install sleek 2>/dev/null || echo "${YELLOW}Snap not available, skipping sleek${RESET}"

# Install Java 21 (OpenJDK)
echo "${BLUE}Installing Java 21...${RESET}"
if ! java -version 2>&1 | grep -q "version \"21"; then
  sudo apt-get install -y openjdk-21-jdk
  sudo update-alternatives --set java /usr/lib/jvm/java-21-openjdk-amd64/bin/java
  sudo update-alternatives --set javac /usr/lib/jvm/java-21-openjdk-amd64/bin/javac
else
  echo "${LBLUE}Java 21 already installed${RESET}"
fi

# Install Maven
echo "${BLUE}Installing Maven...${RESET}"
if ! command -v mvn &> /dev/null; then
  sudo apt-get install -y maven
else
  echo "${LBLUE}Maven already installed${RESET}"
fi

# Install Go (for delve and other tools)
echo "${BLUE}Installing Go...${RESET}"
if ! command -v go &> /dev/null; then
  GO_VERSION="1.21.5"
  wget "https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz"
  sudo rm -rf /usr/local/go
  sudo tar -C /usr/local -xzf "go${GO_VERSION}.linux-amd64.tar.gz"
  rm "go${GO_VERSION}.linux-amd64.tar.gz"
  export PATH=$PATH:/usr/local/go/bin
else
  echo "${LBLUE}Go already installed${RESET}"
fi

# Install Go tools
echo "${BLUE}Installing Go packages...${RESET}"
go install github.com/go-delve/delve/cmd/dlv@latest

# Install Gleam
echo "${BLUE}Installing Gleam...${RESET}"
if ! command -v gleam &> /dev/null; then
  GLEAM_VERSION="1.0.0"
  wget "https://github.com/gleam-lang/gleam/releases/download/v${GLEAM_VERSION}/gleam-v${GLEAM_VERSION}-x86_64-unknown-linux-musl.tar.gz"
  tar -xzf "gleam-v${GLEAM_VERSION}-x86_64-unknown-linux-musl.tar.gz"
  sudo mv gleam /usr/local/bin/
  rm "gleam-v${GLEAM_VERSION}-x86_64-unknown-linux-musl.tar.gz"
else
  echo "${LBLUE}Gleam already installed${RESET}"
fi

# Install Deno
echo "${BLUE}Installing Deno...${RESET}"
if ! command -v deno &> /dev/null; then
  curl -fsSL https://deno.land/install.sh | sh
else
  echo "${LBLUE}Deno already installed${RESET}"
fi

# Install Bun
echo "${BLUE}Installing Bun...${RESET}"
if ! command -v bun &> /dev/null; then
  curl -fsSL https://bun.sh/install | bash
else
  echo "${LBLUE}Bun already installed${RESET}"
fi

# Install asdf
echo "${BLUE}Installing asdf...${RESET}"
if [ ! -d "$HOME/.asdf" ]; then
  git clone https://github.com/asdf-vm/asdf.git ~/.asdf --branch v0.14.0
else
  echo "${LBLUE}asdf already installed${RESET}"
fi

# Install fnm and Node.js
echo "${BLUE}Setting up fnm and Node.js...${RESET}"
export PATH="$HOME/.cargo/bin:$PATH"
fnm install --lts
fnm use lts-latest
eval "$(fnm env --use-on-cd --shell bash)"

# Install npm global packages (all in one command for efficiency)
echo "${BLUE}Installing npm global packages...${RESET}"
npm i -g \
  neovim \
  @nikensss/sauna \
  diff-so-fancy \
  fx \
  tree-sitter-cli \
  supabase \
  @railway/cli

# Install tldr via npm if apt version wasn't available
if ! command -v tldr &> /dev/null; then
  echo "${BLUE}Installing tldr via npm...${RESET}"
  npm i -g tldr
fi

run_common_setup
