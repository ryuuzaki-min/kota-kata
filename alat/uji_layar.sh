#!/bin/sh
# alat/uji_layar.sh <folder> <jumlah> <lebar>x<tinggi>
mkdir -p $1; rm -rf ~/.local/share/godot/app_userdata/"Kota Kata"/*
xvfb-run -a -s "-screen 0 1920x2340x24" godot --path "$(dirname "$0")/.." --audio-driver Dummy --resolution $3 -s uji/layar.gd -- $1 $2 2>&1 | grep -v "^$" | grep -vE "^(Godot|OpenGL)" | head -30
