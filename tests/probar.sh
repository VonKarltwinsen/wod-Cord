#!/bin/sh
# Todas las pruebas: piezas y recorrido completo con pulsaciones. Devuelve error si algo falla.
cd "$(dirname "$0")/.."
python3 tests/trampas.py || exit 1      # «else» que GDScript cuelga del «if» que no es
timeout 300 godot --headless --path . res://tests/pruebas.tscn > /tmp/pruebas.txt 2>&1 & A=$!
timeout 150 godot --headless --path . --fixed-fps 60 res://tests/recorrido.tscn > /tmp/recorrido.txt 2>&1 & B=$!
timeout 60 godot --headless --path . --fixed-fps 60 --quit-after 90 > /tmp/arranque.txt 2>&1 & C=$!      # el juego tal como lo abre el jugador
timeout 90 godot --headless --path . res://tests/gente.tscn -- 1 > /tmp/gente1.txt 2>&1 & D=$!
timeout 90 godot --headless --path . res://tests/gente.tscn -- 2 > /tmp/gente2.txt 2>&1 & E=$!
timeout 170 godot --headless --path . res://tests/conversaciones.tscn > /tmp/conversaciones.txt 2>&1 & G=$!
timeout 150 godot --headless --path . --fixed-fps 60 res://tests/recorrido_cosas.tscn > /tmp/recorrido_cosas.txt 2>&1 & H=$!
timeout 170 godot --headless --path . --fixed-fps 60 res://tests/recorrido_barrios.tscn -- manzana > /tmp/recorrido_barrios.txt 2>&1 & I=$!
timeout 120 godot --headless --path . res://tests/choques.tscn > /tmp/choques.txt 2>&1 & K=$!      # se choca con lo que se ve, y solo con eso
timeout 170 godot --headless --path . --fixed-fps 60 res://tests/recorrido_pelea.tscn -- 8 > /tmp/recorrido_pelea.txt 2>&1 & L=$!      # broncas en la calle, con quien pase por allí
wait $L; l=$?; wait $K; k=$?; wait $I; i=$?; wait $H; h=$?; wait $G; g=$?; wait $D; d=$?; wait $E; e=$?
wait $C; c=$?; wait $A; a=$?; wait $B; b=$?
# la revisión a fondo (tests/revision.gd), en cuatro tandas a la vez cuando lo demás ya ha acabado
n=0; r=0; for t in "rara muertos sin_sitio" "hilos cabecera caducado" "releida paseos juntar" "bolsas barrendero ajustes vuelta navidad"; do n=$((n+1)); timeout 120 godot --headless --path . res://tests/revision.tscn -- $t > /tmp/revision$n.txt 2>&1 & P="$P $!"; done
timeout 120 godot --headless --path . --fixed-fps 60 res://tests/recorrido_rev.tscn > /tmp/revision5.txt 2>&1 & P="$P $!"
# y lo que tapa tu propio cuerpo en primera persona: hay que dibujar, así que solo donde se pueda
if command -v xvfb-run > /dev/null; then timeout 200 xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 res://tests/tapa.tscn > /tmp/tapa.txt 2>&1 & P="$P $!"; else echo "(sin pantalla: no se mira lo que tapa el cuerpo)" > /tmp/tapa.txt; fi
for p in $P; do wait $p || r=1; done
cat /tmp/pruebas.txt /tmp/conversaciones.txt /tmp/gente1.txt /tmp/gente2.txt /tmp/recorrido.txt /tmp/recorrido_cosas.txt /tmp/recorrido_barrios.txt /tmp/recorrido_pelea.txt /tmp/choques.txt /tmp/arranque.txt /tmp/tapa.txt /tmp/revision?.txt | grep -v cpu-note | grep -vE '^$|^Godot|ObjectDB|object.cpp'
[ $c = 0 ] || echo "FALLO: el juego no arranca o no se cierra bien (código $c)"
[ $a = 0 ] && [ $b = 0 ] && [ $c = 0 ] && [ $d = 0 ] && [ $e = 0 ] && [ $g = 0 ] && [ $h = 0 ] && [ $i = 0 ] && [ $k = 0 ] && [ $l = 0 ] && [ $r = 0 ] && ! grep -q 'SCRIPT ERROR' /tmp/conversaciones.txt /tmp/gente1.txt /tmp/gente2.txt /tmp/pruebas.txt /tmp/recorrido.txt /tmp/recorrido_cosas.txt /tmp/recorrido_barrios.txt /tmp/recorrido_pelea.txt /tmp/tapa.txt /tmp/revision?.txt && ! grep -qE 'SCRIPT ERROR|push_error' /tmp/arranque.txt && echo "TODO BIEN"
