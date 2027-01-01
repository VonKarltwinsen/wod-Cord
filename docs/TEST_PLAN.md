# Pruebas
`tests/probar.sh` ejecuta a la vez:
1. `pruebas.gd`: contenido sin referencias rotas, todo alcanzable a pie, calendario y sol, tiradas frente a la probabilidad calculada, agenda, guardado dañado o antiguo, 20.000 vecinos, límites entre capas y 50 años de partida. También que cada paseante llegue a tiempo a su destino.
2. `recorrido.gd`: juega con pulsaciones: crea personaje, habla, guarda, sobrevive con la cadena, muere sin ella y carga. Recorre también escaleras, ascensor, portal, patio, verjas, calle, cocheras y azotea.
3. `gente.gd`, en dos mitades: relaciones, recuerdos, objetivos y rumores; estados imposibles hechos a propósito; mismo resultado guardando a medias; guardado de fondo.
4. `conversaciones.gd`: cada frase y réplica bien escrita, sin nombrar lo sobrenatural; una charla correcta con cada persona de la ciudad; cotilleos solo de cosas ocurridas; historias y mensajes hasta todos sus finales.

Antes de una entrega, además, lo que tarda más:
- Una partida larga con todos los barrios conocidos (unos 6 minutos cada 100 días): `godot --headless --path . res://tests/larga.tscn -- 200 1` (días, semilla). La partida y la memoria tienen que dejar de crecer.
- Un mono con el mando: `godot --headless --path . --fixed-fps 60 res://tests/mono.tscn -- /tmp/mono 12 1` (minutos, semilla). Ni bloqueos, ni paredes, ni estados imposibles.

Medir con más gente y más tiempo: `godot --headless --path . res://tests/gente.tscn -- medir 20000 180`.
- `revision.tscn`: fallos que hubo y no deben volver, sobre todo de partidas largas y guardado. Una parte: `revision.tscn -- cabecera`. La lista, en `tests/revision.gd`.

Lo que no se puede comprobar aquí: rendimiento en un Windows o una Steam Deck reales, y cómo suenan los sonidos.
