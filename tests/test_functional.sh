#!/usr/bin/env bash
# SysClean Unit Test — test_functional.sh
#
# Ejecuta los módulos nuevos en modo REAL (DRY_RUN=0, borrado de verdad)
# contra un HOME aislado (mktemp) para verificar el comportamiento de
# borrado sin poner en riesgo ningún archivo del usuario.
# Cubre las ramas que test_modules.sh (dry-run) no puede verificar:
# poda multi-versión de Playwright, caches de proyecto, metadata pnpm,
# truncado de historial y vaciado de papelera.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# HOME aislado ANTES de cargar nada: todo el borrado queda confinado aquí.
export FAKE_HOME
FAKE_HOME="$(mktemp -d)"
export HOME="$FAKE_HOME"

cleanup_test() { rm -rf "$FAKE_HOME" "${LOG_FILE:-}"; }
trap cleanup_test EXIT

source "$SCRIPT_DIR/lib/core.sh"
source "$SCRIPT_DIR/lib/safety.sh"
source "$SCRIPT_DIR/lib/engine.sh"
source "$SCRIPT_DIR/lib/detect.sh"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/cleanup.conf"

echo "Running test_functional.sh..."

DRY_RUN=0
VERBOSE=0
LOG_FILE="$(mktemp)"
TOTAL_FREED=0

fail() {
  echo "FAIL: $1"
  exit 1
}

# ── Stub de pnpm (no toca el store real del sistema) ──────────────
mkdir -p "$HOME/bin"
cat > "$HOME/bin/pnpm" << 'STUB_EOF'
#!/usr/bin/env bash
# Stub: solo entiende lo que clean_pnpm invoca.
if [[ "${1:-}" == "store" && "${2:-}" == "path" ]]; then
  echo "$HOME/.local/share/pnpm/store"
  exit 0
fi
if [[ "${1:-}" == "store" && "${2:-}" == "prune" ]]; then
  rm -rf "${HOME:?}/.local/share/pnpm/store/"*
  exit 0
fi
exit 0
STUB_EOF
chmod +x "$HOME/bin/pnpm"
export PATH="$HOME/bin:$PATH"

# ── Fixtures ──────────────────────────────────────────────────────
# pnpm: store con contenido + metadata + resto de install interrumpida
mkdir -p "$HOME/.local/share/pnpm/store/v10/pkgA" "$HOME/.cache/pnpm/metadata-v1.3" \
         "$HOME/.local/share/pnpm/.tools/pnpm/11.23.0_tmp_99999_0"
echo "x" > "$HOME/.local/share/pnpm/store/v10/pkgA/f.bin"
echo "x" > "$HOME/.cache/pnpm/metadata-v1.3/m.bin"
echo "x" > "$HOME/.local/share/pnpm/.tools/pnpm/11.23.0_tmp_99999_0/t.bin"

# npm: caché npx descargada bajo demanda
mkdir -p "$HOME/.npm/_npx"
echo "x" > "$HOME/.npm/_npx/n.bin"

# Playwright: 2 versiones de chromium (vieja+nueva) + 1 ffmpeg vigente
mkdir -p "$HOME/.cache/ms-playwright/chromium-1000" \
         "$HOME/.cache/ms-playwright/chromium-2000" \
         "$HOME/.cache/ms-playwright/ffmpeg-1011"
echo "old" > "$HOME/.cache/ms-playwright/chromium-1000/f.bin"
echo "new" > "$HOME/.cache/ms-playwright/chromium-2000/f.bin"
echo "ff" > "$HOME/.cache/ms-playwright/ffmpeg-1011/f.bin"
touch -d "2020-01-01 00:00:00" "$HOME/.cache/ms-playwright/chromium-1000"
touch -d "2025-01-01 00:00:00" "$HOME/.cache/ms-playwright/chromium-2000"

# Proyecto: build caches + python (incluye .vite, el caso del bug -o)
PROJ="$HOME/Proyectos/demo"
mkdir -p "$PROJ/.turbo" "$PROJ/node_modules/.vite" "$PROJ/node_modules/.cache" \
         "$PROJ/.next/cache" "$PROJ/pkg/__pycache__" "$PROJ/pkg/.pytest_cache"
echo "x" > "$PROJ/.turbo/t.bin"
echo "x" > "$PROJ/node_modules/.vite/v.bin"
echo "x" > "$PROJ/node_modules/.cache/c.bin"
echo "x" > "$PROJ/.next/cache/n.bin"
echo "x" > "$PROJ/pkg/__pycache__/m.pyc"
echo "x" > "$PROJ/pkg/.pytest_cache/p.bin"
echo "x" > "$PROJ/stale.pyc"
echo "print('keep me')" > "$PROJ/pkg/main.py"
echo "keep" > "$PROJ/.env"
DEV_SCAN_ROOTS=("$HOME/Proyectos")

