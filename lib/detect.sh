#!/usr/bin/env bash
# SysClean — Detection Engine (lib/detect.sh)
#
# Provides app_installed() and discover_unknown_caches()

if [[ -v _SYSCLEAN_DETECT_LOADED ]]; then return 0; fi
readonly _SYSCLEAN_DETECT_LOADED=1

# Check if an application is available on the system by multiple methods.
# Returns 0 (found) / 1 (not found)
app_installed() {
  local app="$1"

  # 1. Binary in PATH
  command -v "$app" &>/dev/null && return 0
  # 2. XDG config directory
  [[ -d "$HOME/.config/$app" ]] && return 0
  # 3. XDG cache directory
  [[ -d "$HOME/.cache/$app" ]] && return 0
  # 4. Flatpak (case-insensitive)
  if command -v flatpak &>/dev/null; then
    flatpak list 2>/dev/null | grep -qi "$app" && return 0
  fi

  return 1
}

# Scan ~/.cache for directories above a size threshold that are NOT covered
# by any registered module. Suggests candidates for new plugins.
discover_unknown_caches() {
  local threshold_mb="${1:-50}"
  local threshold_bytes=$((threshold_mb * 1024 * 1024))

  echo ""
  echo "╔══════════════════════════════════════════════════╗"
  echo "║  🔍 SysClean Auto-Discovery — Cachés sin módulo  ║"
  echo "╚══════════════════════════════════════════════════╝"
  echo "   Umbral: > ${threshold_mb}MB | Directorio: ~/.cache"
  echo ""

  local found=0
  while IFS= read -r -d '' dir; do
    local app_name
    app_name=$(basename "$dir")

    # Skip directories already handled by registered modules
    if [[ -v "MODULE_GUARD[$app_name]" ]] || [[ -v "MODULE_REGISTRY[$app_name]" ]]; then
      continue
    fi

    local size
    size=$(du -sb "$dir" 2>/dev/null | awk '{print $1}' || echo 0)

    if [[ "$size" -gt "$threshold_bytes" ]]; then
      echo "  💡  $app_name — $(human_diff "$size")"
      echo "      Path: $dir"
      echo "      Sugerencia: crea plugins/${app_name}.sh con register_module"
      echo ""
      found=$((found + 1))
    fi
  done < <(find "$HOME/.cache" -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null)

  if [[ "$found" -eq 0 ]]; then
    echo "  ✅ No se encontraron cachés no gestionadas por encima del umbral."
  else
    echo "  Total candidatos encontrados: $found"
    echo "  Consulta plugins/README.md para crear tus propios módulos."
  fi
  echo ""
}
