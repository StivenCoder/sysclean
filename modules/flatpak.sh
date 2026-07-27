#!/usr/bin/env bash
# SysClean — Module: Flatpak
# Guard: flatpak binary — auto-skipped if Flatpak is not installed

register_module "flatpak" "flatpak" "clean_flatpak" \
  "Elimina runtimes de Flatpak no utilizados por ninguna app instalada"

clean_flatpak() {
  log_info "Limpiando Flatpak runtimes no utilizados"

  run_cmd flatpak uninstall --unused --noninteractive 2>/dev/null || true
  log_clean "Flatpak: runtimes no usados eliminados"
}
