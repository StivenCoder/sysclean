#!/usr/bin/env bash
# SysClean v2.1.1 — System Cleanup for Arch / Manjaro Linux
# Author: stivencoder | License: MIT
# Supports: Arch / Manjaro Linux (any desktop environment)
set -euo pipefail

# ── Resolve project directory (works via symlink too) ─────────
SCRIPT_REAL_PATH=$(readlink -f "${BASH_SOURCE[0]}")
PROJECT_DIR=$(cd "$(dirname "$SCRIPT_REAL_PATH")" && pwd)

LOG_DIR="$PROJECT_DIR/logs"
LOG_FILE="$LOG_DIR/cleanup-$(date +%Y%m%d-%H%M%S).log"
DRY_RUN=0
VERBOSE=0
DISCOVER=0
LIST_MODULES=0
TOTAL_FREED=0
CUSTOM_MODULES=()

# ── Load user configuration ───────────────────────────────────
if [[ -f "$PROJECT_DIR/cleanup.conf" ]]; then
  # shellcheck source=/dev/null
  source "$PROJECT_DIR/cleanup.conf"
fi

# ── Usage ─────────────────────────────────────────────────────
usage() {
  local version
  version=$(cat "$PROJECT_DIR/VERSION" 2>/dev/null || echo "2.1.1")
  cat << EOF
SysClean v${version} — System Cleanup for Arch / Manjaro Linux

Uso: cleanup [OPCIONES]

Opciones:
  --dry-run             Simular sin eliminar archivos reales.
  --verbose             Mostrar mensajes detallados en pantalla.
  --modules mod1,mod2   Ejecutar solo los módulos especificados.
  --list-modules        Listar todos los módulos disponibles y su estado.
  --discover [MB]       Descubrir cachés sin módulo > umbral (default: 50MB).
  --version             Mostrar la versión instalada.
  --help, -h            Mostrar esta ayuda.

Ejemplos:
  cleanup --dry-run
  cleanup --modules chrome,firefox,npm
  cleanup --list-modules
  cleanup --discover 30
EOF
}

# ── Parse arguments ───────────────────────────────────────────
DISCOVER_THRESHOLD=50
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)       DRY_RUN=1 ;;
    --verbose)       VERBOSE=1 ;;
    --list-modules)  LIST_MODULES=1 ;;
    --discover)
      DISCOVER=1
      if [[ -n "${2:-}" ]] && [[ "$2" =~ ^[0-9]+$ ]]; then
        DISCOVER_THRESHOLD="$2"; shift
      fi
      ;;
    --version)
      cat "$PROJECT_DIR/VERSION" 2>/dev/null || echo "2.1.1"
      exit 0 ;;
    --modules)
      if [[ -z "${2:-}" ]]; then
        echo "Error: --modules requiere un argumento (ej: chrome,firefox)"
        exit 1
      fi
      IFS=',' read -ra CUSTOM_MODULES <<< "$2"; shift ;;
    --help|-h)  usage; exit 0 ;;
    *)
      echo "Error: Opción desconocida '$1'"
      usage; exit 1 ;;
  esac
  shift
done

# ── Initialize ────────────────────────────────────────────────
mkdir -p "$LOG_DIR"

# shellcheck source=/dev/null
source "$PROJECT_DIR/lib/core.sh"
# shellcheck source=/dev/null
source "$PROJECT_DIR/lib/safety.sh"
# shellcheck source=/dev/null
source "$PROJECT_DIR/lib/engine.sh"
# shellcheck source=/dev/null
source "$PROJECT_DIR/lib/detect.sh"

# Load all official modules + user plugins
load_all_modules "$PROJECT_DIR"

# ── List modules mode ─────────────────────────────────────────
if [[ "$LIST_MODULES" -eq 1 ]]; then
  list_modules
  exit 0
fi

# ── Discover mode ─────────────────────────────────────────────
if [[ "$DISCOVER" -eq 1 ]]; then
  discover_unknown_caches "$DISCOVER_THRESHOLD"
  exit 0
fi

# ── Determine which modules to run ───────────────────────────
if [[ ${#CUSTOM_MODULES[@]} -gt 0 ]]; then
  EXEC_MODULES=("${CUSTOM_MODULES[@]}")
elif [[ -v DEFAULT_MODULES && ${#DEFAULT_MODULES[@]} -gt 0 ]]; then
  EXEC_MODULES=("${DEFAULT_MODULES[@]}")
else
  # Auto: run all registered modules (engine filters by detection)
  EXEC_MODULES=("${MODULE_ORDER[@]}")
fi

# ── Run ───────────────────────────────────────────────────────
log_info "=== SysClean v$(cat "$PROJECT_DIR/VERSION" 2>/dev/null || echo "2.1.1") iniciado $(date '+%Y-%m-%d %H:%M:%S') ==="
[[ "$DRY_RUN" -eq 1 ]] && log_warn "*** MODO DRY-RUN: ningún archivo será eliminado ***"

run_modules "${EXEC_MODULES[@]}"

# ── Summary (Always output to STDOUT) ─────────────────────────
MODULE="main"
log_summary "=========================================="
log_summary "✨ SysClean — Resumen de Limpieza"
log_summary "TOTAL LIBERADO: $(human_diff "$TOTAL_FREED")"
log_summary "Espacio libre en disco: $(human_diff "$(bytes_free)")"
log_summary "Log escrito en: $LOG_FILE"
log_summary "=========================================="
