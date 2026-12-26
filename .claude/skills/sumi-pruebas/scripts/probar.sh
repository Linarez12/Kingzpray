#!/usr/bin/env bash
# probar.sh colisiones [segundos] [semilla] | escena <nombre> | interfaz | importar
set -e; cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"; G=${GODOT:-godot}
export SUMI_SHOTS=${SUMI_SHOTS:-$PWD/build/capturas}; mkdir -p "$SUMI_SHOTS"
V="xvfb-run -a -s '-screen 0 1920x1080x24' $G --path . --rendering-driver opengl3 --audio-driver Dummy"
case "$1" in
 importar) $G --headless --path . --import 2>&1 | grep -E "ERROR|gd:" || echo "sin errores";;
 colisiones) $G --headless --fixed-fps 60 --path . res://main.tscn -- test=stress secs=${2:-120} seed=${3:-1} q=0;;
 escena) eval "$V --resolution 640x480 --fixed-fps 60 res://main.tscn -- test=film sc=$2 q=1";;
 interfaz) eval "$V --resolution 960x540 --fixed-fps 30 res://main.tscn -- test=ui touch=1 q=1";;
 *) sed -n 2p "$0"; exit 2;;
esac
