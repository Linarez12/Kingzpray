---
name: sumi-exportar
description: Generar el APK, la versión web o la de PC de SUMI y revisar que el resultado funcione.
---
# Exportar

Hacen falta las plantillas de Godot 4.5.1. Para Android, además, Java 17+, build-tools 35 y un keystore de debug configurado en los ajustes del editor.

- Android: `godot --headless --path . --export-debug Android build/sumi.apk`
- Web: `mkdir -p build/web && godot --headless --path . --export-release Web build/web/index.html`, luego `scripts/web_gz.sh`
- Linux: `godot --headless --path . --export-release Linux build/sumi.x86_64`

En GitHub, el workflow `Compilar SUMI` hace APK y web solo; se bajan desde la pestaña Actions.

Los JSON y `.bin` de `data/` solo entran por `include_filter`. Si agregas otra extensión, súmala ahí. El APK firmado con llave de debug sirve para probar; para Play Store crea tu propia llave y no la subas al repo.
