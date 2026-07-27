#!/usr/bin/env bash
# SysClean — Module: Chromium (prepared)
# Guard: chromium binary — auto-skipped if not installed

register_module "chromium" "chromium" "clean_chromium" \
  "Limpia cache de Chromium (preserva sesiones y cookies)"

clean_chromium() {
  log_info "Limpiando caché de Chromium"

  if is_process_running "chromium" || is_process_running "chromium-browser"; then
    log_warn "Chromium está ejecutándose — saltando"
    return 0
  fi

  local chromium_dir="$HOME/.config/chromium"
  local cache_dir="$HOME/.cache/chromium"

  local safe_targets=(
    "$chromium_dir/Default/Cache"
    "$chromium_dir/Default/Code Cache"
    "$chromium_dir/Default/GPUCache"
    "$chromium_dir/GPUPersistentCache"
    "$chromium_dir/Crash Reports"
    "$chromium_dir/component_crx_cache"
  )

  local total_freed=0
  for target in "${safe_targets[@]}"; do
    if [[ -e "$target" ]] && ! is_protected "$target"; then
      local size
      size=$(du -sb "$target" 2>/dev/null | awk '{print $1}' || echo 0)
      run_cmd rm -rf "$target"
      total_freed=$((total_freed + size))
      TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
      log_clean "Chromium cache: $(basename "$target") ($(human_diff "$size"))"
    fi
  done

  [[ -d "$cache_dir" ]] && {
    local size
    size=$(du -sb "$cache_dir" 2>/dev/null | awk '{print $1}' || echo 0)
    run_cmd rm -rf "$cache_dir"
    total_freed=$((total_freed + size))
    TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
    log_clean "Chromium user cache: $(human_diff "$size")"
  }

  log_clean "Chromium total liberado: $(human_diff "$total_freed")"
}
