# Guarda cada sesión de terminal como nota Markdown en Obsidian.
# Cargar al final de ~/.bashrc con `source`.

case $- in
    *i*) ;;
    *) return 0 2>/dev/null || exit 0 ;;
esac

# Configuración por defecto
: "${TERMINAL_LOG_DIR:=$HOME/Obsidian/Terminal/Logs}"
: "${TERMINAL_LOG_INDEX:=001_Resumen Terminal.md}"
: "${TERMINAL_LOG_MAX_MB:=5}"
: "${TERMINAL_LOG_TUI_COMMANDS:=agy opencode}"

if [ -z "${SCRIPT_LOGGING:-}" ] && [ -t 0 ]; then
    export SCRIPT_LOGGING=1

    SCRIPT_HANDOFF_FILE=$(mktemp /tmp/.terminal_handoff.XXXXXX)
    export SCRIPT_HANDOFF_FILE

    _LOG_DIR="$TERMINAL_LOG_DIR"
    _RESUMEN_FILE="$_LOG_DIR/$TERMINAL_LOG_INDEX"
    _INDEX_TITLE="${TERMINAL_LOG_INDEX%.md}"
    mkdir -p "$_LOG_DIR"

    _HOY=$(date +'%Y-%m-%d')
    _HORA=$(date +'%H-%M-%S')
    _NOMBRE_NOTA="Terminal_${_HOY}_${_HORA}"

    _LOG_ANTERIOR=$(
        ls "$_LOG_DIR"/Terminal_*.md 2>/dev/null \
            | sort \
            | tail -n 1 \
            | xargs -r -n 1 basename 2>/dev/null \
            | sed 's/\.md$//'
    )

    if [ -n "$_LOG_ANTERIOR" ]; then
        _ENLACE_ANTERIOR="[[${_LOG_ANTERIOR}]]"
    else
        _ENLACE_ANTERIOR="Inicio de historial"
    fi

    # Grabamos en /tmp para no disparar sincronizaciones con cada tecla
    _RAW_LOG=$(mktemp /tmp/.terminal_raw.XXXXXX)
    _CLEAN_LOG=$(mktemp /tmp/.terminal_clean.XXXXXX)
    _FINAL_TMP=$(mktemp /tmp/.terminal_final.XXXXXX)
    _LOG_FILE="$_LOG_DIR/${_NOMBRE_NOTA}.md"

    _LIMPIEZA_HECHA=""
    _terminal_logger_al_salir() {
        [ -n "$_LIMPIEZA_HECHA" ] && return
        _LIMPIEZA_HECHA=1

        if [ ! -f "$_RAW_LOG" ]; then
            rm -f "$_CLEAN_LOG" "$_FINAL_TMP" 2>/dev/null
            return
        fi

        # Si el log pesa demasiado, recortamos el medio antes de limpiarlo
        local max_bytes=$((TERMINAL_LOG_MAX_MB * 1024 * 1024))
        local size
        size=$(stat -c%s "$_RAW_LOG" 2>/dev/null || echo 0)
        if [ "$size" -gt "$max_bytes" ]; then
            {
                head -c $((512 * 1024)) "$_RAW_LOG"
                printf '\n\n> ⚠️ [Sesión truncada: %s MB capturados; contenido intermedio descartado al vuelo.]\n\n' \
                    "$((size / 1048576))"
                tail -c $((256 * 1024)) "$_RAW_LOG"
            } > "$_CLEAN_LOG" && mv "$_CLEAN_LOG" "$_RAW_LOG"
        fi

        # Quitar códigos ANSI, escapes y retornos de carro (LC_ALL=C para rangos ASCII)
        LC_ALL=C sed -E \
            -e 's#\x1B\][^\x07\x1B]*(\x07|\x1B\\)##g' \
            -e 's#\x1B[PX^_][^\x1B]*\x1B\\##g' \
            -e 's#\x1B\[[0-9;:<=>?]*[ -/]*[@-~]##g' \
            -e 's#\x1B[@-Z\\-_]##g' \
            -e 's#[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]##g' \
            -e 's#\r##g' \
            "$_RAW_LOG" > "$_CLEAN_LOG"

        {
            cat <<EOF
---
tags: [terminal, log]
fecha: $_HOY
hora: $_HORA
---

# 🖥️ Sesión de Terminal
**Índice:** [[$_INDEX_TITLE]] | **Anterior:** $_ENLACE_ANTERIOR | **Hora:** $_HORA

\`\`\`text
EOF
            cat "$_CLEAN_LOG"
            printf '\n```\n'
        } > "$_FINAL_TMP" && mv "$_FINAL_TMP" "$_LOG_FILE"

        rm -f "$_RAW_LOG" "$_CLEAN_LOG" "$_FINAL_TMP" 2>/dev/null

        if [ -f "$_RESUMEN_FILE" ]; then
            printf -- '- [[%s]]\n' "$_NOMBRE_NOTA" >> "$_RESUMEN_FILE"
        fi
    }

    trap 'exit 130' INT
    trap 'exit 143' TERM
    trap 'exit 129' HUP
    trap '_terminal_logger_al_salir; rm -f "${SCRIPT_HANDOFF_FILE:-}" 2>/dev/null' EXIT

    script -q -c "$SHELL" "$_RAW_LOG"

    _terminal_logger_al_salir

    # Si se pidió abrir una TUI, la corremos fuera de script(1) y retomamos en una sesión nueva
    if [ -s "$SCRIPT_HANDOFF_FILE" ]; then
        _HANDOFF_CMD=$(cat "$SCRIPT_HANDOFF_FILE")
        rm -f "$SCRIPT_HANDOFF_FILE"
        trap - INT TERM HUP EXIT
        eval "$_HANDOFF_CMD"
        unset SCRIPT_LOGGING SCRIPT_HANDOFF_FILE
        exec "$SHELL"
    fi

    rm -f "$SCRIPT_HANDOFF_FILE" 2>/dev/null
    exit
fi

# Cierra la grabación actual y le pasa el comando TUI al shell externo
_run_without_script_log() {
    local cmd="$1"
    shift
    if [ -n "${SCRIPT_LOGGING:-}" ] \
        && [ -n "${SCRIPT_HANDOFF_FILE:-}" ] \
        && [ -t 0 ] \
        && [ -t 1 ] \
        && [ "${BASH_SUBSHELL:-0}" -eq 0 ]; then
        {
            printf 'cd -- %q\n' "$PWD"
            printf 'command %q' "$cmd"
            local arg
            for arg in "$@"; do
                printf ' %q' "$arg"
            done
            printf '\n'
        } > "$SCRIPT_HANDOFF_FILE"
        exit 0
    else
        command "$cmd" "$@"
    fi
}

for _tui_cmd in $TERMINAL_LOG_TUI_COMMANDS; do
    if [[ "$_tui_cmd" =~ ^[a-zA-Z_][a-zA-Z0-9_-]*$ ]]; then
        eval "${_tui_cmd}() { _run_without_script_log '${_tui_cmd}' \"\$@\"; }"
    fi
done
unset _tui_cmd
