class_name Gps
extends RefCounted
## Dónde está el personaje en el plano de la ciudad y por dónde se va a su destino. El destino viaja con el personaje: [x, y, nombre, mapa].
## Si está en otro barrio, el camino lleva hasta la raya por la que conviene salir y, al cruzarla, se calcula el resto.
const METROS := 0.8              # cada casilla
const LLEGA := 4.0               # casillas
var plano: String:               # el plano que se enseña: el del barrio en el que se está
	get: return Ciudad.plano(Partida.personaje.get("lugar", "manzana"))
var ruta: Array[Vector2i] = []
var _resto := 0.0                # casillas que quedarán, a ojo, después de cruzar a otro barrio
var _i := 0                      # por qué punto de la ruta va
var _t := 0.0

func datos() -> MapaDatos: return MapaDatos.de(plano)

func destino() -> Array: return Partida.personaje.get("destino", [])

static func mapa_de(d: Array) -> String: return str(d[3]) if d.size() > 3 else "manzana"      # las partidas antiguas solo tenían un barrio

func aqui() -> Vector2i:
	## En la calle, tu casilla; dentro de un edificio, el sitio que le corresponde en el plano.
	var p := Partida.personaje; var f: Dictionary = Catalogo.ficha("mapa", p.lugar); var c := Vector2i.ZERO
	if Juego.i.jugador: c = Juego.i.jugador.actor.casilla
	if p.lugar == plano: return c
	if f.has("mirador") and f.mirador.mapa == plano: return Vector2i(int(f.mirador.x), int(f.mirador.y)) + c
	return _portal()

func _portal() -> Vector2i: var e: Array = datos().ficha.entradas.portal; return Vector2i(int(e[0]), int(e[1]))

func poner(c: Vector2i, nombre: String, mapa := "") -> bool:
	## Marca un destino. Falso si no se puede llegar andando.
	if mapa == "": mapa = plano
	if mapa == plano:
		var z := Ciudad.de_mapa(mapa)
		if z:                                              # un punto del margen es del barrio de al lado
			var o := Ciudad.cambio(mapa, Vector2(c) + Vector2(0.5, 0.5))
			if o: mapa = o[0]; c = Vector2i((o[1] as Vector2).floor())
	if mapa == plano: c = _suelo(c); if c.x == 99999: return false
	Partida.personaje.destino = [c.x, c.y, nombre, mapa]; calcular()
	if ruta.size() < 2: quitar(); return false
	if mapa == plano: Partida.personaje.destino = [ruta[-1].x, ruta[-1].y, nombre, mapa]      # si el sitio exacto queda encerrado, lo más cerca que se pueda
	return true

func quitar() -> void: Partida.personaje.erase("destino"); ruta.clear(); _resto = 0.0

func _suelo(c: Vector2i) -> Vector2i:
	var m := datos()
	for r in 9:
		for y in range(-r, r + 1): for x in range(-r, r + 1):
			if maxi(absi(x), absi(y)) == r and m.pisable(c + Vector2i(x, y)): return c + Vector2i(x, y)
	return Vector2i(99999, 0)

func calcular() -> void:
	ruta.clear(); _i = 0; _resto = 0.0; var d := destino()
	if d.is_empty(): return
	var de := _suelo(aqui()) if Partida.personaje.lugar == plano else _portal()
	if de.x == 99999: return
	var a := Vector2i(int(d[0]), int(d[1])); var mapa := mapa_de(d)
	if mapa != plano:
		var z := Ciudad.de_mapa(plano); var fin := Ciudad.de_mapa(mapa); var sigue := Ciudad.paso_a(plano, mapa) if z and fin else ""
		if sigue == "": return
		var meta := fin.a_mundo(Vector2(a)); var mejor := 1e9
		for s: Array in z.salidas:                          # la salida que menos rodeo da
			if s[0] != sigue: continue
			var p := Vector2(s[1], s[2]); var queda := z.a_mundo(p).distance_to(meta) * 1.2; var t := p.distance_to(de) + queda
			if t < mejor: mejor = t; a = Vector2i(p); _resto = queda
	ruta = datos().camino(de, a, true)

func falta() -> Array[Vector2i]: return ruta.slice(_i)

func meta() -> Vector2:
	## El destino, en casillas del plano que se enseña, aunque caiga en otro barrio.
	var d := destino(); var p := Vector2(d[0], d[1]) + Vector2(0.5, 0.5); var z := Ciudad.de_mapa(mapa_de(d)); var aqui_ := Ciudad.de_mapa(plano)
	return p if z == null or z == aqui_ else aqui_.de_mundo(z.a_mundo(p))

func metros() -> int:
	var t := _resto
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
	if mapa_de(destino()) == plano and c.distance_to(Vector2i(int(destino()[0]), int(destino()[1]))) < LLEGA: quitar(); return true
	return false
