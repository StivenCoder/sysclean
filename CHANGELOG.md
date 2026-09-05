# Changelog — SysClean

Todas las modificaciones notables de **SysClean** están documentadas en este archivo.

El formato se basa en [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
y este proyecto se rige por [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.4.0] - 2026-09-05

### Added
- **pnpm**: limpia restos de instalaciones interrumpidas (`~/.local/share/pnpm/.tools/*/*_tmp_*`, p. ej. ~100MB tras un `pnpm env` fallido). pnpm nunca referencia esos dirs.
- **npm**: limpia binarios npx (`~/.npm/_npx`, re-descargables) y `NPM_CLEAN_CACHE=0` ahora sí omite el módulo (antes la flag existía pero se ignoraba).
- **devcache**: nueva categoría Prisma (`~/.cache/prisma`, regenerable con `prisma generate`), opt-out vía `DEV_CLEAN_PRISMA=1`.
- **Tests**: `test_functional.sh` cubre los tres casos en modo real (tmp de pnpm, `_npx`, Prisma); `test_modules.sh` exige `DEV_CLEAN_PRISMA=1`.

## [2.3.0] - 2026-09-05

### Added
- **Módulo `privacy` (OPT-IN)** (`modules/privacy.sh`): trunca historiales de shell (`.bash_history`, `.zsh_history`, `.zhistory`) con `truncate -s 0` (conserva el archivo para no romper la sesión) y vacía la papelera XDG (`~/.local/share/Trash/files` + `info`, recreando los directorios). No está en `DEFAULT_MODULES`: solo se ejecuta con `cleanup --modules privacy`. Opt-out por categoría con `PRIVACY_CLEAN_HISTORY` y `PRIVACY_EMPTY_TRASH`.

### Changed
- **`lib/safety.sh`**: `NEVER_DELETE` ahora también protege `~/.zhistory` y `~/.bash_history` (antes solo `.zsh_history`), así ningún otro módulo puede tocar historiales por accidente. El módulo `privacy` es la única excepción explícita.
- **`tests/test_functional.sh`**: nueva 8ª suite que ejecuta `pnpm`, `devcache` y `privacy` en modo REAL contra un HOME aislado (mktemp + stub de pnpm), verificando borrado de verdad: poda multi-versión de Playwright, `.vite`/`.turbo`/`.next/cache`/`__pycache__`, preservación de `.env`/fuente/`node_modules`, truncado de historial y vaciado de papelera.

### Fixed
- **devcache (find `-o`)**: el `find` de `node_modules/.vite` / `node_modules/.cache` unía ramas con `-o` sin paréntesis, así `-print0` solo aplicaba a la segunda rama y `.vite` jamás se encontraba. Ahora usa `\( -path A -o -path B \)`.
- **devcache/pnpm (`set -e`)**: `_clean_devcache_projects` y `clean_pnpm` terminaban en `[[ ... ]] && log_...`; cuando la condición era falsa la función retornaba 1 y `set -e` abortaba todo el cleanup en ejecuciones reales (silenciosas). Ahora usan `if/fi` explícito. Auditoría extendida a todos los módulos: el resto termina en `log_*` o `if/fi` (retorno 0).

## [2.2.0] - 2026-09-05

### Added
- **Módulo `pnpm`** (`modules/pnpm.sh`): ejecuta `pnpm store prune` (elimina solo paquetes no referenciados del store en `~/.local/share/pnpm/store`) y limpia la metadata regenerable de `~/.cache/pnpm/metadata-*`. Opt-out vía `PNPM_STORE_PRUNE=0`. Cubre el hueco de `npm.sh` para desarrolladores full-stack con pnpm (~2.9GB típicos entre store + metadata).
- **Módulo `devcache`** (`modules/devcache.sh`): limpia solo caches regenerables de desarrollo — versiones antiguas de navegadores Playwright en `~/.cache/ms-playwright` (conserva la más reciente de cada familia), build caches por proyecto (`.turbo`, `.next/cache`, `node_modules/.vite`, `node_modules/.cache`) y bytecode Python (`__pycache__`, `*.pyc`, `.pytest_cache`, `.ruff_cache`, `.mypy_cache`). Escanea `DEV_SCAN_ROOTS` (por defecto `~/Proyectos`), configurable por categoría con `DEV_CLEAN_PLAYWRIGHT_OLD`, `DEV_CLEAN_BUILD_CACHES` y `DEV_CLEAN_PYTHON`. Nunca toca `node_modules` activos, `.env` ni SDKs.
- **`cleanup.conf`**: nuevas opciones `PNPM_STORE_PRUNE`, `DEV_CLEAN_*`, `DEV_SCAN_ROOTS`; `DEFAULT_MODULES` ahora incluye `pnpm` y `devcache`.

### Changed
- **Chrome** (`modules/browser_chrome.sh`): ahora limpia `Service Worker/CacheStorage` y `Service Worker/ScriptCache` (~1.1GB típicos en dev). Preserva `Service Worker/Database` (registros activos), cookies, sesiones e historial.
- **VSCode** (`modules/vscode.sh`): además de VSIX y HTTP cache, limpia `CachedData`, `GPUCache`, `Dawn*Cache`, `Code Cache` y `Crashpad` (todo regenerable). Sigue preservando settings, workspaceStorage, extensiones y `agent-host/sdk-cache`.

## [2.1.1] - 2026-07-27

### Added
- **Estándar XDG de Instalación Autónoma**: `install.sh` copia automáticamente toda la estructura a `~/.local/share/sysclean/` y enlaza `~/.local/bin/cleanup -> ~/.local/share/sysclean/cleanup.sh`. Permite borrar la carpeta de descarga/fuente de forma 100% segura.
- **Terminal Summary Feedback (`log_summary`)**: Añadida la función `log_summary` y nivel `SUMMARY` en `lib/core.sh`. El resumen final (`✨ SysClean — Resumen de Limpieza`) se muestra SIEMPRE en STDOUT al finalizar la ejecución, incluso en modo silencioso.
- **Desinstalador Completo XDG**: `uninstall.sh` remueve el enlace ejecutable `~/.local/bin/cleanup` y la carpeta de aplicación `~/.local/share/sysclean/`.

### Fixed
- **Legacy Module Alias Expansion**: Añadida la función `expand_module_aliases` en `engine.sh` que expande automáticamente nombres obsoletos como `browser` (a `chrome`, `firefox`, `chromium`) y `user_cache` (a `kde_cache`).
- **`cleanup.conf`**: Actualizado `DEFAULT_MODULES` con nombres de módulos nativos de v2.0+ (`chrome`, `firefox`, `kde_cache`, etc.).
- **Portabilidad Absoluta**: Eliminadas rutas fijas de usuarios en documentación y código fuente en favor de la notación `~/` y `$XDG_DATA_HOME`.
- **GitHub Integration**: Configurado repositorio remoto `https://github.com/StivenCoder/sysclean.git` en rama `main`.

## [2.1.0] - 2026-07-27

### Added
- **100% Cobertura de Pruebas Unitarias**: Suite de pruebas renovada con 7 runners principales (`test_core.sh`, `test_safety.sh`, `test_engine.sh`, `test_detect.sh`, `test_modules.sh`, `test_cli.sh`, `test_installer.sh`).
- **Test Runner Consolidado**: `tests/run_tests.sh` ejecuta todas las pruebas, reporta métricas y retorna código de salida acorde.
- **Sincronización Installer / Uninstaller**: `install.sh` asigna permisos a `modules/*.sh` y `plugins/*.sh`, admite anulación por variable `BIN_DIR` y ejecuta tests de verificación post-instalación sin bucles de recursión.
- **`uninstall.sh`**: Admite anulación `BIN_DIR` para pruebas aisladas.

### Refactored & Security Fixes
- **Eliminación de Código Legado**: Eliminados archivos obsoletos en `lib/` (`browser.sh`, `logs.sh`, `npm.sh`, `pacman.sh`, `user_cache.sh`, `vscode.sh`) migrados a `modules/`.
- **Recursion Guard**: Agregado guard `SYSCLEAN_SKIP_TESTS` para evitar llamadas recursivas en el instalador durante pruebas.

## [2.0.0] - 2026-07-27

### Added
- **Plugin Engine** (`lib/engine.sh`): Sistema modular con `register_module NAME GUARD FUNC DESC`. Cualquier app se añade en ~10 líneas sin tocar el núcleo.
- **Auto-Detection** (`lib/detect.sh`): `app_installed()` detecta apps por binario, `~/.config/`, `~/.cache/` o Flatpak. Módulos se saltean automáticamente si la app no está instalada.
- **`--list-modules`**: Lista todos los módulos registrados con su estado (activo/skip/siempre).
- **`--discover [MB]`**: Escanea `~/.cache` y reporta directorios grandes sin módulo asignado. Facilita la creación de plugins.
- **Firefox** (`modules/browser_firefox.sh`): Soporte completo preservando sesiones, cookies y contraseñas.
- **Chromium** (`modules/browser_chromium.sh`): Soporte preparado, auto-skippeado si no está instalado.
- **KDE Cache** (`modules/kde_cache.sh`): Módulo KDE-específico extraído, auto-skippeado en escritorios no-KDE.
- **Flatpak** (`modules/flatpak.sh`): Limpia runtimes no usados, auto-skippeado si Flatpak no existe.
- **`plugins/`**: Directorio drop-in para módulos del usuario. Incluye `README.md` con guía de autor.
- **`modules/`**: Directorio oficial de módulos, separado de `lib/` (motor interno).
- **Git repository**: Historial de versiones con tags semánticos (`v1.0.1`, `v2.0.0`).
- **`test_engine.sh`**: Test suite ampliada a 6 tests (register, dedup, detection, guard skip).

## [1.0.1] - 2026-07-27

### Fixed
- **BUG-01** (Crítico): `DEFAULT_MODULES` array expansion producía un único string con todos los módulos en lugar de 6 elementos separados. Ningún módulo se ejecutaba correctamente.
- **BUG-02** (Crítico): Doble sourcing de `core.sh` y `safety.sh` causaba error fatal por redeclaración de variables `readonly`. Solucionado con guards de idempotencia (`_SYSCLEAN_CORE_LOADED`, `_SYSCLEAN_SAFETY_LOADED`).
- **BUG-03** (Medio): `TOTAL LIBERADO` siempre reportaba `0B`. Cada módulo ahora acumula el espacio liberado en la variable global `TOTAL_FREED`.
- **BUG-04** (Medio): `--modules` sin argumento causaba comportamiento indefinido. Ahora se valida que `$2` esté presente.
- **SEC-01** (Crítico): `sudo bash -c "..."` con paths no sanitizados en `logs.sh` — reemplazado por comandos `sudo tail`, `sudo tee` y `sudo mv` con argumentos posicionales seguros.
- **SEC-02** (Medio): Variable `$orphans` sin comillas en `sudo pacman -Rns` — reemplazada por array con `mapfile`.
- **QUALITY-02** (Bajo): El resumen final aparecía etiquetado con el nombre del último módulo (`[vscode]`). Se resetea `MODULE="main"` antes del bloque de resumen.
- **QUALITY-03** (Bajo): `PACMAN_KEEP_VERSIONS` de `cleanup.conf` no era utilizado por `pacman.sh`. Ahora pasa el valor a `paccache -rk`.

## [1.0.0] - 2026-07-27

### Añadido
- Versión inicial de SysClean para Manjaro / Arch Linux.
- Arquitectura modular desacoplada en `~/sysclean`.
- Instalador (`install.sh`) y desinstalador limpio (`uninstall.sh`).
- Módulos independientes: `pacman`, `browser`, `logs`, `user_cache`, `npm`, `vscode`.
- Motor de seguridad `safety.sh` con lista blanca estricta de rutas protegidas (Git, GH CLI, Chrome sessions/cookies, VSCode settings, OpenCode, AGY, SSH keys).
- Soporte para simulación sin cambios (`--dry-run`).
- Pruebas unitarias integradas en `tests/run_tests.sh`.
