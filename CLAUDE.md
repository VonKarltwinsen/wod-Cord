# Mundo de Tinieblas: Córdoba
RPG de mundo vivo en pixel art (Godot 4.7.2, GDScript). Dueño: carlos, que no programa: háblale en español llano. Uso privado. Todo en castellano, código incluido.

## Antes de tocar nada
- Motor fijado en Godot 4.7.2. Menús a 320x180 y mundo a la escala entera que pida el zoom (`systems/pantalla.gd`), casillas de 16, personajes de 16x32.
- Lee `docs/TECHNICAL_ARCHITECTURE.md` y `docs/DECISIONS.md`. El plan vive en el documento enlazado en `docs/ROADMAP.md`.
- Pruebas: `tests/probar.sh` (1 min; una parte: `pruebas.tscn -- pelea`). Capturas: `tests/capturas.sh /tmp/cap salon rellano` (mira la lista en `tests/capturas.gd`). En la calle: `manzana:x:y:fecha:hora.min`; la gente y lo que hace: `gente:manzana:x:y:fecha:hora.min`; en primera persona: `3d:manzana:x:y:grados:fecha:hora.min`; un trozo grande: `plano:manzana:x:y:ancho:alto:fecha:hora.min`; el móvil: `movil`; reloj, móvil y guía en la mano: `manos`; pantalla de carga: `espera`. Coste: `tests/medir.tscn`. Choques (lo que se ve contra lo que se pisa, todos los mapas): `tests/choques.tscn`, dentro de `probar.sh`. Memoria, antes de cada entrega y en el juego exportado: `tests/memoria.sh` (5 min).
- Tras añadir o regenerar imágenes, sonidos o scripts con `class_name`: `godot --headless --import`.

## Reglas
- Dos objetos `RefCounted` que se apuntan el uno al otro no se borran nunca: uno de los dos, con `weakref`.
- Objetivo de fluidez: Steam Deck (1280x800), todo al máximo, 45 imágenes por segundo como mínimo. La primera persona es la vista principal; desde arriba se tiene que poder jugar entero.
- carlos quiere cero fallos raros: todo sistema nuevo lleva prueba, también de estados imposibles. F8 en el juego guarda un informe (`core/informe.gd`).
- La base (`core`, `systems`, `rules`, `ui`) no nombra criaturas: van en `splats/<id>/`. Una prueba lo vigila.
- El contenido son fichas JSON en `content/` y `maps/`, sin código. Verbos permitidos: `CONDICIONES` y `EFECTOS` en `systems/dialogos/narrativa.gd`.
- Textos: lee `docs/GUIA_DE_VOZ.md` (tono aprobado por carlos). Nada sobrenatural nombrado, ni sexo para el jugador.
- Los barrios, el portal y la gente se generan (`tools/barrio.py [zona]`, que usa `ciudad.py` y `manzana.py`; `portal.py`; `paseantes.py [zona]`): cambia el programa, no el JSON. Tras `barrio.py`: `arte.py`, `paseantes.py` e importar (todo, unos 9 min). Repaso a fondo antes de entregar: `tests/barrios.sh` (6 min).
- En primera persona tu cuerpo no puede tapar: si tocas ropa, poses o sombreador de la gente, pasa `tests/tapa.tscn` (dentro de `probar.sh`; con fotos: `-- carpeta portero`).
- Poniente son veinte mapas encajados (`systems/mapas/ciudad.gd`, «Zonas» en la arquitectura): no des por hecho que la calle es siempre `manzana`. De la gente de otros barrios, `Catalogo.todas("persona")` no sabe nada: usa `Catalogo.gente(mapa)`.
- La gente en 3D sale de `tools/gente3d.py` (piezas de cuerpo y ropa) y `tools/mocap_trozos.py` (movimientos). Muestrario: `tests/muestra3d.tscn` y `tests/gestos3d.tscn`; en la calle y en movimiento: `tests/muestra_calle.tscn`. El aspecto de cada vecino lo decide `viste()` en `paseantes.py`.
- Los dibujos y sonidos se generan con `tools/arte.py` , `tools/objetos.py`, `tools/sonidos.py` y `tools/musica.py`. No edites los PNG/WAV a mano: se sobrescriben.
- Guardado: si cambia el formato, sube `VERSION`, añade un conversor en `core/guardado.gd` y deja una partida de muestra en `tests/partidas/`.
- Relaciones, recuerdos, rumores y objetivos: solo a través de `Vida` (ver «Trato entre personas» en la arquitectura). No los guardes en otro sitio.
- Lo que ocupa un objeto lo dice `cuerpo()` en `tools/ciudad.py`: si cambias un modelo 3D, que case con eso.
- Luces: solo con `Luces`. Todo objeto que se use o se abra lleva su gesto en `content/usos`.
- Cosas: solo se mueven con `Trasiego`/`Equipo`. Inconscientes y muertos: solo con `Cuerpos`. Peleas en la calle: solo con `Pendencia`.
- Nada que crezca sin límite en `Partida.mundo`: lo calculable (rutinas, sol, clima, necesidades) se calcula, no se guarda.
- En 3D, un objeto sin modelo en `systems/vista3d/modelos3d.gd` sale como silueta o cartel: los que se miran de cerca o desde arriba necesitan modelo.
- Las fuentes se precargan (`preload`); cargarlas dentro de `_draw` pinta bloques.
- No uses los nombres reales de vecinos que dio carlos; los del juego son inventados y provisionales. Los negocios de la calle sí llevan su nombre real, sin logotipos ni teléfonos.
