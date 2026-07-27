#!/usr/bin/env bash
# SysClean — Module: Visual Studio Code

register_module "vscode" "code" "clean_vscode" \
  "Limpia VSCode VSIX cache y HTTP cache temporal"

clean_vscode() {
  log_info "Limpiando VSCode cache temporal"

  if is_process_running "code"; then
    log_warn "VSCode está ejecutándose — saltando"
    return 0
  fi

  local total_freed=0

  local vsix_cache="$HOME/.config/Code/CachedExtensionVSIXs"
  if [[ -d "$vsix_cache" ]]; then
    local size
    size=$(du -sb "$vsix_cache" 2>/dev/null | awk '{print $1}' || echo 0)
    run_cmd rm -rf "$vsix_cache"
    total_freed=$((total_freed + size))
    TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
    log_clean "VSCode VSIX cache: $(human_diff "$size")"
  fi

  local vscode_cache="$HOME/.config/Code/Cache"
  if [[ -d "$vscode_cache" ]]; then
    local size
    size=$(du -sb "$vscode_cache" 2>/dev/null | awk '{print $1}' || echo 0)
    run_cmd rm -rf "$vscode_cache"
    total_freed=$((total_freed + size))
    TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
    log_clean "VSCode HTTP cache: $(human_diff "$size")"
  fi

  log_clean "VSCode total liberado: $(human_diff "$total_freed")"
}
