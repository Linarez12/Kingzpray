---
name: sumi-rig
description: Cambiar a Kai, sus animaciones, manos, agarres o poses de skate y bici en SUMI. Úsala para agregar movimientos o corregir una pose.
---
# Rig de Kai

- 56 huesos (30 de dedos). `scripts/rig.gd` mezcla clips; las poses finales salen de las funciones `_an_*` de `scripts/player.gd`.
- Orden de cada cuadro: `advance` (clip) → ajustes a `L[...]` y `hip` → `springs` → `fk` → `ik(...)` → `grip(...)` → `_clear()` (saca el cuerpo de las paredes) → `commit`.
- Manos: `hand_q(lado, dirección de dedos, dirección del pulgar)` y luego `grip(lado, preset, peso)`. Presets en `GRIP`. Con `"can"` el índice sube sobre la válvula.
- Un movimiento nuevo de pie necesita: estado o `mv.k`, función `_an_*`, señal `trick`, y una escena en `SC` de `tests/bot.gd`.
- Malla y clips se regeneran con `python3 tools/char.py`, `tools/face.py` y `tools/anims.py`. `anims.py` lee los packs de Quaternius desde `$SUMI_ANIMS/ual1` y `ual2` (hay que bajarlos aparte, son CC0).
- Kai es un personaje original. No lo acerques a personajes con derechos.
