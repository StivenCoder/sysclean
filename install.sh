#!/usr/bin/env bash
# SysClean Installer — XDG Standard Compliant for Arch / Manjaro
set -euo pipefail

SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
INSTALL_DIR="$XDG_DATA_HOME/sysclean"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
TARGET_LINK="$BIN_DIR/cleanup"

echo "=========================================="
echo "Installing SysClean v$(cat "$SOURCE_DIR/VERSION" 2>/dev/null || echo "2.1.1") to $INSTALL_DIR..."
echo "=========================================="

# Ensure directories exist
mkdir -p "$BIN_DIR"
mkdir -p "$INSTALL_DIR"

# Copy project files to XDG INSTALL_DIR if source is different from install dir
if [[ "$SOURCE_DIR" != "$INSTALL_DIR" ]]; then
  echo "📦 Copiando archivos del sistema a $INSTALL_DIR..."
  cp -f "$SOURCE_DIR/cleanup.sh" \
        "$SOURCE_DIR/install.sh" \
        "$SOURCE_DIR/uninstall.sh" \
        "$SOURCE_DIR/cleanup.conf" \
        "$SOURCE_DIR/VERSION" \
        "$SOURCE_DIR/CHANGELOG.md" \
        "$SOURCE_DIR/README.md" \
        "$INSTALL_DIR/" 2>/dev/null || true

  for sub in "lib" "modules" "plugins" "tests"; do
    if [[ -d "$SOURCE_DIR/$sub" ]]; then
      mkdir -p "$INSTALL_DIR/$sub"
      cp -a "$SOURCE_DIR/$sub/." "$INSTALL_DIR/$sub/" 2>/dev/null || true
    fi
  done
fi

# Assign executable permissions in INSTALL_DIR
chmod +x "$INSTALL_DIR/cleanup.sh" \
         "$INSTALL_DIR/install.sh" \
         "$INSTALL_DIR/uninstall.sh" \
         "$INSTALL_DIR"/lib/*.sh \
         "$INSTALL_DIR"/modules/*.sh \
         "$INSTALL_DIR"/tests/*.sh 2>/dev/null || true

if [[ -d "$INSTALL_DIR/plugins" ]]; then
  chmod +x "$INSTALL_DIR"/plugins/*.sh 2>/dev/null || true
fi

# Create symlink in ~/.local/bin/cleanup -> ~/.local/share/sysclean/cleanup.sh
ln -sf "$INSTALL_DIR/cleanup.sh" "$TARGET_LINK"

echo "✅ Archivos instalados en: $INSTALL_DIR"
echo "✅ Permisos asignados correctamente."
echo "✅ Enlace simbólico creado: $TARGET_LINK -> $INSTALL_DIR/cleanup.sh"

# Run self-verification tests in the installed location
if [[ "${SYSCLEAN_SKIP_TESTS:-0}" -ne 1 ]] && [[ -f "$INSTALL_DIR/tests/run_tests.sh" ]]; then
  echo ""
  echo "🧪 Ejecutando pruebas de verificación en $INSTALL_DIR..."
  SYSCLEAN_SKIP_TESTS=1 bash "$INSTALL_DIR/tests/run_tests.sh"
fi

# Check if ~/.local/bin is in PATH
echo ""
if [[ ":$PATH:" != *":$BIN_DIR:"* ]]; then
  echo "⚠️ ADVERTENCIA: $BIN_DIR no parece estar en tu PATH actual."
  echo "Asegúrate de agregar 'export PATH=\"\$HOME/.local/bin:\$PATH\"' en tu ~/.zshrc o ~/.bashrc."
else
  echo "✅ $BIN_DIR está activo en tu PATH."
fi

echo "=========================================="
echo "🎉 SysClean instalado correctamente."
echo "Puedes borrar la carpeta de descarga si lo deseas."
echo "Ejecuta 'cleanup --help' o 'cleanup --dry-run' para comenzar."
echo "=========================================="
