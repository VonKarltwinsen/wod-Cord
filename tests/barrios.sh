#!/bin/sh
# Repaso a fondo de todos los barrios, de cuatro en cuatro: fachadas, negocios, rutinas y todos los cruces a los de al lado, en las dos vistas. Uso: tests/barrios.sh [zona...]
cd "$(dirname "$0")/.."; d=$(mktemp -d)
{ [ $# -gt 0 ] && printf '%s\n' "$@" || ls maps/zonas | sed 's/.json//'; } | xargs -P4 -I{} sh -c "timeout 400 godot --headless --path . res://tests/barrios.tscn -- {} > $d/{}.txt 2>&1 || echo MAL >> $d/mal; timeout 400 godot --headless --path . --fixed-fps 60 res://tests/recorrido_barrios.tscn -- {} > $d/{}_cruces.txt 2>&1 || echo MAL >> $d/mal"
grep -hE 'FALLO|  \(|SCRIPT ERROR' "$d"/*.txt; [ ! -e "$d/mal" ] && ! grep -qE 'FALLO|SCRIPT ERROR' "$d"/*.txt && echo "BARRIOS BIEN"
