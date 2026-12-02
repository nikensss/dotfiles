#!/usr/bin/env bash

source "$(dirname "${BASH_SOURCE[0]}")/setup-common.sh"

if xcode-select -p &> /dev/null; then
  echo "${LBLUE}developer tools already installed${RESET}"
else
  echo "${GREEN}installing developer tools...${RESET}"
  xcode-select --install
fi

if ! command -v brew &> /dev/null; then
  echo "${GREEN}installing homebrew${RESET}"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install.sh)"
else
  echo "${LBLUE}homebrew already installed${RESET}"
fi

brew update

brew install bash
brew install git gh neovim ripgrep tree-sitter-cli lua luajit httpie jq bat tldr librsvg fx duff diff-so-fancy hexedit hexyl fnm tmux postgresql@16 luarocks gnu-sed fd fzf tidy-html5 cargo-nextest tailspin gleam erlang rebar3 pyenv pyenv-virtualenv cmake exiftool llvm boost btop tree wget curl nmap imagemagick pngcheck gcal p7zip parallel freeimage gtk+3 oven-sh/bun/bun zig stripe/stripe-cli/stripe silicon openjdk

brew install --cask iterm2 ghostty ngrok bruno gcloud-cli

brew upgrade

fnm install --lts
fnm use --lts
npm i -g neovim @nikensss/sauna

if command -v rustup &> /dev/null; then
  echo "${LBLUE}rust already installed${RESET}"
else
  echo "${GREEN}installing rust${RESET}"
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
  source "$HOME/.cargo/env"
fi
rustup component add rustfmt clippy

if command -v sleek &> /dev/null; then
  echo "${LBLUE}sleek already installed${RESET}"
else
  cargo install sleek
fi

run_common_setup
