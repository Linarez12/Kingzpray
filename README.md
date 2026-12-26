# SUMI

Juego de graffiti 3D en tercera persona. Kai recorre de noche el barrio Kurenai corriendo, trepando, en patineta o en bici, y le quita el barrio a tres pandillas a punta de pintura. Godot 4.5.1, para Android, PC y navegador.

## Jugar

| | Teléfono | Teclado | Mando |
|---|---|---|---|
| Mover | palanca izquierda | WASD | stick izquierdo |
| Cámara | deslizar a la derecha | mouse | stick derecho |
| Saltar, trepar | flecha arriba | Espacio | A |
| Deslizar, frenar | flecha abajo | Ctrl | B |
| Truco (en el aire, con patineta) | flecha circular | F | X |
| Pintar, firmar, hablar, rociar | botón rosa o rojo | E | Y |
| Manual (patineta) / caballito (bici) | mantener truco | mantener F | mantener X |
| Rueda delantera (bici) | NARIZ | F + Ctrl | X + B |
| Patineta / bici | botones de la derecha | 1 / 2 | |
| Blackbook / mapa | arriba a la derecha | B / M | |

Al pintar: un dedo pinta, dos mueven y acercan. Con teclado, X cambia el cap, T la herramienta, R agita, Z deshace y G proyecta tu sketch.

## La calle

- Cuatro zonas: SANTUARIO (tuya), EL BOWL (Kurogane), YOKOCHO (Kitsune) y AZOTEAS (Dokuhebi).
- Firmas y muros suman dominio. Con 60 % sale el líder; si lo vences, la zona es tuya y ganas una pintura nueva.
- Si firmas en su zona te persiguen. Rocíales la cara, esquiva con salto o deslizada, o piérdelos.
- La guardia sube estrellas si te ve. Si te agarra, pierdes respeto.
- Las pandillas tachan lo que les quitaste: repíntalo.

## Estructura

- `scripts/calle.gd` territorios, pandillas, guardias, encargos; `scripts/npc.gd` la gente
- `scripts/` el juego: `main` (cámara, sonido, progreso), `player` (movimiento), `rig` (huesos e IK), `paint`, `ui`, `world`
- `shaders/` cel, tinta, neón y calle mojada
- `tools/` generadores en Python de Kai, el barrio, texturas y sonido
- `tests/bot.gd` jugador automático
- `.claude/skills/` guías para Claude Code

Créditos y licencias en `CREDITS.md`.

> Los APK de Actions usan una llave de prueba nueva cada vez: desinstala el anterior antes de instalar otro.
