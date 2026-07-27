#!/usr/bin/env bash
# SysClean — Module: KDE Plasma Cache
# Guard: plasmashell binary — auto-skipped on non-KDE systems

register_module "kde_cache" "plasmashell" "clean_kde_cache" \
  "Limpia cachés de KDE Plasma (se regeneran automáticamente)"

clean_kde_cache() {
  log_info "Limpiando cachés de KDE Plasma"

  local kde_patterns=(
    "$HOME/.cache/plasma_theme_"*.kcache
    "$HOME/.cache/kwinsession.kcache"
    "$HOME/.cache/plasmashell"
    "$HOME/.cache/systemsettings"
    "$HOME/.cache/ksplash"
    "$HOME/.cache/spectacle"
    "$HOME/.cache/ksycoca6_"*
    "$HOME/.cache/qtshadercache"*
    "$HOME/.cache/kwin"
    "$HOME/.cache/polkit-kde-authentication-agent-1"
    "$HOME/.cache/thumbnails"
    "$HOME/.cache/fontconfig"
    "$HOME/.cache/mesa_shader_cache"
  )

  local total_freed=0
  for pattern in "${kde_patterns[@]}"; do
    shopt -s nullglob
    local matches=($pattern)
    shopt -u nullglob

    for target in "${matches[@]}"; do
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
        log_clean "KDE cache: $(basename "$target") ($(human_diff "$size"))"
      fi
    done
  done

  log_clean "KDE cache total liberado: $(human_diff "$total_freed")"
}
