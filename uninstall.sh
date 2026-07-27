#!/usr/bin/env bash
# SysClean Uninstaller — XDG Standard Compliant for Arch / Manjaro
set -euo pipefail

XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
INSTALL_DIR="$XDG_DATA_HOME/sysclean"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
TARGET_LINK="$BIN_DIR/cleanup"

echo "=========================================="
echo "Desinstalando SysClean..."
echo "=========================================="

# Remove binary symlink
if [[ -L "$TARGET_LINK" ]] || [[ -f "$TARGET_LINK" ]]; then
  rm -f "$TARGET_LINK"
  echo "✅ Enlace simbólico eliminado: $TARGET_LINK"
else
  echo "ℹ️ No se encontró $TARGET_LINK."
fi

# Remove application directory in ~/.local/share/sysclean
if [[ -d "$INSTALL_DIR" ]]; then
  rm -rf "$INSTALL_DIR"
  echo "✅ Directorio de aplicación eliminado: $INSTALL_DIR"
else
  echo "ℹ️ No se encontró directorio de instalación $INSTALL_DIR."
fi

echo "=========================================="
echo "🧹 SysClean ha sido completamente desinstalado del sistema."
echo "=========================================="
