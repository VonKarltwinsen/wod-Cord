#!/bin/bash
set -o pipefail      # si el juego se cae, se cuelga o se queda sin tiempo, la prueba falla aunque lo escrito hasta ahí esté bien
# El juego exportado de verdad (sin editor), con dibujo de verdad, repitiendo vueltas: la memoria tiene que dejar de subir.
# Uso: tests/memoria.sh [vueltas]   (menos de 16 no valen: la gente de la calle sube y baja por horas)   Resultado en /tmp/memoria.txt
cd "$(dirname "$0")/.."; mkdir -p build/memoria
godot --headless --path . --export-release Memoria > /tmp/memoria-exporta.txt 2>&1 || { cat /tmp/memoria-exporta.txt; exit 1; }
# MALLOC_ARENA_MAX: sin esto, cada hilo se queda con lo que ya ha soltado y no se sabe si lo que sube es del juego
XDG_DATA_HOME=$(mktemp -d) MALLOC_ARENA_MAX=2 MALLOC_TRIM_THRESHOLD_=1000000 timeout ${LIMITE:-540} xvfb-run -a -s "-screen 0 640x360x24" build/memoria/memoria.x86_64 --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -- /tmp/memoria ${1:-16} 2>&1 | grep --line-buffered -v cpu-note > /tmp/memoria.txt; s=$?
grep -E '^vuelta|bien:|FALLO|MEMORIA|SCRIPT ERROR' /tmp/memoria.txt
[ $s = 0 ] || echo "  FALLO: el juego ha salido con el código $s"
[ $s = 0 ] && grep -q 'MEMORIA: 0 fallos' /tmp/memoria.txt && ! grep -q 'SCRIPT ERROR' /tmp/memoria.txt
