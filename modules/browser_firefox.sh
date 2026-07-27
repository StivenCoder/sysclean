#!/usr/bin/env bash
# SysClean — Module: Mozilla Firefox

register_module "firefox" "firefox" "clean_firefox" \
  "Limpia cache de Firefox (preserva sesiones, cookies, historial y contraseñas)"

clean_firefox() {
  log_info "Limpiando caché de Mozilla Firefox"

  if is_process_running "firefox" || is_process_running "firefox-bin"; then
    log_warn "Firefox está ejecutándose — saltando (ciérralo y vuelve a ejecutar)"
    return 0
  fi

  local total_freed=0

  # Firefox stores XDG cache separately from profile data
  local cache_root="$HOME/.cache/mozilla/firefox"
  if [[ -d "$cache_root" ]]; then
    shopt -s nullglob
    for profile_cache in "$cache_root"/*/; do
      if [[ -d "$profile_cache" ]]; then
        local size
        size=$(du -sb "$profile_cache" 2>/dev/null | awk '{print $1}' || echo 0)

        # Only delete cache subdirectory content, never the profile dir itself
        run_cmd find "$profile_cache" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true
        total_freed=$((total_freed + size))
        TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
        log_clean "Firefox cache perfil '$(basename "$profile_cache")': $(human_diff "$size")"
      fi
    done
    shopt -u nullglob
  fi

  # Also clean crash reports
  local crash_dir="$HOME/.mozilla/firefox/Crash Reports"
  if [[ -d "$crash_dir" ]]; then
    local size
    size=$(du -sb "$crash_dir" 2>/dev/null | awk '{print $1}' || echo 0)
    run_cmd rm -rf "$crash_dir"
    total_freed=$((total_freed + size))
    TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
    log_clean "Firefox crash reports eliminados: $(human_diff "$size")"
  fi

  if [[ "$total_freed" -eq 0 ]]; then
    log_skip "Firefox: no se encontró cache para limpiar"
  else
    log_clean "Firefox total liberado: $(human_diff "$total_freed")"
  fi
}
