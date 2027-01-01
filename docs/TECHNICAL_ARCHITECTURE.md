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

## Guardado
Dos líneas: cabecera (versión, firma) y datos. Se escribe aparte, se relee y solo entonces sustituye al anterior; quedan tres copias. Al cargar se revisa y repara lo que falte.

## Pendiente a propósito
Simulación resumida de quien no está cerca (encuentros, conflictos entre vecinos), tiendas y objetos con propiedades, generación de interiores por semilla, planos paralelos y combate. La base los admite, pero no están hechos.
