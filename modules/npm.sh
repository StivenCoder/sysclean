#!/usr/bin/env bash
# SysClean — Module: NPM / Node.js

register_module "npm" "npm" "clean_npm" \
  "Limpia cache de npm (~/.npm/_cacache) y binarios npx (~/.npm/_npx)"

clean_npm() {
  log_info "Limpiando npm cache"

  if [[ "${NPM_CLEAN_CACHE:-1}" -eq 0 ]]; then
    log_info "NPM_CLEAN_CACHE=0 — omitiendo limpieza npm"
    return 0
  fi

  local npm_cache="$HOME/.npm/_cacache"
  local before=0
  [[ -d "$npm_cache" ]] && before=$(du -sb "$npm_cache" 2>/dev/null | awk '{print $1}' || echo 0)

  run_cmd npm cache clean --force 2>/dev/null || true
  TOTAL_FREED=$((${TOTAL_FREED:-0} + before))
  log_clean "npm cache liberado: $(human_diff "$before")"

  # Binarios npx descargados bajo demanda (se re-descargan al invocar npx).
  local npx_cache="$HOME/.npm/_npx"
  if [[ -d "$npx_cache" ]]; then
    if is_protected "$npx_cache"; then
      log_error "ABORTADO: ruta protegida: $npx_cache"
    else
      local size
      size=$(du -sb "$npx_cache" 2>/dev/null | awk '{print $1}' || echo 0)
      run_cmd rm -rf "$npx_cache"
      TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
      log_clean "npx cache liberado: $(human_diff "$size")"
    fi
  fi
}
