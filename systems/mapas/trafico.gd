class_name Trafico
extends Node
## Coches que pasan. Solo existen mientras miras la calle; frenan si hay alguien delante.
## Ficha: {"rutas": [[[x, y], [x, y]...]...], "coches": [...], "cada": segundos de media en hora punta}. Las rutas van por el centro del carril.
const ANCHO := 30.0
var mapa: MapaVista
var _coches: Array = []          # {n, t, ruta, tramo, p (centro), dir, v, largo, faro, pito, parado}
var _falta := 2.0
var _az := RandomNumberGenerator.new()

const LUZ := [Color("#5cf08a"), Color("#ffc24a"), Color("#ff4a44")]      # verde, ámbar, rojo
class Lentes extends Node2D:
	## La luz encendida de un semáforo, vista desde arriba.
	var de: Trafico
	var hor := true
	var _c := -1
	func _process(_d: float) -> void: if de.color(hor) != _c: _c = de.color(hor); queue_redraw()
	func _draw() -> void: var y: int = [-47, -53, -58][_c]; draw_rect(Rect2(-2, y - 1, 3, 3), LUZ[_c]); draw_rect(Rect2(-4, y - 3, 7, 7), Color(LUZ[_c], 0.25))

func _init(m: MapaVista) -> void:
	mapa = m; var u := CanvasItemMaterial.new(); u.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for s: Array in semaforos(m.datos): var n := Lentes.new(); n.de = self; n.hor = s[1]; n.material = u; n.position = s[0] + Vector2(-1, 8.5); m.orden.add_child(n)

static func movimiento(h: float) -> float:
	## Cuánto tráfico hay a cada hora (1 = hora punta)
	return 0.08 if h < 6 else (1.0 if h < 10 else (0.6 if h < 17 else (0.9 if h < 21 else 0.3)))

# --- semáforos: no guardan nada, su color sale de la hora del reloj de la partida ---
const CICLO := 36.0              # segundos: verde, ámbar y rojo para un sentido y luego para el otro
static var _regula := {}         # mapa -> [[posición en píxeles, ¿manda sobre los que van de este a oeste?], ...]
static func semaforos(d: MapaDatos) -> Array:
	if not _regula.has(d.id):
		var l := []; var rutas: Array = d.ficha.get("trafico", {}).get("rutas", [])
		for o: Dictionary in d.ficha.objetos:
			if o.t != "semaforo": continue
			var p := Vector2(float(o.x) + 0.5, float(o.y) + 0.5); var mejor := 1e9; var hor := true
			for r: Array in rutas: for i in r.size() - 1:
				var a := Vector2(r[i][0], r[i][1]); var b := Vector2(r[i + 1][0], r[i + 1][1]); var q := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				if q < mejor: mejor = q; hor = absf(b.x - a.x) >= absf(b.y - a.y)
			l.append([p * 16.0, hor])
		_regula[d.id] = l
	return _regula[d.id]

var _reloj := 0.0
func color(hor: bool) -> int:
	## 0 verde, 1 ámbar, 2 rojo. Entre un verde y el otro, los dos están en rojo un momento.
	var t := fposmod(_reloj + (0.0 if hor else CICLO / 2.0), CICLO)
	return 0 if t < 13.0 else 1 if t < 16.0 else 2

func _en_rojo(k: Dictionary) -> bool:
	## Manda el semáforo de su derecha, y solo sobre quien aún no ha llegado: al que le pilla en mitad del cruce, sale.
	for s: Array in semaforos(mapa.datos):
		if s[1] != k.hor: continue
		var q: Vector2 = s[0] - k.p; var delante: float = q.dot(k.dir) - k.largo / 2.0
		if delante > 4.0 and delante < 46.0 and k.dir.cross(q) > -24.0 and k.dir.cross(q) < 140.0 and color(k.hor) > 0: return true
	return false

