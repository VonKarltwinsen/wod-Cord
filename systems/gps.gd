class_name Gps
extends RefCounted
## Dónde está el personaje en el plano de la ciudad y por dónde se va a su destino. El destino viaja con el personaje.
const METROS := 0.8              # cada casilla
const LLEGA := 4.0               # casillas
var plano := "":                 # el mapa que tiene plano para el móvil; se busca al usarlo, con las fichas ya leídas
	get:
		if plano == "": for id in Catalogo.todas("mapa"): if Catalogo.ficha("mapa", id).has("lugares"): plano = id
		return plano
var ruta: Array[Vector2i] = []
var _i := 0                      # por qué punto de la ruta va
var _t := 0.0

func datos() -> MapaDatos: return MapaDatos.de(plano)

func destino() -> Array: return Partida.personaje.get("destino", [])

func aqui() -> Vector2i:
	## En la calle, tu casilla; dentro de un edificio, el sitio que le corresponde en el plano.
	var p := Partida.personaje; var f: Dictionary = Catalogo.ficha("mapa", p.lugar); var c := Vector2i.ZERO
	if Juego.i.jugador: c = Juego.i.jugador.actor.casilla
	if p.lugar == plano: return c
	if f.has("mirador") and f.mirador.mapa == plano: return Vector2i(int(f.mirador.x), int(f.mirador.y)) + c
	var e: Array = Catalogo.ficha("mapa", plano).entradas.portal; return Vector2i(int(e[0]), int(e[1]))

func poner(c: Vector2i, nombre: String) -> bool:
	## Marca un destino. Falso si no se puede llegar andando.
	var d := _suelo(c)
	if d.x == 99999: return false
	Partida.personaje.destino = [d.x, d.y, nombre]; calcular()
	if ruta.size() < 2: quitar(); return false
	Partida.personaje.destino = [ruta[-1].x, ruta[-1].y, nombre]; return true      # si el sitio exacto queda encerrado, lo más cerca que se pueda

func quitar() -> void: Partida.personaje.erase("destino"); ruta.clear()

func _suelo(c: Vector2i) -> Vector2i:
	var m := datos()
	for r in 9:
		for y in range(-r, r + 1): for x in range(-r, r + 1):
			if maxi(absi(x), absi(y)) == r and m.pisable(c + Vector2i(x, y)): return c + Vector2i(x, y)
	return Vector2i(99999, 0)

func calcular() -> void:
	ruta.clear(); _i = 0; var d := destino()
	if d.is_empty(): return
	var de := _suelo(aqui())
	if Partida.personaje.lugar != plano: var e: Array = datos().ficha.entradas.portal; de = Vector2i(int(e[0]), int(e[1]))
	if de.x != 99999: ruta = datos().camino(de, Vector2i(int(d[0]), int(d[1])), true)

func falta() -> Array[Vector2i]: return ruta.slice(_i)

func metros() -> int:
	var t := 0.0
	for k in range(_i, ruta.size() - 1): t += Vector2(ruta[k]).distance_to(ruta[k + 1])
	return roundi(t * METROS / 5.0) * 5

func atender(d: float) -> bool:
	## De vez en cuando mira por dónde vas; si te has salido del camino, busca otro. Verdadero al llegar.
	_t -= d
	if destino().is_empty() or _t > 0: return false
	_t = 0.25
	if Partida.personaje.lugar != plano:
		if ruta.is_empty(): calcular()
		return false
	var c := aqui(); var mejor := 1e9
	for k in range(maxi(0, _i - 12), mini(ruta.size(), _i + 40)):
		var q := Vector2(ruta[k]).distance_squared_to(c)
		if q < mejor: mejor = q; _i = k
	if mejor > 100.0: calcular()
	if c.distance_to(Vector2i(int(destino()[0]), int(destino()[1]))) < LLEGA: quitar(); return true
	return false
