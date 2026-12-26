# SUMI

Juego de graffiti 3D en tercera persona. Kai recorre de noche el barrio Kurenai corriendo, trepando, en patineta o en bici, y pinta los 14 muros con lata, marcador o chorreador. Godot 4.5.1, para Android, PC y navegador.

## Jugar

| | Teléfono | Teclado | Mando |
|---|---|---|---|
| Mover | palanca izquierda | WASD | stick izquierdo |
| Cámara | deslizar a la derecha | mouse | stick derecho |
| Saltar, trepar | flecha arriba | Espacio | A |
| Deslizar, frenar | flecha abajo | Ctrl | B |
| Truco (en el aire, con patineta) | flecha circular | F | X |
| Pintar, sentarse | botón rosa | E | Y |
| Patineta / bici | botones de la derecha | 1 / 2 | |
| Blackbook / mapa | arriba a la derecha | B / M | |

Al pintar: un dedo pinta y dos mueven la vista. Con teclado, X cambia el cap, T la herramienta, R agita, Z deshace y G proyecta tu sketch.

## Estructura

- `scripts/` el juego: `main` (cámara, sonido, progreso), `player` (movimiento), `rig` (huesos e IK), `paint`, `ui`, `world`
- `shaders/` cel, tinta, neón y calle mojada
- `tools/` generadores en Python de Kai, el barrio, texturas y sonido
- `tests/bot.gd` jugador automático
- `.claude/skills/` guías para Claude Code

Créditos y licencias en `CREDITS.md`.

> Los APK de Actions usan una llave de prueba nueva cada vez: desinstala el anterior antes de instalar otro.