func _hueco(k: Dictionary, delante := 0.0) -> Rect2:
	## Lo que ocupa un coche en el suelo o, con «delante», lo que va a ocupar.
	var s := Vector2(k.largo, ANCHO) if k.hor else Vector2(ANCHO, k.largo); var r := Rect2(k.p - s / 2, s)
	if delante == 0.0: return r
	var m: Vector2 = k.p + k.dir * (k.largo + delante) / 2; var q := Vector2(delante, ANCHO - 6) if k.hor else Vector2(ANCHO - 6, delante)
	return Rect2(m - q / 2, q)

func ocupa(c: Vector2i) -> bool:
	for k in _coches: if _hueco(k).intersects(Rect2(c * 16, Vector2(16, 16))): return true
	return false

func corta(q: Vector2, antes: Vector2) -> bool:
	## ¿Un coche impide poner los pies en q? Si ya lo tenías encima, alejarte se puede siempre: nadie se queda enganchado.
	for k in _coches:
		var r := _hueco(k).grow_individual(Actor.PIE.x, Actor.PIE.y, Actor.PIE.x, Actor.PIE.y)
		if r.has_point(q) and (not r.has_point(antes) or q.distance_to(k.p) < antes.distance_to(k.p) - 0.001): return true
	return false

func _roza(k: Dictionary) -> bool:
	## El coche te ha alcanzado: si es de lado, te aparta; si te tiene delante o no hay adónde apartarte, falso, y se para.
	var a := mapa.jugador; if a == null or a.lucha: return true
	var q := a.pies(); var r := _hueco(k).grow_individual(Actor.PIE.x, Actor.PIE.y, Actor.PIE.x, Actor.PIE.y)
	if not r.has_point(q): return true
	var lado := Vector2(0, 1) if k.hor else Vector2(1, 0); var g := 1.0 if (q - k.p).dot(lado) >= 0.0 else -1.0
	var falta: float = (r.size.y if k.hor else r.size.x) / 2.0 - absf((q - k.p).dot(lado)) + 0.6
	return (q - k.p).dot(k.dir) < k.largo / 2.0 - 2.0 and a.aparta(lado * g * falta)

func _process(d: float) -> void:
	if not Tiempo.corre: return
	var f: Dictionary = mapa.datos.ficha.trafico
	_falta -= d; _reloj += d
	if _falta <= 0:
		_falta = f.cada * _az.randf_range(0.5, 1.6) / movimiento(Tiempo.hora())
		for _i in 8: if _entra(f.rutas[_az.randi() % f.rutas.size()], f.coches[_az.randi() % f.coches.size()]): break
	for k in _coches.duplicate():
		var ve := _hueco(k, 46.0); var v := 74.0; var gente := false
		for a in [mapa.jugador] + mapa.vecinos.values() + mapa.rivales.values():
			if a and ve.grow(4).has_point(a.position + Vector2(8, 10)): v = 0; gente = true; break
		if v > 0 and _en_rojo(k): v = 0
		k.espera = 10 if v == 0 else 0                   # se para por alguien que cruza o por el semáforo: lo que haga falta
		k.decide = maxf(k.decide - d, 0)
		if v > 0: for otro in _coches:
			if otro == k or not ve.intersects(_hueco(otro)): continue
			var delante: bool = otro.dir.dot(k.dir) > 0.7
			if k.decide > 0 and not delante: continue
			if _coches.find(k) < _coches.find(otro) and _hueco(otro, 46.0).intersects(_hueco(k)): continue      # si los dos se estorban, pasa quien llegó antes
			v = 0
			if delante: k.espera = maxi(k.espera, otro.espera - 1)      # la cola espera igual, pero al pasarse mengua: así no se la contagian en círculo
		k.parado = k.parado + d if v == 0 and k.espera == 0 else 0.0
		if k.parado > 5.0: k.decide = 3.0; k.parado = 0.0      # si llevan mucho cediéndose el paso, alguien se decide y termina de cruzar; al de delante no se le atraviesa nunca
		if gente and k.v > 20 and not k.pito: k.pito = true; Sonido.suena("claxon", -16 - _lejos(k.p), _az.randf_range(0.9, 1.1))
		k.v = move_toward(k.v, v, d * (220 if v == 0 else 60))
		var meta := Vector2(k.ruta[k.tramo + 1][0], k.ruta[k.tramo + 1][1]) * 16; var paso: float = k.v * d
		if k.p.distance_to(meta) <= paso + 0.01:
			k.p = meta; k.tramo += 1
			if k.tramo >= k.ruta.size() - 1: k.n.queue_free(); _coches.erase(k); continue
			_orienta(k)
		else:
			k.p += k.dir * paso
			if not _roza(k): k.p -= k.dir * paso; k.v = 0.0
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
	var tramo := -1; var p := Vector2(ruta[0][0], ruta[0][1]) * 16
	if _a_desmano(p) <= mapa.alcance: tramo = 0
	for i in ruta.size() - 1:
		if tramo >= 0: break
		var a := Vector2(ruta[i][0], ruta[i][1]) * 16; var b := Vector2(ruta[i + 1][0], ruta[i + 1][1]) * 16; var n := ceili(a.distance_to(b) / 64.0)
		for q in range(1, n + 1): if _a_desmano(a.lerp(b, float(q) / n)) <= mapa.alcance: p = a.lerp(b, float(q) / n); tramo = i; break
	if tramo < 0 or tramo >= ruta.size() - 1: return false
	for otro in _coches: if otro.p.distance_to(p) < 130: return false
	_pon(ruta, tramo, p, t, 74.0); Sonido.suena("motor", -26 - _lejos(p), _az.randf_range(0.85, 1.1)); return true

