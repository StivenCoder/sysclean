# 🧹 SysClean v2.4.0 — System Cleanup for Arch / Manjaro Linux

SysClean es un sistema profesional, modular e inteligente de limpieza y optimización del sistema para **Manjaro / Arch Linux**.

---

## 🏗️ Arquitectura del Sistema

```text
~/sysclean/                # Repositorio Git / Código fuente
├── cleanup.sh             # Entrypoint principal v2.4.0
├── cleanup.conf           # Configuración global de retención y módulos
├── install.sh             # Instalador autónomo XDG (~/.local/share/sysclean)
├── uninstall.sh           # Desinstalador completo XDG
├── VERSION                # Versión semver del sistema (2.4.0)
├── CHANGELOG.md           # Historial de cambios
├── README.md              # Documentación general
├── .gitignore             # Control de exclusiones Git
├── lib/                   # Núcleo interno del sistema (no modificar)
│   ├── core.sh            # Logging estructurado, terminal summary y helpers
│   ├── safety.sh          # Motor de protección de rutas y credenciales
│   ├── engine.sh          # Cargador dinámico de plugins y API register_module
│   └── detect.sh          # Detector inteligente de apps y escáner de cachés
├── modules/               # 12 Módulos oficiales de aplicaciones
│   ├── browser_chrome.sh, browser_firefox.sh, browser_chromium.sh
│   ├── pacman.sh, kde_cache.sh, logs.sh, npm.sh, pnpm.sh, devcache.sh
│   ├── vscode.sh, flatpak.sh, privacy.sh (opt-in)
├── plugins/               # Directorio drop-in para plugins del usuario
│   └── README.md          # Guía completa de desarrollo de plugins
└── tests/                 # Suite de pruebas unitarias (100% Cobertura)
    ├── run_tests.sh       # Runner principal (8 suites)
    ├── test_core.sh, test_safety.sh, test_engine.sh, test_detect.sh
    ├── test_modules.sh, test_cli.sh, test_installer.sh, test_functional.sh
```

---

## ⚙️ Instalación Autónomo XDG y Desinstalación

### Instalación:
```bash
cd ~/sysclean
./install.sh
```
El instalador:
1. Copia automáticamente toda la estructura operativa a **`~/.local/share/sysclean/`** (Estándar XDG).
2. Asigna permisos de ejecución (`chmod +x`) a todos los componentes.
3. Crea el enlace simbólico ejecutable en **`~/.local/bin/cleanup -> ~/.local/share/sysclean/cleanup.sh`**.
4. Ejecuta la suite de verificación unitaria integrada post-instalación.

> 💡 **Nota**: Una vez instalado, puedes borrar tranquilamente la carpeta de descarga o clonación `~/sysclean`. El comando `cleanup` funcionará de forma 100% independiente.

### Desinstalación:
```bash
cd ~/sysclean    # O ejecuta directamente uninstall.sh si lo conservas
./uninstall.sh
```
El desinstalador elimina el enlace `~/.local/bin/cleanup` y la carpeta de aplicación `~/.local/share/sysclean/`, dejando tu sistema 100% limpio.

---

## 🚀 Modo de Uso

Una vez instalado, el comando `cleanup` está disponible globalmente en tu terminal:

```bash
# Limpieza completa silenciosa (autodetecta apps instaladas)
cleanup

# Simulación segura (no elimina ningún archivo real)
cleanup --dry-run

# Modo detallado con salida explicativa en consola
cleanup --verbose --dry-run

# Listar módulos disponibles y su estado de detección (activo / skip / siempre)
cleanup --list-modules

# Descubrir cachés no gestionadas mayores a 50MB (o especificar umbral en MB)
cleanup --discover
cleanup --discover 20

# Ejecutar únicamente módulos específicos
cleanup --modules chrome,firefox,npm

# Borrar historial shell + vaciar papelera (opt-in, sin deshacer)
cleanup --modules privacy

# Mostrar versión instalada o ayuda
cleanup --version
cleanup --help
```

---

## 📊 Respuesta Visual en Terminal

Al finalizar cualquier ejecución del comando `cleanup` en modo normal, la terminal **siempre** muestra una tarjeta con el resumen ejecutivo:

```text
==========================================
✨ SysClean — Resumen de Limpieza
TOTAL LIBERADO: 420MiB
Espacio libre en disco: 8,0GiB
Log escrito en: ~/.local/share/sysclean/logs/cleanup-20260727-121859.log
==========================================
```

- **Detalle paso a paso**: Se registra ordenadamente en el archivo `.log`.
- **Resumen ejecutivo**: Se imprime de forma inmediata en la pantalla del usuario.

---

## 🛡️ Seguridad e Inviolabilidad de Datos

SysClean cuenta con un motor de seguridad impenetrable (`lib/safety.sh`) que **jamás** eliminará:
- Sesiones, galletas (cookies), contraseñas e historial de navegadores (Chrome, Firefox, Chromium).
- Configuración y llaves SSH (`~/.ssh`).
- Credenciales de Git (`~/.gitconfig`, `~/.git-credentials`).
- Configuración de GitHub CLI (`~/.config/gh`).
- Configuración, almacenamiento y extensiones de VSCode (`~/.config/Code/User/*`).
- Configuraciones de OpenCode (`~/.config/opencode`) y Antigravity (`~/.gemini`).
- Archivos de configuración del shell (`.bashrc`, `.zshrc`, `.p10k.zsh`).
- Historiales del shell (`.bash_history`, `.zsh_history`, `.zhistory`) — salvo invocación explícita de `cleanup --modules privacy` (opt-in, sin deshacer).

---

## 🔌 Creación de Plugins Personalizados

Puedes añadir soporte para cualquier aplicación creando un script `.sh` en `plugins/` (o en `~/.local/share/sysclean/plugins/`):

```bash
#!/usr/bin/env bash
# plugins/discord.sh

register_module "discord" "discord" "clean_discord" "Limpia cache de Discord"

clean_discord() {
  local cache="$HOME/.cache/discord"
  [[ -d "$cache" ]] || return 0
  local size; size=$(du -sb "$cache" | awk '{print $1}')
  run_cmd rm -rf "$cache"
  TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
  log_clean "Discord cache liberado: $(human_diff "$size")"
}
```

Consulta [`plugins/README.md`](file://~/sysclean/plugins/README.md) para más detalles.

---

## 🧪 Pruebas Unitarias (100% Cobertura)

Para ejecutar toda la suite de pruebas:
```bash
bash ~/sysclean/tests/run_tests.sh
```
