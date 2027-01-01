class_name Trafico
extends Node
## Coches que pasan. Solo existen mientras miras la calle; frenan si hay alguien delante.
## Ficha: {"rutas": [[[x, y], [x, y]...]...], "coches": [...], "cada": segundos de media en hora punta}. Las rutas van por el centro del carril.
const ANCHO := 30.0
var mapa: MapaVista
var _coches: Array = []          # {n, t, ruta, tramo, p (centro), dir, v, largo, faro, pito, parado}
var _falta := 2.0
var _az := RandomNumberGenerator.new()

func _init(m: MapaVista) -> void:
	mapa = m

static func movimiento(h: float) -> float:
	## Cuánto tráfico hay a cada hora (1 = hora punta)
	return 0.08 if h < 6 else (1.0 if h < 10 else (0.6 if h < 17 else (0.9 if h < 21 else 0.3)))

func _hueco(k: Dictionary, delante := 0.0) -> Rect2:
	## Lo que ocupa un coche en el suelo o, con «delante», lo que va a ocupar.
	var s := Vector2(k.largo, ANCHO) if k.hor else Vector2(ANCHO, k.largo); var r := Rect2(k.p - s / 2, s)
	if delante == 0.0: return r
	var m: Vector2 = k.p + k.dir * (k.largo + delante) / 2; var q := Vector2(delante, ANCHO - 6) if k.hor else Vector2(ANCHO - 6, delante)
	return Rect2(m - q / 2, q)

func ocupa(c: Vector2i) -> bool:
	for k in _coches: if _hueco(k).intersects(Rect2(c * 16, Vector2(16, 16))): return true
	return false

func _process(d: float) -> void:
	if not Tiempo.corre: return
	var f: Dictionary = mapa.datos.ficha.trafico
	_falta -= d
	if _falta <= 0:
		_falta = f.cada * _az.randf_range(0.5, 1.6) / movimiento(Tiempo.hora())
		for _i in 8: if _entra(f.rutas[_az.randi() % f.rutas.size()], f.coches[_az.randi() % f.coches.size()]): break
	for k in _coches.duplicate():
		var ve := _hueco(k, 46.0); var v := 74.0; var gente := false
		for a in [mapa.jugador] + mapa.vecinos.values():
			if a and ve.grow(4).has_point(a.position + Vector2(8, 10)): v = 0; gente = true; break
		if k.parado < 5.0: for otro in _coches: if otro != k and ve.intersects(_hueco(otro)): v = 0; break      # si llevan mucho cediéndose el paso, alguien se decide
		k.parado = k.parado + d if v == 0 and not gente else maxf(k.parado - d * 2, 0)
		if gente and k.v > 20 and not k.pito: k.pito = true; Sonido.suena("claxon", -16 - _lejos(k.p), _az.randf_range(0.9, 1.1))
		k.v = move_toward(k.v, v, d * (220 if v == 0 else 60))
		var meta := Vector2(k.ruta[k.tramo + 1][0], k.ruta[k.tramo + 1][1]) * 16; var paso: float = k.v * d
		if k.p.distance_to(meta) <= paso + 0.01:
			k.p = meta; k.tramo += 1
			if k.tramo >= k.ruta.size() - 1: k.n.queue_free(); _coches.erase(k); continue
			_orienta(k)
		else: k.p += k.dir * paso
		if _a_desmano(k.p) > mapa.alcance + 10: k.n.queue_free(); _coches.erase(k); continue
		k.n.position = Vector2(k.p.x, k.p.y + (11 if k.hor else k.largo / 2)).round()
		k.faro.visible = Tiempo.es_de_noche() or Tiempo.llueve(); k.luz.enabled = k.faro.visible and _a_desmano(k.p) < 40

func _lejos(p: Vector2) -> float: return minf(p.distance_to(mapa.jugador.position) / 40.0, 30) if mapa.jugador else 30.0

func _a_desmano(p: Vector2) -> float: var r := (p / 16.0 - Vector2(mapa.foco)).abs(); return maxf(r.x, r.y)

func _orienta(k: Dictionary) -> void:
	var a: Array = k.ruta[k.tramo]; var b: Array = k.ruta[k.tramo + 1]; k.dir = (Vector2(b[0], b[1]) * 16 - k.p).normalized(); k.hor = absf(k.dir.x) >= absf(k.dir.y)
	if k.dir == Vector2.ZERO: k.dir = Vector2(b[0] - a[0], b[1] - a[1]).normalized()
	var cara := Vector2(signf(k.dir.x), 0) if k.hor else Vector2(0, signf(k.dir.y))
	var s: Sprite2D = k.n; s.texture = MapaVista.pieza(k.t + ("_n" if cara.y < 0 else ("_s" if cara.y > 0 else ""))); s.flip_h = cara.x < 0
	var t := s.texture.get_size(); s.offset = Vector2(-t.x / 2, -t.y).floor(); var h: Sprite2D = k.faro
	h.texture = MapaVista.pieza("faros" if k.hor else "faros_v"); h.flip_h = cara.x < 0; h.flip_v = cara.y < 0
	h.position = Vector2(t.x / 2 - 2 if cara.x > 0 else -t.x / 2 - 38, -22) if k.hor else Vector2(-15, 0 if cara.y > 0 else -t.y - 34)
	if k.has("luz"): k.luz.rotation = cara.angle(); k.luz.position = Vector2(cara.x * (t.x / 2 - 6), -6) if k.hor else Vector2(0, 0 if cara.y > 0 else -t.y)

func _entra(ruta: Array, t: String) -> bool:
	## El coche aparece donde su recorrido entra en lo que se alcanza a ver, no en la otra punta del barrio.
	var w := MapaVista.pieza(t).get_size().x; var tramo := -1; var p := Vector2(ruta[0][0], ruta[0][1]) * 16
	if _a_desmano(p) <= mapa.alcance: tramo = 0
	for i in ruta.size() - 1:
		if tramo >= 0: break
		var a := Vector2(ruta[i][0], ruta[i][1]) * 16; var b := Vector2(ruta[i + 1][0], ruta[i + 1][1]) * 16; var n := ceili(a.distance_to(b) / 64.0)
		for q in range(1, n + 1): if _a_desmano(a.lerp(b, float(q) / n)) <= mapa.alcance: p = a.lerp(b, float(q) / n); tramo = i; break
	if tramo < 0 or tramo >= ruta.size() - 1: return false
	var k := {"t": t, "ruta": ruta, "tramo": tramo, "p": p, "v": 74.0, "largo": w, "pito": false, "parado": 0.0, "hor": true}
	for otro in _coches: if otro.p.distance_to(k.p) < 130: return false
	var s := Sprite2D.new(); s.centered = false; k.n = s
	var h := Sprite2D.new(); h.centered = false; k.faro = h
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; h.material = m; s.add_child(h)
	var li := PointLight2D.new(); li.texture = MapaVista._cono(); li.texture_scale = 2.6; li.color = Color("#ffeec0"); li.energy = 0.8; li.range_z_min = -6; li.range_z_max = 10; s.add_child(li); k.luz = li
	_orienta(k); s.position = k.p; mapa.orden.add_child(s); _coches.append(k)
	Sonido.suena("motor", -26 - _lejos(k.p), _az.randf_range(0.85, 1.1))
	return true
