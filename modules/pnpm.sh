#!/usr/bin/env bash
# SysClean — Module: PNPM / Node.js
#
# Cubre el hueco que `npm.sh` no cubre para desarrolladores full-stack
# que usan pnpm: el content-addressable store (~/.local/share/pnpm/store,
# típicamente 1-3GB) y la metadata de registro (~/.cache/pnpm/metadata-*).
#
# Seguridad:
# - `pnpm store prune` solo elimina paquetes NO referenciados por ningún
#   proyecto en disco (comando oficial de pnpm, regenerable con
#   `pnpm install`). Nunca toca `node_modules` de tus proyectos.
# - La metadata del registro se regenera sola en el próximo `pnpm install`.
# - Los dirs `~/.local/share/pnpm/.tools/*_tmp_*` son restos de
#   instalaciones interrumpidas de versiones (`pnpm env`): pnpm nunca
#   los referencia tras una instalación exitosa. Siempre se eliminan.
# - Respeta PNPM_STORE_PRUNE=0 para omitir el prune y solo limpiar metadata.

register_module "pnpm" "pnpm" "clean_pnpm" \
  "Poda store huérfano de pnpm, limpia metadata y restos tmp"

clean_pnpm() {
  log_info "Limpiando pnpm store y metadata"

  # 1. Podar paquetes no referenciados del store (oficial, seguro)
  if [[ "${PNPM_STORE_PRUNE:-1}" -eq 1 ]]; then
    local store_dir
    store_dir=$(pnpm store path 2>/dev/null || echo "$HOME/.local/share/pnpm/store")

    local before=0 after=0
    [[ -d "$store_dir" ]] && \
      before=$(du -sb "$store_dir" 2>/dev/null | awk '{print $1}' || echo 0)

    run_cmd pnpm store prune 2>/dev/null || true

    [[ -d "$store_dir" ]] && \
      after=$(du -sb "$store_dir" 2>/dev/null | awk '{print $1}' || echo 0)
    local freed=$((before - after))
    [[ "$freed" -lt 0 ]] && freed=0
    TOTAL_FREED=$((${TOTAL_FREED:-0} + freed))
    log_clean "pnpm store podado: $(human_diff "$freed")"
  else
    log_info "PNPM_STORE_PRUNE=0 — omitiendo 'pnpm store prune'"
  fi

  # 2. Metadata del registro (cache HTTP regenerable)
  shopt -s nullglob
  local meta_dirs=("$HOME/.cache/pnpm"/metadata-*)
  shopt -u nullglob

  local meta_freed=0
  for target in "${meta_dirs[@]}"; do
    [[ -e "$target" ]] || continue
    if is_protected "$target"; then
      log_error "ABORTADO: ruta protegida: $target"
      continue
    fi
    local size
    size=$(du -sb "$target" 2>/dev/null | awk '{print $1}' || echo 0)
    run_cmd rm -rf "$target"
    meta_freed=$((meta_freed + size))
    TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
    log_clean "pnpm metadata: $(basename "$target") ($(human_diff "$size"))"
  done

  # Nota set -e: if/fi explícito (un `[[ ]] && ...` final retornaría 1
  # cuando NO hay metadata y abortaría todo el cleanup).
  if [[ "$meta_freed" -gt 0 ]]; then
    log_clean "pnpm metadata total: $(human_diff "$meta_freed")"
  fi

  # 3. Restos de instalaciones interrumpidas de versiones (`pnpm env`).
  #    Los dirs `*_tmp_*` bajo .tools/ jamás son referenciados por pnpm.
  local tools_dir="$HOME/.local/share/pnpm/.tools"
  if [[ -d "$tools_dir" ]]; then
    shopt -s nullglob
    local tmp_dirs=("$tools_dir"/*/*_tmp_*)
    shopt -u nullglob

    for target in "${tmp_dirs[@]}"; do
      [[ -e "$target" ]] || continue
      if is_protected "$target"; then
        log_error "ABORTADO: ruta protegida: $target"
        continue
      fi
      local size
      size=$(du -sb "$target" 2>/dev/null | awk '{print $1}' || echo 0)
      run_cmd rm -rf "$target"
      TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
      log_clean "pnpm tool tmp: $(basename "$target") ($(human_diff "$size"))"
    done
  fi
}
