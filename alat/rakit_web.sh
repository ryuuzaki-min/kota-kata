#!/bin/sh
# Merakit versi web ke build/web
set -e
cd "$(dirname "$0")/.."; rm -rf build/web; mkdir -p build/web
godot --headless --import >/dev/null 2>&1 || true
godot --headless --export-release Web build/web/index.html
V=$(grep -oP 'config/version="\K[^"]+' project.godot)
sed "s/@VERSI@/$V/" alat/sw.js > build/web/sw.js
cp aset/ikon_192.png build/web/ikon-192.png; cp aset/ikon.png build/web/ikon-512.png
cat > build/web/manifest.json <<'J'
{"name":"Kota Kata","short_name":"Kota Kata","lang":"id","start_url":"./","scope":"./","display":"standalone","background_color":"#193a41","theme_color":"#1f6f78","icons":[{"src":"ikon-192.png","sizes":"192x192","type":"image/png"},{"src":"ikon-512.png","sizes":"512x512","type":"image/png"}]}
J
test -s build/web/index.pck
