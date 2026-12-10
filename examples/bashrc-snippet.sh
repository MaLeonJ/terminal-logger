# Añadir al final de ~/.bashrc (después de exportar tu PATH)

# Carpeta donde se guardarán las notas Markdown de cada sesión
export TERMINAL_LOG_DIR="$HOME/Documentos/Obsidian/Notebook/Terminal/Logs"

# Nombre de la nota índice (opcional; si existe, se agrega cada nueva sesión al final)
export TERMINAL_LOG_INDEX="001_Resumen Terminal.md"

# Límite máximo en MB antes de truncar una sesión muy pesada (opcional, por defecto: 5)
export TERMINAL_LOG_MAX_MB=5

# Comandos TUI que se ejecutarán fuera de script(1) mediante handoff limpio
export TERMINAL_LOG_TUI_COMMANDS="agy opencode"

# Cargar el logger
if [ -f "$HOME/.local/share/terminal-logger/terminal-logger.sh" ]; then
    source "$HOME/.local/share/terminal-logger/terminal-logger.sh"
fi
