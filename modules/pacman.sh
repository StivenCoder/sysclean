#!/usr/bin/env bash
# SysClean — Module: pacman / yay (Arch Linux / Manjaro)

register_module "pacman" "pacman" "clean_pacman" \
  "Limpia pkg cache de pacman/yay y remueve huérfanas"

clean_pacman() {
  log_info "Limpiando pacman/yay cache"

  if ! command -v paccache &>/dev/null; then
    log_warn "paccache no encontrado. Instalando pacman-contrib..."
    run_cmd sudo pacman -S --noconfirm pacman-contrib
  fi

  if command -v paccache &>/dev/null || [[ "${DRY_RUN:-0}" -eq 1 ]]; then
    local before=0 after=0
    [[ -d /var/cache/pacman/pkg ]] && \
      before=$(du -sb /var/cache/pacman/pkg 2>/dev/null | awk '{print $1}' || echo 0)

    local keep="${PACMAN_KEEP_VERSIONS:-0}"
    run_cmd sudo paccache -rk"${keep}" --quiet || true
    run_cmd sudo paccache -ruk0 --quiet || true

    [[ -d /var/cache/pacman/pkg ]] && \
      after=$(du -sb /var/cache/pacman/pkg 2>/dev/null | awk '{print $1}' || echo 0)
    local freed=$((before - after))
    TOTAL_FREED=$((${TOTAL_FREED:-0} + freed))
    log_clean "pacman pkg cache liberado: $(human_diff "$freed")"
  fi

  # AUR / yay cache
  local yay_cache="$HOME/.cache/yay"
  if [[ -d "$yay_cache" ]]; then
    local yay_size
    yay_size=$(du -sb "$yay_cache" 2>/dev/null | awk '{print $1}' || echo 0)
    run_cmd rm -rf "${yay_cache:?}"/* "${yay_cache}"/.[!.]* 2>/dev/null || true
    TOTAL_FREED=$((${TOTAL_FREED:-0} + yay_size))
    log_clean "yay cache liberado: $(human_diff "$yay_size")"
  fi

  # Orphaned packages (automatic)
  local orphans
  orphans=$(pacman -Qdtq 2>/dev/null || true)
  if [[ -n "$orphans" ]]; then
    local -a orphan_array
    mapfile -t orphan_array <<< "$orphans"
    local count="${#orphan_array[@]}"
    log_info "Removiendo $count paquetes huérfanos: ${orphan_array[*]}"
    run_cmd sudo pacman -Rns --noconfirm "${orphan_array[@]}" || true
    log_clean "Huérfanas eliminadas: $count paquetes"
  else
    log_info "No hay paquetes huérfanos"
  fi
}
