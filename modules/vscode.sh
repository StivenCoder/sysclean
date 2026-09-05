#!/usr/bin/env bash
# SysClean — Module: Visual Studio Code

register_module "vscode" "code" "clean_vscode" \
  "Limpia caches regenerables de VSCode (VSIX, HTTP, GPU, CachedData)"

clean_vscode() {
  log_info "Limpiando VSCode cache temporal"

  if is_process_running "code"; then
    log_warn "VSCode está ejecutándose — saltando"
    return 0
  fi

  local total_freed=0

  # Caches 100% regenerables (se recrean al abrir VSCode).
  # NUNCA se toca: User/settings.json, workspaceStorage, globalStorage,
  # extensiones instaladas ni agent-host/sdk-cache (SDKs del agente).
  local vscode_targets=(
    "$HOME/.config/Code/CachedExtensionVSIXs"
    "$HOME/.config/Code/Cache"
    "$HOME/.config/Code/CachedData"
    "$HOME/.config/Code/GPUCache"
    "$HOME/.config/Code/DawnWebGPUCache"
    "$HOME/.config/Code/DawnGraphiteCache"
    "$HOME/.config/Code/Code Cache"
    "$HOME/.config/Code/Crashpad"
  )

  for target in "${vscode_targets[@]}"; do
    if [[ -e "$target" ]]; then
      if is_protected "$target"; then
        log_error "ABORTADO: ruta protegida: $target"
        continue
      fi
      local size
      size=$(du -sb "$target" 2>/dev/null | awk '{print $1}' || echo 0)
      run_cmd rm -rf "$target"
      total_freed=$((total_freed + size))
      TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
      log_clean "VSCode cache: $(basename "$target") ($(human_diff "$size"))"
    fi
  done

  log_clean "VSCode total liberado: $(human_diff "$total_freed")"
}
