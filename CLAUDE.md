# SUMI: guía para Claude Code

Juego de graffiti en Godot 4.5.1 (renderer Compatibility, GDScript, Jolt). Responde en español, directo.

## Reglas
- Nada se atraviesa. Todo cambio de movimiento o barrio pasa por la skill `sumi-pruebas` y por mirar las capturas.
- Kai y el arte son originales. Sin personajes, logos ni música con derechos.
- Debe correr en teléfono: nada de Forward+, pocas luces por cuadro, pintura en SubViewport solo cuando cambia.
- El 3D se dibuja en `main.view` (SubViewport) y se escala ahí. No uses `scaling_3d_scale`: con este renderer rompe la textura de pantalla y sale negro.

## Trampas de GDScript ya pisadas
- `elif cond: a; if b: c` seguido de `elif`/`else` se pega al `if` interno. Usa varias líneas.
- Un `if x: a; b` en una línea no puede llevar un bloque indentado debajo.
- Un script nuevo con `class_name` necesita `--import` antes de correr.
- Lo transparente lleva `render_priority` mayor que 0 o la tinta lo borra.

## Próximas metas
1. Prueba en teléfonos reales y ajuste de calidad.
2. Letras y stickers editables desde el blackbook.
3. Rivales, crew y misiones nocturnas.
4. Segundo barrio y foto/compartir.
