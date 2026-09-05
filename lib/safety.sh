#!/usr/bin/env bash
# SysClean — Safety Engine (lib/safety.sh)

# Guard: idempotent sourcing (readonly variables safe to re-source)
if [[ -v _SYSCLEAN_SAFETY_LOADED ]]; then return 0; fi
readonly _SYSCLEAN_SAFETY_LOADED=1

readonly NEVER_DELETE=(
  "$HOME/.gitconfig"
  "$HOME/.git-credentials"
  "$HOME/.config/gh"
  "$HOME/.config/Code/User/settings.json"
  "$HOME/.config/Code/User/keybindings.json"
  "$HOME/.config/Code/User/snippets"
  "$HOME/.config/Code/User/globalStorage"
  "$HOME/.config/Code/User/workspaceStorage"
  "$HOME/.config/Code/User/chatLanguageModels.json"
  "$HOME/.config/Code/Cookies"
  "$HOME/.config/Code/Local Storage"
  "$HOME/.config/google-chrome/Default/Cookies"
  "$HOME/.config/google-chrome/Default/Login Data"
  "$HOME/.config/google-chrome/Default/Local Storage"
  "$HOME/.config/google-chrome/Default/Session Storage"
  "$HOME/.config/google-chrome/Default/Bookmarks"
  "$HOME/.config/google-chrome/Default/Preferences"
  "$HOME/.config/google-chrome/Default/History"
  "$HOME/.config/google-chrome/Local State"
  "$HOME/.config/google-chrome/Default/Web Data"
  "$HOME/.config/opencode"
  "$HOME/.local/share/opencode"
  "$HOME/.gemini"
  "$HOME/.zshrc"
  "$HOME/.zsh_history"
  "$HOME/.zhistory"
  "$HOME/.bash_history"
  "$HOME/.p10k.zsh"
  "$HOME/.bashrc"
  "$HOME/.profile"
  "$HOME/.nvm/versions"
  "$HOME/.ssh"
)

is_protected() {
  local target="$1"
  target="${target%/}"

  for protected in "${NEVER_DELETE[@]}"; do
    local prot_norm="${protected%/}"
    if [[ "$target" == "$prot_norm" ]] || [[ "$target" == "$prot_norm"/* ]]; then
      return 0
    fi
  done
  return 1
}

is_process_running() {
  local process="$1"
  pgrep -x "$process" &>/dev/null
}
