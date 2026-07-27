#!/usr/bin/env bash
# SysClean — Plugin Engine (lib/engine.sh)
#
# Provides: register_module, load_all_modules, run_modules, list_modules

if [[ -v _SYSCLEAN_ENGINE_LOADED ]]; then return 0; fi
readonly _SYSCLEAN_ENGINE_LOADED=1

# Global module registry
declare -gA MODULE_REGISTRY   # name → function
declare -gA MODULE_GUARD      # name → detection guard (binary/path/"")
declare -gA MODULE_DESC       # name → human description
declare -ga MODULE_ORDER      # ordered list of registered module names

# ─────────────────────────────────────────────────────────────
# register_module NAME GUARD FUNCTION [DESCRIPTION]
#
# NAME:        Unique identifier for the module (e.g. "firefox")
# GUARD:       Binary/dirname that must exist to run this module.
#              Use "" to always run regardless of detection.
# FUNCTION:    Shell function to call for cleanup
# DESCRIPTION: Optional human-readable description
# ─────────────────────────────────────────────────────────────
register_module() {
  local name="$1"
  local guard="$2"
  local func="$3"
  local desc="${4:-$name cleanup module}"

  # Avoid duplicate registration
  if [[ -v "MODULE_REGISTRY[$name]" ]]; then
    return 0
  fi

  MODULE_REGISTRY["$name"]="$func"
  MODULE_GUARD["$name"]="$guard"
  MODULE_DESC["$name"]="$desc"
  MODULE_ORDER+=("$name")
}

# Expand legacy or group alias module names to individual registered modules
expand_module_aliases() {
  local -a input=("$@")
  local -a output=()
  for item in "${input[@]}"; do
    case "$item" in
      browser)    output+=("chrome" "firefox" "chromium") ;;
      user_cache) output+=("kde_cache") ;;
      *)          output+=("$item") ;;
    esac
  done
  echo "${output[@]}"
}

# Load all .sh files from modules/ then plugins/ directories
load_all_modules() {
  local project_dir="$1"

  # Official modules (alphabetical for deterministic order)
  local mod_dir="$project_dir/modules"
  if [[ -d "$mod_dir" ]]; then
    while IFS= read -r -d '' mod_file; do
      # shellcheck source=/dev/null
      source "$mod_file"
    done < <(find "$mod_dir" -maxdepth 1 -name "*.sh" -print0 | sort -z)
  fi

  # User plugins (drop-in, loaded after official modules)
  local plugin_dir="$project_dir/plugins"
  if [[ -d "$plugin_dir" ]]; then
    while IFS= read -r -d '' plugin_file; do
      # shellcheck source=/dev/null
      source "$plugin_file"
    done < <(find "$plugin_dir" -maxdepth 1 -name "*.sh" -print0 | sort -z)
  fi
}

# Run a list of modules, skipping those whose guard condition is not met
run_modules() {
  local -a raw_requested=("$@")
  local -a requested=()
  read -ra requested <<< "$(expand_module_aliases "${raw_requested[@]}")"

  for name in "${requested[@]}"; do
    if [[ ! -v "MODULE_REGISTRY[$name]" ]]; then
      log_warn "Módulo desconocido: '$name' — no está registrado"
      continue
    fi

    local guard="${MODULE_GUARD[$name]}"

    # Auto-detection: skip module if its required app is not installed
    if [[ -n "$guard" ]] && ! app_installed "$guard"; then
      log_skip "[$name] omitido — '$guard' no detectado en el sistema"
      continue
    fi

    # Execute the module's registered cleanup function
    local func="${MODULE_REGISTRY[$name]}"
    MODULE="$name"
    "$func"
  done
}

# Print a human-readable list of all registered modules and their status
list_modules() {
  echo ""
  echo "╔══════════════════════════════════════════════════╗"
  echo "║         SysClean — Módulos Disponibles           ║"
  echo "╚══════════════════════════════════════════════════╝"
  printf "  %-20s %-12s %-10s %s\n" "MÓDULO" "GUARD" "ESTADO" "DESCRIPCIÓN"
  echo "  ────────────────────────────────────────────────────────────────────────"
  for name in "${MODULE_ORDER[@]}"; do
    local guard="${MODULE_GUARD[$name]}"
    local desc="${MODULE_DESC[$name]}"
    local status
    if [[ -z "$guard" ]]; then
      status="✅ siempre"
    elif app_installed "$guard"; then
      status="✅ activo"
    else
      status="⏭  skip"
    fi
    printf "  %-20s %-12s %-10s %s\n" "$name" "${guard:-—}" "$status" "$desc"
  done
  echo ""
}
