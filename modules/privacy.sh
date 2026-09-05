#!/usr/bin/env bash
# SysClean — Module: Privacy (OPT-IN)
#
# Borra el historial de comandos del shell (bash/zsh) y vacía la
# papelera XDG (~/.local/share/Trash).
#
# ⚠️  OPT-IN y SIN DESHACER: este módulo NO está en DEFAULT_MODULES y
# solo se ejecuta con invocación explícita:
#   cleanup --modules privacy
# Una limpieza normal (`cleanup`) jamás toca historiales ni papelera.
#
# Nota de seguridad: lib/safety.sh SIGUE protegiendo los historiales
# frente a todos los demás módulos. Este es la única excepción
# explícita y solo actúa bajo demanda directa del usuario.

register_module "privacy" "" "clean_privacy" \
  "Borra historial shell y vacía papelera (opt-in, sin deshacer)"

clean_privacy() {
  log_info "Módulo privacy (opt-in) solicitado explícitamente"
  log_warn "Esta acción no se puede deshacer"

  # 1. Historiales del shell. Se TRUNCAN (el archivo se conserva
  #    vacío) para no romper la sesión actual del shell.
  if [[ "${PRIVACY_CLEAN_HISTORY:-1}" -eq 1 ]]; then
    local histfiles=(
      "$HOME/.bash_history"
      "$HOME/.zsh_history"
      "$HOME/.zhistory"
    )
    local found=0
    for hist in "${histfiles[@]}"; do
      [[ -f "$hist" ]] || continue
      found=1
      local size
      size=$(du -sb "$hist" 2>/dev/null | awk '{print $1}' || echo 0)
      run_cmd truncate -s 0 "$hist"
      TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
      log_clean "Historial truncado: ${hist/#$HOME/\~} ($(human_diff "$size"))"
    done
    [[ "$found" -eq 0 ]] && log_info "Sin archivos de historial que limpiar"
    log_info "Tip: tu shell abierta reescribe su historial al cerrarse — reinicia la terminal"
  else
    log_info "PRIVACY_CLEAN_HISTORY=0 — conservando historiales"
  fi

  # 2. Papelera XDG. Se vacían files/ e info/ y se recrean los
  #    directorios según la especificación Freedesktop.
  if [[ "${PRIVACY_EMPTY_TRASH:-1}" -eq 1 ]]; then
    local trash="$HOME/.local/share/Trash"
    if [[ -d "$trash" ]]; then
      local size
      size=$(du -sb "$trash" 2>/dev/null | awk '{print $1}' || echo 0)
      run_cmd rm -rf "${trash:?}/files" "${trash:?}/info"
      run_cmd mkdir -p "${trash:?}/files" "${trash:?}/info"
      TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
      log_clean "Papelera vaciada: $(human_diff "$size")"
    else
      log_info "Sin papelera XDG — nada que vaciar"
    fi
  else
    log_info "PRIVACY_EMPTY_TRASH=0 — conservando papelera"
  fi
}
