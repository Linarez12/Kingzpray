#!/usr/bin/env bash
# Empaqueta build/web en build/web_gz: 59 MB pasan a 20 MB. Uso: web_gz.sh (después de exportar Web)
set -e; cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"; O=build/web_gz; rm -rf $O; mkdir -p $O
sed 's/const GZ=false/const GZ=true/' build/web/index.html > $O/index.html
gzip -9 -c build/web/index.wasm > $O/game_wasm.bin; gzip -9 -c build/web/index.pck > $O/game_pck.bin
cp build/web/index.js build/web/index*.worklet.js build/web/index.icon.png $O/; cp tex/logo.png $O/logo.png; du -sh $O
