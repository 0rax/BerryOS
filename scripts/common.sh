#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
GRAY='\033[0;90m'
BOLD='\033[1m'
NC='\033[0m'

log() {
    local color=$1 level=$2
    shift 2

    printf '%b[%s]%b %s\n' "$color" "$level" "$NC" "$*" >&2
}

# Keep logging internals out of the debug trace without disabling it for callers.
section() (
    { set +x; } 2>/dev/null
    printf '%b%s%b%s%b\n' "$GREEN$BOLD" "${LOG_CONTEXT:+[$LOG_CONTEXT] }" "$NC$BOLD" "$*" "$NC" >&2
)

info() (
    { set +x; } 2>/dev/null
    log "$GREEN" INFO "$@"
)

note() (
    { set +x; } 2>/dev/null
    log "$BLUE" NOTE "$@"
)

warn() (
    { set +x; } 2>/dev/null
    log "$YELLOW" WARN "$@"
)

error() {
    { set +x; } 2>/dev/null
    log "$RED" ERRO "${LOG_CONTEXT:+[$LOG_CONTEXT] }$*"
    exit 1
}

if [ "${DEBUG:-0}" = 1 ]; then
    printf -v PS4 '+ %b${0##*/}:${LINENO}:%b ' "$GRAY" "$NC"
    set -x
fi
