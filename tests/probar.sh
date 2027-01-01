#!/bin/sh
# Todas las pruebas: piezas y recorrido completo con pulsaciones. Devuelve error si algo falla.
cd "$(dirname "$0")/.."
timeout 90 godot --headless --path . res://tests/pruebas.tscn > /tmp/pruebas.txt 2>&1 & A=$!
timeout 150 godot --headless --path . --fixed-fps 60 res://tests/recorrido.tscn > /tmp/recorrido.txt 2>&1 & B=$!
timeout 60 godot --headless --path . --fixed-fps 60 --quit-after 90 > /tmp/arranque.txt 2>&1 & C=$!      # el juego tal como lo abre el jugador
wait $C; wait $A; a=$?; wait $B; b=$?
cat /tmp/pruebas.txt /tmp/recorrido.txt /tmp/arranque.txt | grep -vE '^$|^Godot|ObjectDB|object.cpp'
[ $a = 0 ] && [ $b = 0 ] && ! grep -q 'SCRIPT ERROR' /tmp/pruebas.txt /tmp/recorrido.txt && ! grep -qE 'SCRIPT ERROR|push_error' /tmp/arranque.txt && echo "TODO BIEN"
