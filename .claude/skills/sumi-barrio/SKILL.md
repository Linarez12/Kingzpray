---
name: sumi-barrio
description: Agregar o mover edificios, muros pintables, rampas, rieles, escaleras o asientos en el barrio de SUMI, con su colisión exacta.
---
# Barrio

Todo sale de `tools/city.py` (con `tools/geo.py`). Cada `box`, `tube(solid=True)`, `wedge` o `block` crea malla **y** colisión con las mismas medidas, por eso no se atraviesa nada. Usa `solid=False` solo donde el jugador no llega.

- `spot(origen, normal, ancho, alto, nombre)` crea un muro pintable. Deja 1.2 m libres enfrente.
- `rail(a, b, altura)` crea un riel para grind. Escaleras y asientos van en sus listas de `data/city.json`.
- Alturas pensadas para el parkour: hasta 0.40 m se sube caminando, 0.42 a 1.30 m vault o subida, hasta 2.55 m trepar con salto, más alto con carrera vertical o escalera.
- Después: `python3 tools/city.py`, importar y correr la skill `sumi-pruebas`.
