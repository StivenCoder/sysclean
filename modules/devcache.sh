#!/usr/bin/env bash
# SysClean — Module: Dev Cache (full-stack)
#
# Limpia ÚNICAMENTE caches regenerables de desarrollo. Nunca toca código
# fuente, `node_modules` activos, `.env`, bases de datos ni SDKs:
#
#  1. Playwright: elimina versiones ANTIGUAS de navegadores
#     (~/.cache/ms-playwright), conservando la más reciente de cada
#     familia (chromium, firefox, webkit, ffmpeg). Se reinstalan con
#     `npx playwright install`.
#  2. Build caches por proyecto: `.turbo`, `.next/cache`,
#     `node_modules/.vite`, `node_modules/.cache` bajo DEV_SCAN_ROOTS.
#     Se regeneran con el próximo `build` / `dev`.
#  3. Python: `__pycache__`, `.pytest_cache`, `.ruff_cache`, `.mypy_cache`
#     bajo DEV_SCAN_ROOTS. Bytecode 100% regenerable.
#
# Todo es opt-out por categoría vía cleanup.conf:
#   DEV_CLEAN_PLAYWRIGHT_OLD / DEV_CLEAN_BUILD_CACHES / DEV_CLEAN_PYTHON /
#   DEV_CLEAN_PRISMA

register_module "devcache" "" "clean_devcache" \
  "Limpia caches regenerables de dev (Playwright viejos, build, Python)"

_clean_devcache_playwright() {
  [[ "${DEV_CLEAN_PLAYWRIGHT_OLD:-1}" -eq 1 ]] || {
    log_info "DEV_CLEAN_PLAYWRIGHT_OLD=0 — omitiendo Playwright"
    return 0
  }

  local pw_dir="$HOME/.cache/ms-playwright"
  [[ -d "$pw_dir" ]] || return 0

  # Agrupar por familia (chromium-1234 -> chromium) y quedarnos con
  # el directorio más reciente (mtime) de cada familia.
  declare -A newest_path=()
  declare -A newest_mtime=()
  declare -A family_count=()

  while IFS= read -r -d '' dir; do
    local base family mtime
    base=$(basename "$dir")
    family=$(sed -E 's/-[0-9]+$//' <<< "$base")
    mtime=$(stat -c %Y "$dir" 2>/dev/null || echo 0)
    family_count["$family"]=$((${family_count["$family"]:-0} + 1))
    if [[ -z "${newest_path[$family]:-}" ]] || [[ "$mtime" -gt "${newest_mtime[$family]:-0}" ]]; then
      newest_mtime["$family"]="$mtime"
      newest_path["$family"]="$dir"
    fi
  done < <(find "$pw_dir" -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null)

  local freed=0
  while IFS= read -r -d '' dir; do
    local base family
    base=$(basename "$dir")
    family=$(sed -E 's/-[0-9]+$//' <<< "$base")
    # Conservar el más reciente de cada familia; borrar el resto
    # solo si la familia tiene más de una versión instalada.
    if [[ "${family_count[$family]:-0}" -gt 1 ]] && [[ "$dir" != "${newest_path[$family]}" ]]; then
      if is_protected "$dir"; then
        log_error "ABORTADO: ruta protegida: $dir"
        continue
      fi
      local size
      size=$(du -sb "$dir" 2>/dev/null | awk '{print $1}' || echo 0)
      run_cmd rm -rf "$dir"
      freed=$((freed + size))
      TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
      log_clean "Playwright obsoleto: $base ($(human_diff "$size"))"
    fi
  done < <(find "$pw_dir" -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null)

  if [[ "$freed" -eq 0 ]]; then
    log_info "Playwright: sin versiones obsoletas (todo vigente)"
  else
    log_clean "Playwright total liberado: $(human_diff "$freed")"
  fi
}

