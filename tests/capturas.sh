#!/bin/sh
# tests/capturas.sh destino [nombres...]
cd "$(dirname "$0")/.." && timeout 110 xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --fixed-fps 60 --rendering-driver opengl3 --audio-driver Dummy --resolution ${TAM:-960x540} res://tests/capturas.tscn -- "$@" 2>&1 | grep -vE '^$|V-Sync|set_use_vsync|^OpenGL|^Godot|sandbox'
