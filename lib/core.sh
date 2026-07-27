#!/usr/bin/env bash
# SysClean — Core Library (lib/core.sh)

# Guard: idempotent sourcing (readonly variables safe to re-source)
if [[ -v _SYSCLEAN_CORE_LOADED ]]; then return 0; fi
readonly _SYSCLEAN_CORE_LOADED=1

if [[ -t 1 ]] && [[ "${NO_COLOR:-0}" -eq 0 ]]; then
  readonly RED='\033[0;31m'
  readonly GREEN='\033[0;32m'
  readonly YELLOW='\033[1;33m'
  readonly CYAN='\033[0;36m'
  readonly BOLD='\033[1m'
  readonly RESET='\033[0m'
else
  readonly RED=''
  readonly GREEN=''
  readonly YELLOW=''
  readonly CYAN=''
  readonly BOLD=''
  readonly RESET=''
fi

_write_log() {
  local level="$1"
  local module="$2"
  shift 2
  local msg="$*"
  local timestamp
  timestamp=$(date '+%Y-%m-%d %H:%M:%S')

  local log_entry="[$timestamp] [$level] [$module] $msg"

  if [[ -n "${LOG_FILE:-}" ]]; then
    echo "$log_entry" >> "$LOG_FILE"
  fi

  # SUMMARY level is ALWAYS output to STDOUT regardless of VERBOSE/DRY_RUN
  if [[ "$level" == "SUMMARY" ]] || [[ "${VERBOSE:-0}" -eq 1 ]] || [[ "$level" == "ERROR" ]] || [[ "$level" == "WARN" ]] || [[ "${DRY_RUN:-0}" -eq 1 ]]; then
    case "$level" in
      INFO)    echo -e "${CYAN}[INFO]${RESET} [${module}] $msg" ;;
      WARN)    echo -e "${YELLOW}[WARN]${RESET} [${module}] $msg" ;;
      ERROR)   echo -e "${RED}[ERROR]${RESET} [${module}] $msg" ;;
      CLEAN)   echo -e "${GREEN}[CLEAN]${RESET} [${module}] $msg" ;;
      SUMMARY) echo -e "${GREEN}${BOLD}$msg${RESET}" ;;
      SKIP)    echo -e "${YELLOW}[SKIP]${RESET} [${module}] $msg" ;;
      *)       echo -e "[${level}] [${module}] $msg" ;;
    esac
  fi
}

log_info()    { _write_log "INFO"    "${MODULE:-core}" "$@"; }
log_warn()    { _write_log "WARN"    "${MODULE:-core}" "$@"; }
log_error()   { _write_log "ERROR"   "${MODULE:-core}" "$@"; }
log_clean()   { _write_log "CLEAN"   "${MODULE:-core}" "$@"; }
log_skip()    { _write_log "SKIP"    "${MODULE:-core}" "$@"; }
log_summary() { _write_log "SUMMARY" "${MODULE:-main}" "$@"; }

run_cmd() {
  if [[ "${DRY_RUN:-0}" -eq 1 ]]; then
    _write_log "DRY-RUN" "${MODULE:-core}" "Simulando: $*"
    echo "[DRY-RUN] $*"
  else
    "$@"
  fi
}

bytes_free() {
  df --output=avail -B1 / | tail -n 1 | tr -d ' '
}

human_diff() {
  local bytes="$1"
  if [[ "$bytes" -lt 0 ]]; then
    bytes=0
  fi
  numfmt --to=iec-i --suffix=B "$bytes" 2>/dev/null || echo "${bytes} B"
}
