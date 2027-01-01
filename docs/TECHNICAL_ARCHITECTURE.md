# Arquitectura
| Carpeta | Qué hace |
|---|---|
| `core/` | `Avisos` (señales), `Catalogo` (fichas), `Partida` (mundo y personaje), `Tiempo`, `Guardado`, `Ajustes`, `Sonido` |
| `rules/` | Ficha común a jugador y vecinos, tiradas, enchufe `ModuloCriatura` |
| `splats/<id>/` | Lo propio de cada criatura: necesidades, voluntad, límites |
| `systems/` | Director (`juego.gd`), mapas, vecinos, diálogos |
| `content/`, `maps/` | Todo el contenido, en JSON |
| `ui/` | Menús, diálogo, reloj, portada, filtro de estilo |

## Mundo vivo sin gastar máquina
- **Rutinas**: `Poblacion.donde(id, minuto)` es una función de la hora. Nadie consume mientras no se le mira. Cada lugar sabe quién puede pasar por él (`_por_lugar`), así que solo se consulta a esos. Medido: 20.000 vecinos, 0,3 ms por consulta de una calle con 50 personas.
- **Excepciones**: lo que se sale de la rutina (`desviar`, `vivo`) se guarda en `mundo.personas`. Los bloques de rutina admiten `dias` y `si` (condiciones). Así irán los vampiros al Gran Teatro a su hora.
- **Agenda**: sucesos ordenados por minuto. Saltar un año cuesta tanto como los sucesos que contenga.
- **Necesidades**: se calculan desde la última vez que se satisficieron; no hay contadores.
- **Relaciones**: `a>b` entre dos personas cualesquiera, de -100 a 100.

## Mapas
Texto: cada letra es un suelo, `#` es muro y el espacio es vacío. Los muros se levantan solos. `MapaVista.pintar(rect)` pinta por trozos para poder cargar la ciudad por zonas (datos reales en los archivos del proyecto, `datos-cordoba/`). Cada lugar declara `planos` y `barreras` (espíritus y muertos): hoy solo son datos.

### Exteriores
- Los mapas de la manzana y del edificio **se generan**: `tools/manzana.py`, `tools/portal.py` y `tools/paseantes.py` (gente). No se editan sus JSON a mano.
- `exterior: true` activa sol, lluvia y luz de ventanas. `zonas` da nombre a los sitios para las rutinas. `edificios` son fachadas por semilla (`edificios.gd`). `trafico.gd` mueve coches sin guardar nada.
- `pasa: [mapa, entrada]` en un objeto lo convierte en puerta o escalera. `cruza: true` es una puerta con llave dentro del mismo mapa (cancelas): quien la tiene pasa al otro lado; para los demás es un muro.
- `mirador: {mapa, x, y, altura, borde, hueco}`: desde ese mapa se ve otro debajo. x, y: desplazamiento en casillas; altura: en casillas de fachada; borde: fila donde acaba el edificio; hueco: caja del mapa de abajo que no se dibuja en 3D.
- `vecindario` en un mapa exterior: letras [acera, calzada, edificios...] con las que se inventa lo que hay más allá del borde en 3D.

### Pantalla (`systems/pantalla.gd`)
La ventana va a su resolución real. El mundo desde arriba se dibuja en un lienzo pequeño que se amplía un número entero (ahí está el zoom; límites por sitio en `ANCHOS`); la primera persona, a toda resolución; los menús siguen midiendo 320x180 y se amplían aparte. Para pasar un punto del mundo a los menús: `a_interfaz`.

- Rutinas: `de_paso` (cruza de un sitio a otro en el tiempo del bloque), `entra` y `sale`. Una prueba exige que dé tiempo a llegar.
- Movimiento: `Actor.andar/cabe/pies`. El juego se procesa después que los actores, para que la cámara no tiemble.
- Coste medido de la lógica en la calle: 0,3 ms por fotograma con 27 personas a la vista (sin contar el dibujo), en la máquina de pruebas: `tests/medir.tscn`.

### Primera persona (`systems/vista3d/`)
- `MapaVista` sigue funcionando oculta: choques, gente, tráfico y horario son los mismos. `PrimeraPersona` solo dibuja y convierte el mando en direcciones del mapa.
- `Constructor3D` crea las mallas de cada mapa (paredes y suelos, ventanas, objetos) más los carteles. Los modelos hechos a mano (barandillas, árboles, farolas, bancos) están en `modelos3d.gd`; lo que no esté ahí sale con el grosor de `GRUESO`, `CAJA` o `PLANO`, o como cartel.
- Las mallas fijas se calculan en otro hilo al empezar (`_adelantar`) para que el primer cambio de vista no dé tirón.
- `art/objetos3d.png` son los mismos dibujos sin borde negro; lo hace `tools/arte_objetos.py`.
- La luz es una imagen de media casilla por punto, calculada con las mismas lámparas del mapa. Solo se rehace si cambia alguna.
- Los sombreadores trabajan en el color del dibujo, sin convertirlo: el motor no lo recodifica en este modo.

## Guardado
Dos líneas: cabecera (versión, firma) y datos. Se escribe aparte, se relee y solo entonces sustituye al anterior; quedan tres copias. Al cargar se revisa y repara lo que falte.

## Pendiente a propósito
Acciones libres con consecuencias (recuerdos, conocimiento, objetivos; hoy los sucesos de la agenda no llevan datos), simulación resumida de quien no está cerca (encuentros, conflictos entre vecinos), tiendas y objetos con propiedades, generación de interiores por semilla, planos paralelos y combate. La base los admite, pero no están hechos.
