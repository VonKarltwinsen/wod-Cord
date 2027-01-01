class_name MapaMovil
extends AppMovil
## El plano: dónde estás, qué hay cerca y cómo llegar. El camino lo lleva Gps.
const AUMENTOS := [0.5, 1.0, 2.0, 3.0]
const PLANO := Rect2(0, 14, 168, 264)
var gps: Gps
var centro := Vector2.ZERO
var aumento := 2
var _sitio := []                 # el lugar bajo la cruz
var _nivel := ""                 # vacío, el plano; si no, la lista: "clases", "barrios" o una clase
var _zona: Ciudad.Zona           # el barrio del que se buscan sitios

func _ready() -> void:
	gps = m.gps; titulo = "Mapas"; color = Color("#3a5f48"); _zona = Ciudad.de_mapa(gps.plano)
	centro = Vector2(gps.aqui()) + Vector2(0.5, 0.5); gps.calcular(); _buscar()

func ayudas() -> Array:
	if _nivel: return [["actuar", "Elegir"], ["atras", "Atrás"]]
	return [["actuar", "Quitar" if _es_destino() else "Ir aquí"], ["correr", "Sitios"], ["vista", "Dónde estoy"]] + ([["acercar", "Acercar"], ["alejar", "Alejar"]] if not Ajustes.con_mando else []) + [["atras", "Atrás"]]
func tinta_barra() -> Color: return Tema.CLARO
func fondo_barra() -> Color: return Color("#0d0f1a") if _nivel == "" else super()
func _z() -> float: return AUMENTOS[aumento]

func _mover(d: Vector2) -> void: var r := Rect2(gps.datos().region); centro = (centro + d).clamp(r.position, r.end); _buscar()

func _buscar() -> void:
	## Qué hay bajo la cruz: un sitio con nombre si está cerca.
	_sitio = []; var mejor := 9.0 / _z()
	for s in gps.datos().ficha.lugares:
		var q := centro.distance_to(Vector2(s[2], s[3]) + Vector2(0.5, 0.5))
		if q < mejor: mejor = q; _sitio = s

func libre(v: Vector2, d: float) -> bool:
	if _nivel: return false
	if v: _mover(v * d * 130.0 / _z())
	return true

func pulsa(a: String) -> void:
	if _nivel: super(a); return
	match a:
		"acercar", "alejar": var n := clampi(aumento + (1 if a == "acercar" else -1), 0, AUMENTOS.size() - 1); if n != aumento: aumento = n; Sonido.suena("mover", -20); _buscar()
		"actuar": _marcar()
		"correr": Sonido.suena("aceptar", -18); _zona = Ciudad.de_mapa(gps.plano); _clases()
		"vista": centro = Vector2(gps.aqui()) + Vector2(0.5, 0.5); _buscar(); Sonido.suena("mover", -20)

func arrastra(r: Vector2) -> void:
	if _nivel: super(r)
	else: _mover(-r / _z())
func rueda(s: int) -> void:
	if _nivel: super(s)
	else: pulsa("alejar" if s > 0 else "acercar")
func apunta(p: Vector2) -> void: if _nivel: super(p)
func toca(p: Vector2) -> void:
	## Un toque lleva la cruz a ese punto; sobre la cruz, lo elige.
	if _nivel: super(p); return
	if p.y > PLANO.end.y: pulsa("correr" if p.y > PLANO.end.y + 24 else "actuar"); return
	var q := p - PLANO.get_center()
	if q.length() < 9.0: _marcar()
	else: _mover(q / _z())

func atras() -> bool:
	match _nivel:
		"": return false
		"clases": if _zona != Ciudad.de_mapa(gps.plano): _barrios()
		else: _nivel = ""; cabeza = 20.0
		"barrios": _zona = Ciudad.de_mapa(gps.plano); _clases()
		_: _clases()
	return true

func _es_destino() -> bool: return not gps.destino().is_empty() and gps.meta().distance_to(Vector2(_sitio[2], _sitio[3]) + Vector2(0.5, 0.5) if _sitio else centro) < 6.0

func _marcar() -> void:
	var c := Vector2i(centro.floor()); var n := gps.datos().sala(c)
	if _es_destino(): gps.quitar(); Sonido.suena("atras", -14); return
	if _sitio: c = Vector2i(int(_sitio[2]), int(_sitio[3])); n = _sitio[0]
	if gps.poner(c, n if n else "Punto marcado"): Sonido.suena("aceptar", -14)
	else: Sonido.suena("atras", -14); Avisos.nota.emit("Ahí no se puede llegar andando")

# --- buscar sitios: por clase y, dentro, los más cercanos primero; y los otros barrios, con lo suyo
func _yo() -> Vector2: return Ciudad.de_mapa(gps.plano).a_mundo(Vector2(gps.aqui()))
func _lugares() -> Array: return gps.datos().ficha.lugares if _zona == Ciudad.de_mapa(gps.plano) else _zona.lugares

func _clases() -> void:
	_nivel = "clases"; var aqui := Ciudad.de_mapa(gps.plano); titulo = "Sitios" if _zona == aqui else _zona.nombre; var por := {}; var l := []
	for s in _lugares(): por[s[1]] = por.get(s[1], 0) + 1
	if _zona == aqui:
		if gps.destino(): l.append(boton("Quitar el destino", func() -> void: gps.quitar(); _al_plano(), str(gps.destino()[2])))
		if not por.has("casa"): l.append(boton("Tu casa", _a_casa))
	for k: String in Plano.CLASES: if por.has(k): l.append(boton(Plano.CLASES[k][0], _de_clase.bind(k), "", Color(Plano.CLASES[k][1])))
	if _zona == aqui: l.append(boton("Otros barrios", _barrios))
	pon(l)

