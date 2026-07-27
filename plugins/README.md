# 🔌 SysClean — Guía para crear Plugins

Cualquier usuario puede extender SysClean añadiendo soporte para nuevas aplicaciones
sin tocar el código fuente principal. Solo necesitas crear un archivo `.sh` aquí.

---

## Plantilla mínima

Crea el archivo `plugins/mi_app.sh`:

```bash
#!/usr/bin/env bash
# SysClean Plugin — Mi App

# 1. Registrar el módulo (OBLIGATORIO)
# Parámetros: nombre, binario/guard, función, descripción
register_module "mi_app" "mi_app" "clean_mi_app" \
  "Limpia cache de Mi App"

# 2. Implementar la función de limpieza
clean_mi_app() {
  log_info "Limpiando cache de Mi App"

  local cache_dir="$HOME/.cache/mi_app"
  [[ -d "$cache_dir" ]] || { log_skip "Cache de mi_app no encontrada"; return 0; }

  local size
  size=$(du -sb "$cache_dir" | awk '{print $1}')
  run_cmd rm -rf "$cache_dir"
  TOTAL_FREED=$((${TOTAL_FREED:-0} + size))
  log_clean "mi_app cache liberado: $(human_diff "$size")"
}
```

---

## API disponible en tus plugins

| Función | Descripción |
|---|---|
| `register_module NAME GUARD FUNC DESC` | Registrar módulo en el engine |
| `app_installed "binario"` | Verifica si una app está en el sistema |
| `is_process_running "proceso"` | Verifica si un proceso está activo |
| `is_protected "ruta"` | Verifica si una ruta está protegida |
| `run_cmd cmd...` | Ejecuta (o simula en dry-run) un comando |
| `log_info`, `log_warn`, `log_clean`, `log_skip`, `log_error` | Logging estructurado |
| `human_diff BYTES` | Convierte bytes a formato legible (ej: 421MiB) |
| `TOTAL_FREED` | Variable global de acumulación de espacio liberado |

---

## Parámetro GUARD

El `GUARD` en `register_module` es el nombre de un binario o directorio que SysClean
verificará antes de ejecutar tu módulo. Si no existe en el sistema, el módulo se
saltará automáticamente con un mensaje `[SKIP]`.

- `"discord"` → el módulo solo corre si `discord` está instalado
- `""` → el módulo **siempre** se ejecuta (sin guard)
- `"~/.config/mi_app"` → el módulo corre si ese directorio existe

---

## Encontrar candidatos

```bash
cleanup --discover
```

Este comando escanea `~/.cache` y lista directorios grandes sin módulo asignado.

---

## Verificar que tu plugin fue cargado

```bash
cleanup --list-modules
```
