extends Node
## ¿Chocas con lo que ves? Compara, mapa a mapa, las casillas que no se pueden pisar con el cuerpo de las cosas en tres dimensiones.
## Dos fallos posibles: un choque invisible (casilla cerrada sin nada en ella) y un objeto que se atraviesa (cuerpo en casilla abierta).
## Uso: tests/choques.tscn -- [mapa…]     Sin mapas, todos.
const N := 4                     # trozos por lado de casilla
const BAJO := 0.30; const ROZA := 0.04; const ALTO := 1.55      # lo que estorba a una persona: ni bordillos ni ramas
var mal := 0

static func huella(v: PackedVector3Array, bajo := BAJO) -> Dictionary:
	## Trozos de casilla que pisa un cuerpo a la altura de una persona.
	var r := {}
	for i in range(0, v.size(), 3):
		var a := v[i]; var b := v[i + 1]; var c := v[i + 2]
		if maxf(a.y, maxf(b.y, c.y)) < bajo or minf(a.y, minf(b.y, c.y)) > ALTO: continue
		var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) * N * 1.5), 1, 60)
		for s in n + 1: for t in n + 1 - s:
			var p := a + (b - a) * (float(s) / n) + (c - a) * (float(t) / n)
			if p.y >= bajo and p.y <= ALTO: r[Vector2i(floori(p.x * N), floori(p.z * N))] = true
	return r

const VALE := 0.45               # lo que puede sobresalir un cuerpo de lo que cierra, en casillas: menos de medio paso
const BAJITO := ["botellas"]      # se pasa por encima
var _obra := [{}, {}]            # lo mismo, de la obra del portal, en casillas del mapa
var _cuerpos := {}               # clase de objeto -> [huella que estorba, huella de todo], respecto a su casilla

func _cuerpo(k3: Constructor3D, o: Dictionary) -> Array:
	var k := "%s|%s|%s|%s|%s|%s" % [o.t, o.get("dx", 0), o.get("dy", 0), o.get("capa", ""), o.get("espejo", false), o.get("hacia", "")]
	if not _cuerpos.has(k):
		var a := {}; var b := {}; var de := Vector2i(int(o.x), int(o.y)) * N
		var l := k3.objetos([o], -1)
		if o in l[-1]: b[de] = true      # los dibujos planos también se ven
		for w in l:
			if w is Array and w.size() == Mesh.ARRAY_MAX and w[Mesh.ARRAY_VERTEX] is PackedVector3Array: a.merge(huella(w[Mesh.ARRAY_VERTEX])); b.merge(huella(w[Mesh.ARRAY_VERTEX], ROZA))
		for c: Vector2i in _obra[0]: a.erase(c)      # la obra del portal sale en cada llamada: no es de este objeto
		for c: Vector2i in _obra[1]: b.erase(c)
		_cuerpos[k] = [a.keys().map(func(c: Vector2i) -> Vector2i: return c - de), b.keys().map(func(c: Vector2i) -> Vector2i: return c - de)]
	return _cuerpos[k]

static func _casilla(c: Vector2i) -> Vector2i: return Vector2i(floori(float(c.x) / N), floori(float(c.y) / N))

func _fondo(m: MapaDatos, c: Vector2i) -> float:
	## Cuánto se mete ese punto en lo que se pisa: a qué distancia queda lo cerrado más cercano.
	var z := _casilla(c); if not m.region.has_point(z) or not m.pisable(z): return 0.0
	var p := (Vector2(c) + Vector2(0.5, 0.5)) / N; var libre := 1.5
	for y in range(-1, 2): for x in range(-1, 2): var v := z + Vector2i(x, y); if not m.pisable(v): libre = minf(libre, p.distance_to(p.clamp(Vector2(v), Vector2(v) + Vector2.ONE)))
	return libre

func _ready() -> void:
	var ids: Array = Array(OS.get_cmdline_user_args()); if ids.is_empty(): ids = Catalogo.todas("mapa").keys() + Ciudad.zonas().map(func(z: Ciudad.Zona) -> String: return z.mapa).filter(func(m: String) -> bool: return m != "" and not Catalogo.todas("mapa").has(m))
	var peor := {}; var n := 0
	for id: String in ids:
		var m := MapaDatos.de(id); var k3 := Constructor3D.new(m); var hay := {}
		_obra = [{}, {}]
		if m.ficha.has("obra"):                          # los muretes y el hueco de la escalera, que no son de ningún objeto
			var hondo := 0.0; var donde := Vector2i.ZERO
			for w in k3.objetos([], -1): if w is Array and w.size() == Mesh.ARRAY_MAX and w[Mesh.ARRAY_VERTEX] is PackedVector3Array: _obra[0].merge(huella(w[Mesh.ARRAY_VERTEX])); _obra[1].merge(huella(w[Mesh.ARRAY_VERTEX], ROZA))
			for c: Vector2i in _obra[1]: hay[_casilla(c)] = true
			for c: Vector2i in _obra[0]: var f := _fondo(m, c); if f > hondo: hondo = f; donde = _casilla(c)
			if hondo > VALE: _nota(peor, "se atraviesa: la obra", id, donde, hondo)
		for o: Dictionary in m.ficha.objetos:
			if o.get("capa", "") in ["techo", "encima"] or o.has("si"): continue
			var q := _cuerpo(k3, o); var de := Vector2i(int(o.x), int(o.y)) * N; for c: Vector2i in q[1]: hay[_casilla(c + de)] = true
		for o: Dictionary in m.ficha.objetos:
			if o.get("capa", "") in ["techo", "encima", "pared"] or o.has("si"): continue
			n += 1; var s: Array = o.get("solido", []); var de := Vector2i(int(o.x), int(o.y)) * N; var hondo := 0.0; var donde := Vector2i.ZERO
			for c: Vector2i in _cuerpo(k3, o)[0]:
				var f := _fondo(m, c + de); if f > hondo: hondo = f; donde = _casilla(c + de)
			if hondo > VALE and o.t not in BAJITO: _nota(peor, "se atraviesa: %s %s" % [o.t, s], id, donde, hondo)
			if s:
				var caja := Rect2i(de / N, Vector2i.ONE); for c: Vector2i in _cuerpo(k3, o)[1]: caja = caja.expand(_casilla(c + de)).expand(_casilla(c + de) + Vector2i.ONE)      # lo de dentro de algo hueco no es un choque invisible
				for y in int(s[1]): for x in int(s[0]):
					var z := Vector2i(int(o.x) + x, int(o.y) - y)
					if not hay.has(z) and m.es_suelo(z) and not m.ficha.leyenda[m.letra(z)].get("solido", false) and not caja.has_point(z): _nota(peor, "choque invisible: %s %s" % [o.t, s], id, z, 1.0)
	var ks := peor.keys(); ks.sort()
	for k in ks: print("%-58s %4d veces, %.2f   p. ej. %s %s" % [k, peor[k][0], peor[k][1], peor[k][2], peor[k][3]])
	print("CHOQUES: %d objetos mirados en %d mapas, %d clases por revisar" % [n, ids.size(), peor.size()]); get_tree().quit(1 if peor.size() else 0)

func _nota(d: Dictionary, k: String, id: String, z: Vector2i, cuanto: float) -> void:
	if not d.has(k): d[k] = [0, 0.0, id, z]
	d[k][0] += 1; if cuanto > d[k][1]: d[k][1] = cuanto; d[k][2] = id; d[k][3] = z