func _barrios() -> void:
	_nivel = "barrios"; titulo = "Otros barrios"; var aqui := Ciudad.de_mapa(gps.plano); var yo := _yo()
	var o := Ciudad.zonas().filter(func(z: Ciudad.Zona) -> bool: return z.mapa != "" and z != aqui); o.sort_custom(func(a: Ciudad.Zona, b: Ciudad.Zona) -> bool: return a.centro.distance_to(yo) < b.centro.distance_to(yo))
	pon(o.map(func(z: Ciudad.Zona) -> Dictionary: return boton(z.nombre, func() -> void: _zona = z; _clases())))

func _de_clase(k: String) -> void:
	if k == "casa": _a_casa(); return
	_nivel = k; titulo = Plano.CLASES[k][0]; var yo := _yo(); var z := _zona; var lejos := func(q: Array) -> float: return z.a_mundo(Vector2(q[2], q[3])).distance_to(yo)
	var l: Array = _lugares().filter(func(s: Array) -> bool: return s[1] == k); l.sort_custom(func(a: Array, b: Array) -> bool: return lejos.call(a) < lejos.call(b))
	pon(l.slice(0, 20).map(func(s: Array) -> Dictionary: return boton(s[0], _ir_a.bind(s, z), "%d m" % (roundi(lejos.call(s) * Gps.METROS / 5.0) * 5))))

func _ir_a(s: Array, z: Ciudad.Zona) -> void:
	if not gps.poner(Vector2i(int(s[2]), int(s[3])), s[0], z.mapa): Avisos.nota.emit("No se puede llegar andando")
	elif z == Ciudad.de_mapa(gps.plano): centro = Vector2(s[2], s[3]) + Vector2(0.5, 0.5); _buscar(); _sitio = s
	_al_plano()
func _a_casa() -> void: var z := Ciudad.de_mapa("manzana"); _ir_a(z.lugares.filter(func(q: Array) -> bool: return q[1] == "casa")[0], z)
func _al_plano() -> void: _nivel = ""

func _draw() -> void:
	if _nivel: super(); return
	var z := _z(); var f: Dictionary = gps.datos().ficha; draw_rect(Rect2(Vector2.ZERO, size), Color("#171a28")); var px: Callable = Plano.fondo(self, PLANO, gps, centro, z); var dentro := PLANO.grow(4)
	for s in f.lugares:
		if z < 1.0 and s[1] not in ["casa", "sitio"]: continue
		var p: Vector2 = px.call(Vector2(s[2], s[3]) + Vector2(0.5, 0.5))
		if dentro.has_point(p): Plano.marca(self, p, Color(Plano.CLASES[s[1]][1]), z >= 2.0 or s[1] == "casa")
	var ocupado: Array[Rect2] = [Rect2(PLANO.get_center() - Vector2(9, 9), Vector2(18, 18))]; var minimo: float = [600, 200, 60, 0][aumento]
	for e in f.etiquetas: if e[3] >= minimo: _rotulo(e[2], px.call(Vector2(e[0], e[1])), Color("#dfe5f7"), ocupado, dentro)
	if z >= 2.0: for s in f.lugares: _rotulo(Movil._cabe(s[0], 104), px.call(Vector2(s[2], s[3])) + Vector2(0, 9), Color(Plano.CLASES[s[1]][1]), ocupado, dentro)
	var d := gps.destino(); if d: Plano.chincheta(self, px.call(gps.meta()))
	Plano.flecha(self, px.call(Vector2(gps.aqui()) + Vector2(0.5, 0.5)), Plano.rumbo())
	var c := PLANO.get_center().floor()                    # la cruz
	for q in [Rect2(c.x - 7, c.y, 5, 1), Rect2(c.x + 3, c.y, 5, 1), Rect2(c.x, c.y - 7, 1, 5), Rect2(c.x, c.y + 3, 1, 5)]: draw_rect(Rect2(q.position + Vector2(1, 1), q.size), Color("#0b0d16")); draw_rect(q, Color("#ffffff"))
	# abajo: qué señala la cruz y cuánto falta
	draw_rect(Rect2(0, PLANO.end.y, ANCHO, size.y - PLANO.end.y), Color("#1a1d2b")); draw_rect(Rect2(0, PLANO.end.y, ANCHO, 1), Color("#3a4262")); draw_rect(Rect2(0, 0, ANCHO, ALTA), fondo_barra())
	var n: String = _sitio[0] if _sitio else gps.datos().sala(Vector2i(centro.floor())); Tema.escribe(self, Movil._cabe(n if n else "Sin nombre", 152), Vector2(8, PLANO.end.y + 3), Color(Plano.CLASES[_sitio[1]][1]) if _sitio else Tema.CLARO, null, 13, false)
	Tema.escribe(self, Movil._cabe("A %d m: %s" % [gps.metros(), d[2]], 152) if d else _zona_aqui(), Vector2(8, PLANO.end.y + 17), Color("#6db8ff") if d else Tema.GRIS, null, 13, false)

func _zona_aqui() -> String: var z := Ciudad.de_mapa(gps.plano); return z.nombre if z else ""

func _rotulo(t: String, p: Vector2, col: Color, ocupado: Array[Rect2], dentro: Rect2) -> void:
	var r := Rect2((p - Vector2(Tema.ancho(t) / 2.0, 7)).floor(), Vector2(Tema.ancho(t), 12))
	if not dentro.grow(-4).encloses(r): return
	for o in ocupado: if o.intersects(r): return
	ocupado.append(r.grow(2)); var b := Color("#0e111d")
	for q in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]: Tema.escribe(self, t, r.position + q, b, null, 13, false)
	Tema.escribe(self, t, r.position, col, null, 13, false)
