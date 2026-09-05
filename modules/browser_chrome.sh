#!/usr/bin/env bash
# SysClean — Module: Google Chrome

register_module "chrome" "google-chrome-stable" "clean_chrome" \
  "Limpia cache de Google Chrome (preserva sesiones y cookies)"

clean_chrome() {
  log_info "Limpiando caché de Google Chrome"

  if is_process_running "chrome" || is_process_running "google-chrome" || \
     is_process_running "google-chrome-stable"; then
    log_warn "Chrome está ejecutándose — saltando (ciérralo y vuelve a ejecutar)"
    return 0
  fi

  local chrome_dir="$HOME/.config/google-chrome"
  local cache_dir="$HOME/.cache/google-chrome"

  local safe_targets=(
    "$chrome_dir/Default/Cache"
    "$chrome_dir/Default/Code Cache"
    "$chrome_dir/Default/GPUCache"
    "$chrome_dir/GPUPersistentCache"
    "$chrome_dir/GraphiteDawnCache"
    "$chrome_dir/Crash Reports"
    "$chrome_dir/component_crx_cache"
    "$chrome_dir/extensions_crx_cache"
    "$chrome_dir/BrowserMetrics"
    "$chrome_dir/DeferredBrowserMetrics"
    "$chrome_dir/Default/blob_storage"
    "$chrome_dir/Default/AutofillAiModelCache"
    "$chrome_dir/Default/BudgetDatabase"
    # Service Worker HTTP caches (1GB+ típico en dev). Se regeneran solos.
    # NO se toca Service Worker/Database (contiene los registros activos).
    "$chrome_dir/Default/Service Worker/CacheStorage"
    "$chrome_dir/Default/Service Worker/ScriptCache"
  )

  local total_freed=0
  for target in "${safe_targets[@]}"; do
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
      log_clean "Cache: $target ($(human_diff "$size"))"
    fi
  done

  if [[ -d "$cache_dir" ]]; then
    local size
    size=$(du -sb "$cache_dir" 2>/dev/null | awk '{print $1}' || echo 0)
    run_cmd rm -rf "$cache_dir"
    total_freed=$((total_freed + size))
    TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
    log_clean "Cache usuario Chrome: $(human_diff "$size")"
  fi

  log_clean "Chrome total liberado: $(human_diff "$total_freed")"
}
