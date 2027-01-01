#!/bin/sh
# Todas las pruebas: piezas y recorrido completo con pulsaciones. Devuelve error si algo falla.
cd "$(dirname "$0")/.."
timeout 300 godot --headless --path . res://tests/pruebas.tscn > /tmp/pruebas.txt 2>&1 & A=$!
timeout 150 godot --headless --path . --fixed-fps 60 res://tests/recorrido.tscn > /tmp/recorrido.txt 2>&1 & B=$!
timeout 60 godot --headless --path . --fixed-fps 60 --quit-after 90 > /tmp/arranque.txt 2>&1 & C=$!      # el juego tal como lo abre el jugador
timeout 90 godot --headless --path . res://tests/gente.tscn -- 1 > /tmp/gente1.txt 2>&1 & D=$!
timeout 90 godot --headless --path . res://tests/gente.tscn -- 2 > /tmp/gente2.txt 2>&1 & E=$!
timeout 90 godot --headless --path . res://tests/conversaciones.tscn > /tmp/conversaciones.txt 2>&1 & G=$!
timeout 150 godot --headless --path . --fixed-fps 60 res://tests/recorrido_cosas.tscn > /tmp/recorrido_cosas.txt 2>&1 & H=$!
timeout 170 godot --headless --path . --fixed-fps 60 res://tests/recorrido_barrios.tscn -- manzana > /tmp/recorrido_barrios.txt 2>&1 & I=$!
timeout 120 godot --headless --path . res://tests/choques.tscn > /tmp/choques.txt 2>&1 & K=$!      # se choca con lo que se ve, y solo con eso
wait $K; k=$?; wait $I; i=$?; wait $H; h=$?; wait $G; g=$?; wait $D; d=$?; wait $E; e=$?
wait $C; wait $A; a=$?; wait $B; b=$?
cat /tmp/pruebas.txt /tmp/conversaciones.txt /tmp/gente1.txt /tmp/gente2.txt /tmp/recorrido.txt /tmp/recorrido_cosas.txt /tmp/recorrido_barrios.txt /tmp/choques.txt /tmp/arranque.txt | grep -vE '^$|^Godot|ObjectDB|object.cpp'
[ $a = 0 ] && [ $b = 0 ] && [ $d = 0 ] && [ $e = 0 ] && [ $g = 0 ] && [ $h = 0 ] && [ $i = 0 ] && [ $k = 0 ] && ! grep -q 'SCRIPT ERROR' /tmp/conversaciones.txt /tmp/gente1.txt /tmp/gente2.txt /tmp/pruebas.txt /tmp/recorrido.txt /tmp/recorrido_cosas.txt /tmp/recorrido_barrios.txt && ! grep -qE 'SCRIPT ERROR|push_error' /tmp/arranque.txt && echo "TODO BIEN"
