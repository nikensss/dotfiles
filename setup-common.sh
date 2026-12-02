#!/usr/bin/env bash

# Sourced by Darwin.sh and Linux.sh. Every step skips itself when already done, so re-running repairs a machine.

dotfiles_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
zsh_custom="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

setup_colors() {
  if [ -t 1 ]; then
    RED=$(printf '\033[31m')
    GREEN=$(printf '\033[32m')
    YELLOW=$(printf '\033[33m')
    CYAN=$(printf '\033[36m')
    BLUE=$(printf '\033[34m')
    LBLUE=$(printf '\033[94m')
    BOLD=$(printf '\033[1m')
    RESET=$(printf '\033[m')
  else
    RED=""
    GREEN=""
    YELLOW=""
    CYAN=""
    BLUE=""
    LBLUE=""
    BOLD=""
    RESET=""
  fi
}
setup_colors

clone_if_missing() {
  local url="$1" dest="$2"
  shift 2
  if [ -d "$dest" ]; then
    echo "${LBLUE}$(basename "$dest") already installed${RESET}"
  else
    git clone "$@" "$url" "$dest"
  fi
}

link_into_place() {
  local src="$1" dest="$2" backup_dir="$3"
  if [ "$(readlink "$dest")" = "$src" ]; then
    echo "${LBLUE}$dest already linked${RESET}"
    return
  fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    mkdir -p "$backup_dir"
    echo "${LBLUE}backing up $dest to $backup_dir${RESET}"
    mv "$dest" "$backup_dir/$(basename "$dest").bak.$(date +%Y%m%d%H%M%S)"
  fi
  echo "${CYAN}linking $dest -> $src${RESET}"
  ln -s "$src" "$dest"
}

install_tmux_plugins() {
  echo "${GREEN}tmux plugin manager and themes${RESET}"
  clone_if_missing https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
  clone_if_missing https://github.com/jimeh/tmux-themepack.git ~/.tmux-themepack
}

install_vscode_js_debug() {
  mkdir -p ~/repos
  if [ -d ~/repos/vscode-js-debug ]; then
    echo "${LBLUE}vscode-js-debug already installed${RESET}"
    return
  fi
  echo "${GREEN}installing vscode-js-debug${RESET}"
  git clone git@github.com:microsoft/vscode-js-debug.git ~/repos/vscode-js-debug
  (cd ~/repos/vscode-js-debug && npm install --legacy-peer-deps && npx gulp dapDebugServer)
}

install_oh_my_zsh() {
  if [ -d ~/.oh-my-zsh ]; then
    echo "${LBLUE}oh-my-zsh already installed${RESET}"
  else
    echo "${GREEN}installing oh-my-zsh${RESET}"
    # --unattended: without it the installer ends with `exec zsh`, killing the rest of this script.
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
  fi

  echo "${GREEN}installing oh-my-zsh plugins and theme${RESET}"
  clone_if_missing https://github.com/zsh-users/zsh-syntax-highlighting.git "$zsh_custom/plugins/zsh-syntax-highlighting"
  clone_if_missing https://github.com/zsh-users/zsh-autosuggestions "$zsh_custom/plugins/zsh-autosuggestions"
  clone_if_missing https://github.com/jeffreytse/zsh-vi-mode "$zsh_custom/plugins/zsh-vi-mode"
  clone_if_missing https://github.com/romkatv/powerlevel10k.git "$zsh_custom/themes/powerlevel10k" --depth=1
}

link_dotfiles() {
  echo "${BLUE}linking dotfiles${RESET}"
  link_into_place "$dotfiles_dir/bin" ~/bin ~/dotfiles_old

  local file
  for file in tmux.conf tmux.conf.local zshrc p10k.zsh zsh_aliases zsh_functions gitconfig; do
    link_into_place "$dotfiles_dir/$file" ~/."$file" ~/dotfiles_old
  done

  mkdir -p ~/.config
  link_into_place "$dotfiles_dir/nvim" ~/.config/nvim ~/oldconfig
}

install_claude_hooks() {
  echo "${BLUE}restoring Claude statusline${RESET}"
  "$dotfiles_dir/bin/claude-statusline-restore" || echo "${YELLOW}statusline restore skipped (install jq, then run: claude-statusline-restore)${RESET}"

  echo "${BLUE}installing Claude herd hooks${RESET}"
  "$dotfiles_dir/bin/claude-herd-install" || echo "${YELLOW}herd hooks skipped (install jq, then run: claude-herd-install)${RESET}"
}

use_zsh_as_login_shell() {
  local zsh_path
  zsh_path=$(command -v zsh)
  if [ "$SHELL" = "$zsh_path" ]; then
    echo "${LBLUE}login shell already $zsh_path${RESET}"
  elif chsh -s "$zsh_path"; then
    export SHELL="$zsh_path"
    echo "${GREEN}login shell changed to $zsh_path${RESET}"
  else
    echo "${RED}chsh failed, change your login shell to $zsh_path manually${RESET}"
  fi
}

run_common_setup() {
  install_tmux_plugins
  install_vscode_js_debug
  install_oh_my_zsh
  link_dotfiles
  install_claude_hooks
  use_zsh_as_login_shell

  cd "$HOME" || exit 1
  echo "${GREEN}We are done! 🥳${RESET}"
  exec zsh -l
}
