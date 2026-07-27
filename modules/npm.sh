#!/usr/bin/env bash
# SysClean — Module: NPM / Node.js

register_module "npm" "npm" "clean_npm" \
  "Limpia cache de npm (~/.npm/_cacache)"

clean_npm() {
  log_info "Limpiando npm cache"

  local npm_cache="$HOME/.npm/_cacache"
  local before=0
  [[ -d "$npm_cache" ]] && before=$(du -sb "$npm_cache" 2>/dev/null | awk '{print $1}' || echo 0)

  run_cmd npm cache clean --force 2>/dev/null || true
  TOTAL_FREED=$((${TOTAL_FREED:-0} + before))
  log_clean "npm cache liberado: $(human_diff "$before")"
}
