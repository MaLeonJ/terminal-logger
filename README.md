# terminal-logger

Script en Bash que guarda automáticamente todo lo que hago en la terminal como notas Markdown en mi bóveda de Obsidian.

## Por qué lo hice

`.bash_history` solo guarda los comandos que escribí, pero no lo que respondió la terminal ni los errores que salieron. Yo quería poder abrir una IA después y pedirle que revise mi historial de terminal para recapitular qué estuve haciendo, qué falló o qué cambié en el sistema.

Al dejar cada sesión guardada en texto limpio (`.md`) y enlazada cronológicamente en Obsidian, cualquier agente o IA puede leer las sesiones directo desde la carpeta sin tener que pelearse con basura ANSI ni archivos raros.

## Qué hace

- Al abrir la terminal, graba la sesión con `script(1)` en un temporal en `/tmp` (así no dispara sincronizaciones con cada tecla).
- Al cerrar la terminal, limpia los códigos de color/escape ANSI, corta el log si se pasó de 5 MB (para que una TUI no genere un archivo gigante) y mueve la nota terminada a la carpeta de Obsidian.
- Enlaza cada nota con la sesión anterior y la agrega a una nota índice (`001_Resumen Terminal.md`).
- **Pausa automática para TUIs:** si corro `agy` u `opencode` (o cualquier TUI que configure), el script cierra la grabación actual, abre la TUI fuera de `script(1)` en el mismo directorio y al salir vuelve a grabar en una sesión nueva.

## Cómo usarlo

1. Copia `terminal-logger.sh` donde prefieras (por ejemplo `~/.local/share/terminal-logger/`).
2. Agrega esto al final de tu `~/.bashrc` (ver `examples/bashrc-snippet.sh`):

```bash
export TERMINAL_LOG_DIR="$HOME/Obsidian/Vault/Terminal/Logs"
export TERMINAL_LOG_INDEX="001_Resumen Terminal.md"
export TERMINAL_LOG_MAX_MB=5
export TERMINAL_LOG_TUI_COMMANDS="agy opencode"

source "$HOME/.local/share/terminal-logger/terminal-logger.sh"
```

3. Abre una nueva terminal. Al cerrarla debería aparecer el `.md` en `$TERMINAL_LOG_DIR` (hay un ejemplo en `examples/Terminal_2026-12-10_14-30-00.md`).

## Advertencia con la privacidad

`script(1)` guarda todo lo que sale impreso en pantalla. Si algún comando imprime un token o una contraseña, va a quedar en la nota, así que conviene revisar o borrar esa sesión si pasa.
