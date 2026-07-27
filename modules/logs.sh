#!/usr/bin/env bash
# SysClean — Module: System Logs

register_module "logs" "" "clean_logs" \
  "Vacía journald (3d), logs Xorg, VSCode y npm"

clean_logs() {
  log_info "Limpiando logs del sistema (retención: ${LOG_RETENTION_DAYS:-3} días)"

  # journald vacuum
  if command -v journalctl &>/dev/null || [[ "${DRY_RUN:-0}" -eq 1 ]]; then
    run_cmd sudo journalctl --vacuum-time="${LOG_RETENTION_DAYS:-3}d" --quiet || true
    log_clean "journald vacuumizado a ${LOG_RETENTION_DAYS:-3} días"
  fi

  # Xorg old logs
  shopt -s nullglob
  local xorg_old=(/var/log/Xorg.*.log.old /var/log/Xorg.*.log.old.*)
  shopt -u nullglob
  for f in "${xorg_old[@]}"; do
    [[ -f "$f" ]] && run_cmd sudo rm -f "$f" && log_clean "Eliminado: $f"
  done

  # VSCode session logs older than retention days
  if [[ -d "$HOME/.config/Code/logs" ]]; then
    local count
    count=$(find "$HOME/.config/Code/logs" -maxdepth 1 \
      -mtime +"${LOG_RETENTION_DAYS:-3}" -type d 2>/dev/null | wc -l || echo 0)
    if [[ "$count" -gt 0 ]]; then
      run_cmd find "$HOME/.config/Code/logs" -maxdepth 1 \
        -mtime +"${LOG_RETENTION_DAYS:-3}" -type d -exec rm -rf {} + 2>/dev/null || true
      log_clean "VSCode logs: $count sesiones antiguas eliminadas"
    fi
  fi

  # npm logs
  if [[ -d "$HOME/.npm/_logs" ]]; then
    local npm_logs
    npm_logs=$(find "$HOME/.npm/_logs" -name "*.log" 2>/dev/null | wc -l || echo 0)
    run_cmd find "$HOME/.npm/_logs" -name "*.log" -delete 2>/dev/null || true
    log_clean "npm logs: $npm_logs archivos eliminados"
  fi

  # Rotate pacman.log if > 50MB
  local pacman_log="/var/log/pacman.log"
  if [[ -f "$pacman_log" ]]; then
    local size
    size=$(du -sb "$pacman_log" 2>/dev/null | awk '{print $1}' || echo 0)
    if [[ "$size" -gt 52428800 ]]; then
      run_cmd sudo tail -n 5000 "$pacman_log" | sudo tee "${pacman_log}.tmp" > /dev/null || true
      run_cmd sudo mv "${pacman_log}.tmp" "$pacman_log" || true
      log_clean "pacman.log rotado (>50MB)"
    fi
  fi
}