# Privacy: historial + papelera con contenido
echo "secret-cmd" > "$HOME/.zhistory"
mkdir -p "$HOME/.local/share/Trash/files/junk" "$HOME/.local/share/Trash/info"
echo "x" > "$HOME/.local/share/Trash/files/junk/f.bin"
echo "x" > "$HOME/.local/share/Trash/info/junk.trashinfo"

# Prisma: engines descargados (regenerables con `prisma generate`)
mkdir -p "$HOME/.cache/prisma"
echo "x" > "$HOME/.cache/prisma/eng.bin"

load_all_modules "$SCRIPT_DIR"

# ── 1. pnpm real ──────────────────────────────────────────────────
MODULE="pnpm"
clean_pnpm >/dev/null 2>&1
[[ ! -e "$HOME/.cache/pnpm/metadata-v1.3" ]] || fail "pnpm no eliminó la metadata"
[[ -z "$(ls -A "$HOME/.local/share/pnpm/store" 2>/dev/null)" ]] || fail "pnpm stub prune no vació el store"
[[ ! -e "$HOME/.local/share/pnpm/.tools/pnpm/11.23.0_tmp_99999_0" ]] || fail "pnpm no eliminó restos tmp de .tools"

# ── 1b. npm real (limpia _cacache vacío + _npx en HOME aislado) ────
MODULE="npm"
clean_npm >/dev/null 2>&1
[[ ! -e "$HOME/.npm/_npx" ]] || fail "npm no eliminó el cache npx"

# ── 2. devcache real ──────────────────────────────────────────────
MODULE="devcache"
clean_devcache >/dev/null 2>&1
[[ ! -e "$HOME/.cache/ms-playwright/chromium-1000" ]] || fail "devcache no podó el chromium viejo"
[[ -d "$HOME/.cache/ms-playwright/chromium-2000" ]] || fail "devcache eliminó el chromium vigente"
[[ -d "$HOME/.cache/ms-playwright/ffmpeg-1011" ]] || fail "devcache eliminó familia de versión única"
[[ ! -e "$PROJ/.turbo" ]] || fail "devcache no limpió .turbo"
[[ ! -e "$PROJ/node_modules/.vite" ]] || fail "devcache no limpió node_modules/.vite"
[[ ! -e "$PROJ/node_modules/.cache" ]] || fail "devcache no limpió node_modules/.cache"
[[ ! -e "$PROJ/.next/cache" ]] || fail "devcache no limpió .next/cache"
[[ -d "$PROJ/.next" ]] || fail "devcache eliminó .next completo (solo debía vaciar cache/)"
[[ -d "$PROJ/node_modules" ]] || fail "devcache tocó node_modules activo"
[[ ! -e "$PROJ/pkg/__pycache__" ]] || fail "devcache no limpió __pycache__"
[[ ! -e "$PROJ/pkg/.pytest_cache" ]] || fail "devcache no limpió .pytest_cache"
[[ ! -e "$PROJ/stale.pyc" ]] || fail "devcache no eliminó .pyc sueltos"
[[ -f "$PROJ/pkg/main.py" ]] || fail "devcache eliminó código fuente .py"
[[ -f "$PROJ/.env" ]] || fail "devcache eliminó .env"
[[ ! -e "$HOME/.cache/prisma" ]] || fail "devcache no limpió Prisma engines"

# ── 3. privacy real ───────────────────────────────────────────────
MODULE="privacy"
clean_privacy >/dev/null 2>&1
[[ -f "$HOME/.zhistory" ]] || fail "privacy eliminó el archivo de historial (debía truncarlo)"
[[ ! -s "$HOME/.zhistory" ]] || fail "privacy no truncó el historial"
[[ -d "$HOME/.local/share/Trash/files" ]] || fail "privacy no recreó Trash/files"
[[ -d "$HOME/.local/share/Trash/info" ]] || fail "privacy no recreó Trash/info"
[[ -z "$(ls -A "$HOME/.local/share/Trash/files" 2>/dev/null)" ]] || fail "privacy no vació Trash/files"
[[ -z "$(ls -A "$HOME/.local/share/Trash/info" 2>/dev/null)" ]] || fail "privacy no vació Trash/info"

# ── 4. Contabilidad ───────────────────────────────────────────────
[[ "$TOTAL_FREED" -gt 0 ]] || fail "TOTAL_FREED no acumuló bytes en ejecución real"

echo "PASS: test_functional.sh"
