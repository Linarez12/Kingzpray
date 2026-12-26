---
name: sumi-pruebas
description: Probar SUMI sin abrir el editor. Úsala después de tocar movimiento, colisiones, barrio, pintura o interfaz, y antes de cada commit.
---
# Pruebas de SUMI

`scripts/probar.sh` necesita Godot 4.5.1 en `$GODOT` (o `godot` en el PATH) y `xvfb` para las capturas.

1. `probar.sh importar` tras crear un script con `class_name`. Debe decir "sin errores".
2. `probar.sh colisiones 120 1` y repite con semillas 2, 3 y 4. Un jugador al azar corre, trepa, patina y anda en bici por todo el barrio mientras se miden 15 puntos del cuerpo. Falla si más de 0.5 % queda dentro de algo o si se cae del mapa. Lo normal es menos de 0.15 %.
3. `probar.sh escena vault` guarda cuadros de un movimiento. Escenas: run vault climb mount wallrun ladder hang slide roll skate grind ramp bike bturn. **Mira las imágenes**, los números no detectan una pose fea.
4. `probar.sh interfaz` recorre título, juego, pintura, blackbook, mapa y pausa.

Si falla, la línea `peor=` dice hueso, posición, estado (`st`) y vehículo. Los estados están en el `enum` de `scripts/player.gd`.