func _pon(ruta: Array, tramo: int, p: Vector2, t: String, v: float) -> void:
	var w := MapaVista.pieza(t).get_size().x; var k := {"t": t, "ruta": ruta, "tramo": tramo, "p": p, "v": v, "largo": w, "pito": false, "parado": 0.0, "hor": true, "espera": 0, "decide": 0.0}
	var s := Sprite2D.new(); s.centered = false; k.n = s
	var h := Sprite2D.new(); h.centered = false; k.faro = h
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; h.material = m; s.add_child(h)
	var li := PointLight2D.new(); li.texture = MapaVista._cono(); li.texture_scale = 2.6; li.color = Color("#ffeec0"); li.energy = 0.8; li.range_z_min = -6; li.range_z_max = 10; s.add_child(li); k.luz = li
	_orienta(k); s.position = k.p; mapa.orden.add_child(s); _coches.append(k)

func foto() -> Array:
	## Los coches que hay, en puntos del mundo, y el reloj de los semáforos: para seguir igual en el plano del barrio de al lado.
	var z := Ciudad.de_mapa(mapa.datos.id)
	return [_reloj, _coches.map(func(k: Dictionary) -> Array: return [k.t, z.a_mundo(k.p / 16.0), z.a_mundo(k.p / 16.0 + k.dir), k.v])]

func seguir(l: Array, giro: float) -> void:
	var z := Ciudad.de_mapa(mapa.datos.id); _reloj = l[0] + (CICLO / 2.0 if absf(sin(giro)) > 0.71 else 0.0); _falta = mapa.datos.ficha.trafico.cada
	for q in l[1]:
		var p := z.de_mundo(q[1]) * 16.0; var dir := (z.de_mundo(q[2]) * 16.0 - p).normalized(); var mejor := 24.0; var va := []
		for r: Array in mapa.datos.ficha.trafico.rutas: for i in r.size() - 1:
			var a := Vector2(r[i][0], r[i][1]) * 16; var b := Vector2(r[i + 1][0], r[i + 1][1]) * 16
			if (b - a).normalized().dot(dir) < 0.85: continue
			var c := Geometry2D.get_closest_point_to_segment(p, a, b); var d := c.distance_to(p)
			if d < mejor: mejor = d; va = [r, i, c]
		if va and not _coches.any(func(k: Dictionary) -> bool: return k.p.distance_to(va[2]) < 60): _pon(va[0], va[1], va[2], q[0], q[3])
