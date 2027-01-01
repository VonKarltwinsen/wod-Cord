# Mundo de Tinieblas: Córdoba
RPG de mundo vivo en pixel art (Godot 4.7.2, GDScript). Dueño: carlos, que no programa: háblale en español llano. Uso privado. Todo en castellano, código incluido.

## Antes de tocar nada
- Motor fijado en Godot 4.7.2. Resolución 320x180, casillas de 16, personajes de 16x32.
- Lee `docs/TECHNICAL_ARCHITECTURE.md` y `docs/DECISIONS.md`. El plan vive en el documento enlazado en `docs/ROADMAP.md`.
- Pruebas: `tests/probar.sh` (5 s). Capturas: `tests/capturas.sh /tmp/cap salon rellano` (mira la lista en `tests/capturas.gd`). En la calle: `manzana:x:y:fecha:hora.min`; en primera persona: `3d:manzana:x:y:grados:fecha:hora.min`; mapa entero: `plano:manzana:fecha:hora.min`. Coste: `tests/medir.tscn`.
- Tras añadir o regenerar imágenes, sonidos o scripts con `class_name`: `godot --headless --import`.

## Reglas
- La base (`core`, `systems`, `rules`, `ui`) no nombra criaturas: van en `splats/<id>/`. Una prueba lo vigila.
- El contenido son fichas JSON en `content/` y `maps/`, sin código. Verbos permitidos: `CONDICIONES` y `EFECTOS` en `systems/dialogos/narrativa.gd`.
- Los mapas de la manzana y del portal y los paseantes se generan (`tools/manzana.py`, `portal.py`, `paseantes.py`): cambia el programa, no el JSON.
- Los dibujos y sonidos se generan con `tools/arte.py` , `tools/sonidos.py` y `tools/musica.py`. No edites los PNG/WAV a mano: se sobrescriben.
- Guardado: si cambia el formato, sube `VERSION`, añade un conversor en `core/guardado.gd` y deja una partida de muestra en `tests/partidas/`.
- Nada que crezca sin límite en `Partida.mundo`: lo calculable (rutinas, sol, clima, necesidades) se calcula, no se guarda.
- Las fuentes se precargan (`preload`); cargarlas dentro de `_draw` pinta bloques.
- No uses los nombres reales de vecinos que dio carlos; los del juego son inventados y provisionales.