_clean_devcache_projects() {
  local do_build="${DEV_CLEAN_BUILD_CACHES:-1}"
  local do_py="${DEV_CLEAN_PYTHON:-1}"
  [[ "$do_build" -eq 1 || "$do_py" -eq 1 ]] || {
    log_info "Build/Python desactivados en cleanup.conf — omitiendo escaneo"
    return 0
  }

  # Raíces a escanear (configurable, por defecto solo Proyectos).
  local -a roots=()
  if [[ -v DEV_SCAN_ROOTS && "${#DEV_SCAN_ROOTS[@]}" -gt 0 ]]; then
    roots=("${DEV_SCAN_ROOTS[@]}")
  else
    roots=("$HOME/Proyectos")
  fi

  local freed=0
  for root in "${roots[@]}"; do
    [[ -d "$root" ]] || continue

    # 2a. Directorios de build regenerables (capados a profundidad 5).
    if [[ "$do_build" -eq 1 ]]; then
      while IFS= read -r -d '' dir; do
        if is_protected "$dir"; then
          log_error "ABORTADO: ruta protegida: $dir"
          continue
        fi
        local size
        size=$(du -sb "$dir" 2>/dev/null | awk '{print $1}' || echo 0)
        run_cmd rm -rf "$dir"
        freed=$((freed + size))
        TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
        log_clean "Build cache: ${dir/#$HOME/\~} ($(human_diff "$size"))"
      done < <(find "$root" -maxdepth 5 -type d \
        \( -name ".turbo" \) \
        -not -path "*/node_modules/*" -print0 2>/dev/null)

      # node_modules/.vite y node_modules/.cache (caché del bundler)
      while IFS= read -r -d '' dir; do
        if is_protected "$dir"; then
          log_error "ABORTADO: ruta protegida: $dir"
          continue
        fi
        local size
        size=$(du -sb "$dir" 2>/dev/null | awk '{print $1}' || echo 0)
        run_cmd rm -rf "$dir"
        freed=$((freed + size))
        TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
        log_clean "Bundler cache: ${dir/#$HOME/\~} ($(human_diff "$size"))"
      done < <(find "$root" -maxdepth 6 -type d \
        \( -path "*/node_modules/.vite" -o -path "*/node_modules/.cache" \) \
        -print0 2>/dev/null)

      # .next/cache (Next.js) — se borra el subdir cache, no todo .next
      while IFS= read -r -d '' dir; do
        if is_protected "$dir"; then
          log_error "ABORTADO: ruta protegida: $dir"
          continue
        fi
        local size
        size=$(du -sb "$dir" 2>/dev/null | awk '{print $1}' || echo 0)
        run_cmd rm -rf "$dir"
        freed=$((freed + size))
        TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
        log_clean "Next cache: ${dir/#$HOME/\~} ($(human_diff "$size"))"
      done < <(find "$root" -maxdepth 5 -type d -path "*.next/cache" -print0 2>/dev/null)
    fi

    # 2b. Caches Python regenerables (bytecode + tool caches).
    if [[ "$do_py" -eq 1 ]]; then
      while IFS= read -r -d '' dir; do
        if is_protected "$dir"; then
          log_error "ABORTADO: ruta protegida: $dir"
          continue
        fi
        local size
        size=$(du -sb "$dir" 2>/dev/null | awk '{print $1}' || echo 0)
        run_cmd rm -rf "$dir"
        freed=$((freed + size))
        TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
        log_clean "Python cache: ${dir/#$HOME/\~} ($(human_diff "$size"))"
      done < <(find "$root" -maxdepth 6 -type d \
        \( -name "__pycache__" -o -name ".pytest_cache" \
           -o -name ".ruff_cache" -o -name ".mypy_cache" \) -print0 2>/dev/null)

      local pyc_count=0
      pyc_count=$(find "$root" -maxdepth 6 -type f -name "*.pyc" 2>/dev/null | wc -l || echo 0)
      if [[ "$pyc_count" -gt 0 ]]; then
        run_cmd find "$root" -maxdepth 6 -type f -name "*.pyc" -delete 2>/dev/null || true
        log_clean "Python bytecode: $pyc_count archivos .pyc eliminados"
      fi
    fi
  done

  # Nota set -e: if/fi explícito (un `[[ ]] && ...` final retornaría 1
  # cuando SÍ se liberó espacio y abortaría todo el cleanup).
  if [[ "$freed" -eq 0 ]]; then
    log_info "Proyectos: sin build/Python caches que limpiar"
  fi
}

clean_devcache() {
  log_info "Limpiando caches regenerables de desarrollo"
  _clean_devcache_playwright
  _clean_devcache_projects
  _clean_devcache_prisma
  log_clean "DevCache: paso completado"
}

# Motores de Prisma descargados (~/.cache/prisma). Se regeneran con
# `prisma generate` en el próximo uso.
_clean_devcache_prisma() {
  [[ "${DEV_CLEAN_PRISMA:-1}" -eq 1 ]] || {
    log_info "DEV_CLEAN_PRISMA=0 — omitiendo Prisma"
    return 0
  }

  local prisma_dir="$HOME/.cache/prisma"
  [[ -d "$prisma_dir" ]] || return 0

  if is_protected "$prisma_dir"; then
    log_error "ABORTADO: ruta protegida: $prisma_dir"
    return 0
  fi
  local size
  size=$(du -sb "$prisma_dir" 2>/dev/null | awk '{print $1}' || echo 0)
  run_cmd rm -rf "$prisma_dir"
  TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
  log_clean "Prisma engines: $(human_diff "$size")"
}
