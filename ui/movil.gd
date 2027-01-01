class_name Movil
extends Control
## El teléfono del personaje, abierto por el plano: dónde estás, qué hay cerca y cómo llegar.
signal cerrado
const AUMENTOS := [0.5, 1.0, 2.0, 3.0]
const CUERPO := Rect2(8, 3, 304, 174)
const CRISTAL := Rect2(18, 8, 284, 164)
const PLANO := Rect2(0, 13, 284, 125)
var gps: Gps
var centro := Vector2.ZERO
var aumento := 2
var activo := true
var _l := Control.new()           # la pantalla: lo que se sale del cristal no se ve
var _sitio := []                  # el lugar bajo la cruz
var _coge := false
var _arrastra := 0.0
var _t := 0.0

func _init(g: Gps) -> void: gps = g

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	_l.position = CRISTAL.position; _l.size = CRISTAL.size; _l.clip_contents = true; _l.mouse_filter = MOUSE_FILTER_IGNORE; _l.draw.connect(_pantalla); add_child(_l)
	centro = Vector2(gps.aqui()) + Vector2(0.5, 0.5); gps.calcular(); _buscar()

func _z() -> float: return AUMENTOS[aumento]

func _mover(d: Vector2) -> void:
	var r := Rect2(gps.datos().region); centro = (centro + d).clamp(r.position, r.end); _buscar()

func _buscar() -> void:
	## Qué hay bajo la cruz: un sitio con nombre si está cerca.
	_sitio = []; var mejor := 9.0 / _z()
	for s in gps.datos().ficha.lugares:
		var q := centro.distance_to(Vector2(s[2], s[3]) + Vector2(0.5, 0.5))
		if q < mejor: mejor = q; _sitio = s

func _process(d: float) -> void:
	_t += d
	if activo:
		var v := Input.get_vector("izquierda", "derecha", "arriba", "abajo", 0.25)
		if v: _mover(v * d * 150.0 / _z())
	_l.queue_redraw(); queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if not activo: return
	if e is InputEventMouseMotion and _coge:
		var r: Vector2 = make_input_local(e).relative; _arrastra += r.length(); _mover(-r / _z()); get_viewport().set_input_as_handled(); return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled(); var p: Vector2 = make_input_local(e).position - CRISTAL.position
		if e.pressed: _coge = PLANO.has_point(p); _arrastra = 0.0
		elif _coge:                                        # un toque sin arrastrar lleva la cruz a ese punto; sobre la cruz, lo elige
			_coge = false
			if _arrastra < 4.0:
				var q := (p - PLANO.get_center()) / _z()
				if (q * _z()).length() < 8.0: _elegir()
				else: _mover(q)
		return
	if e.is_echo(): return
	for a in ["acercar", "alejar", "actuar", "correr", "vista", "atras", "menu", "movil"]:
		if not e.is_action_pressed(a): continue
		get_viewport().set_input_as_handled()
		match a:
			"acercar", "alejar": var n := clampi(aumento + (1 if a == "acercar" else -1), 0, AUMENTOS.size() - 1); if n != aumento: aumento = n; Sonido.suena("mover", -20); _buscar()
			"actuar": _elegir()
			"correr": _lista()
			"vista": centro = Vector2(gps.aqui()) + Vector2(0.5, 0.5); _buscar(); Sonido.suena("mover", -20)
			_: activo = false; Sonido.suena("atras", -14); cerrado.emit()
		return

func _elegir() -> void:
	var d := gps.destino(); var c := Vector2i(centro.floor()); var n := gps.datos().sala(c)
	if _sitio: c = Vector2i(int(_sitio[2]), int(_sitio[3])); n = _sitio[0]
	if d and gps.meta().distance_to(Vector2(c) + Vector2(0.5, 0.5)) < 6.0: gps.quitar(); Sonido.suena("atras", -14); return
	if gps.poner(c, n if n else "Punto marcado"): Sonido.suena("aceptar", -14)
	else: Sonido.suena("atras", -14); Avisos.nota.emit("Ahí no se puede llegar andando")

func _lista() -> void:
	## Sitios por clase y, dentro, los más cercanos primero. Al final, los otros barrios, con lo suyo.
	activo = false; var aqui := Ciudad.de_mapa(gps.plano); var z := aqui; var yo := aqui.a_mundo(Vector2(gps.aqui()))
	while true:
		var por := {}
		for s in (gps.datos().ficha.lugares if z == aqui else z.lugares): por.get_or_add(s[1], []).append(s)
		var cl: Array = Plano.CLASES.keys().filter(func(k: String) -> bool: return por.has(k)); var ops := cl.map(func(k: String) -> Dictionary: return {"t": Plano.CLASES[k][0]})
		var otros := Ciudad.zonas().filter(func(o: Ciudad.Zona) -> bool: return o.mapa != "" and o != aqui) if z == aqui else []
		if z == aqui:
			if otros: ops.append({"t": "Otros barrios"}); cl.append("otros")
			if not por.has("casa"): ops.push_front({"t": "Tu casa"}); cl.push_front("vuelta")
			if gps.destino(): ops.push_front({"t": "Quitar el destino"}); cl.push_front("")
		var m := Menu.abrir(get_parent(), ops, Vector2(20, 3), {"ancho_fijo": 170}); var i := await m.esperar()
		if i < 0:
			if z == aqui: break
			z = aqui; continue
		if cl[i] == "": gps.quitar(); break
		if cl[i] == "vuelta":
			var c := Ciudad.de_mapa("manzana"); var t: Array = c.lugares.filter(func(q: Array) -> bool: return q[1] == "casa")[0]
			if not gps.poner(Vector2i(int(t[2]), int(t[3])), t[0], c.mapa): Avisos.nota.emit("No se puede llegar andando")
			break
		if cl[i] == "otros":
			otros.sort_custom(func(a: Ciudad.Zona, b: Ciudad.Zona) -> bool: return a.centro.distance_to(yo) < b.centro.distance_to(yo))
			var mb := Menu.abrir(get_parent(), otros.map(func(o: Ciudad.Zona) -> Dictionary: return {"t": o.nombre}), Vector2(14, 3), {"ancho_fijo": 200}); var b := await mb.esperar()
			if b >= 0: z = otros[b]
			continue
		var lejos := func(q: Array) -> float: return z.a_mundo(Vector2(q[2], q[3])).distance_to(yo)
		var l: Array = por[cl[i]]; l.sort_custom(func(a: Array, b: Array) -> bool: return lejos.call(a) < lejos.call(b)); l = l.slice(0, 10)
		var s := l[0] as Array
		if l.size() > 1:
			var m2 := Menu.abrir(get_parent(), l.map(func(q: Array) -> Dictionary: return {"t": _cabe("%s  %d m" % [q[0], roundi(lejos.call(q) / 5) * 5], 250)}), Vector2(14, 8), {"ancho_fijo": 200}); var k := await m2.esperar()
			if k < 0: continue
			s = l[k]
		if z == aqui: centro = Vector2(s[2], s[3]) + Vector2(0.5, 0.5); _buscar(); _sitio = s
		if not gps.poner(Vector2i(int(s[2]), int(s[3])), s[0], z.mapa): Avisos.nota.emit("No se puede llegar andando")
		break
	await get_tree().process_frame; activo = true

static func _cabe(t: String, w: int) -> String:
	if Tema.ancho(t) <= w: return t
	while Tema.ancho(t + "…") > w: t = t.left(-1)
	return t + "…"

func _draw() -> void:
	draw_rect(Rect2(-500, -500, 1320, 1180), Color(0.03, 0.02, 0.05, 0.55))
	for k in 3:                                            # carcasa con esquinas romas
		draw_rect(CUERPO.grow_individual(-k, 2 - k, -k, 2 - k), Color("#0a0a12") if k < 1 else (Color("#3a3d52") if k == 1 else Color("#14151f")))
	draw_rect(CRISTAL.grow(1), Color("#05060b")); draw_circle(Vector2(13, 90), 2, Color("#05060b")); draw_circle(Vector2(13, 90), 1, Color("#2a4a8a")); draw_rect(Rect2(305, 80, 2, 20), Color("#2a2c3c"))

func _pantalla() -> void:
	var z := _z(); var f: Dictionary = gps.datos().ficha; var px: Callable = Plano.fondo(_l, PLANO, gps, centro, z); var dentro := PLANO.grow(4)
	for s in f.lugares:
		if z < 1.0 and s[1] not in ["casa", "sitio"]: continue
		var p: Vector2 = px.call(Vector2(s[2], s[3]) + Vector2(0.5, 0.5))
		if dentro.has_point(p): Plano.marca(_l, p, Color(Plano.CLASES[s[1]][1]), z >= 2.0 or s[1] == "casa")
	var ocupado: Array[Rect2] = [Rect2(PLANO.get_center() - Vector2(9, 9), Vector2(18, 18))]; var minimo: float = [600, 200, 60, 0][aumento]
	for e in f.etiquetas:
		if e[3] >= minimo: _rotulo(e[2], px.call(Vector2(e[0], e[1])), Color("#dfe5f7"), ocupado, dentro)
	if z >= 2.0:
		for s in f.lugares: _rotulo(_cabe(s[0], 120), px.call(Vector2(s[2], s[3])) + Vector2(0, 9), Color(Plano.CLASES[s[1]][1]), ocupado, dentro)
	var d := gps.destino()
	if d: Plano.chincheta(_l, px.call(gps.meta()))
	Plano.flecha(_l, px.call(Vector2(gps.aqui()) + Vector2(0.5, 0.5)), Plano.rumbo())
	var c := PLANO.get_center().floor()                    # la cruz
	for q in [Rect2(c.x - 7, c.y, 5, 1), Rect2(c.x + 3, c.y, 5, 1), Rect2(c.x, c.y - 7, 1, 5), Rect2(c.x, c.y + 3, 1, 5)]: _l.draw_rect(Rect2(q.position + Vector2(1, 1), q.size), Color("#0b0d16")); _l.draw_rect(q, Color("#ffffff"))
	# barra de arriba: hora, red y batería
	_l.draw_rect(Rect2(0, 0, 284, 13), Color("#0d0f1a")); Tema.escribe(_l, Tiempo.hora_texto(), Vector2(5, -1), Tema.CLARO, null, 13, false); Tema.escribe(_l, Tiempo.fecha_corta(), Vector2(142 - Tema.ancho(Tiempo.fecha_corta()) / 2.0, -1), Tema.GRIS, null, 13, false)
	for k in 4: _l.draw_rect(Rect2(246 + k * 3, 9 - k * 2, 2, 2 + k * 2), Tema.CLARO if k < 3 else Color("#4a4f66"))
	_l.draw_rect(Rect2(264, 4, 13, 6), Tema.CLARO, false); _l.draw_rect(Rect2(277, 6, 1, 3), Tema.CLARO); _l.draw_rect(Rect2(265, 5, 8, 4), Color("#8fe06a"))
	# barra de abajo: qué señala la cruz y qué se puede hacer
	_l.draw_rect(Rect2(0, 138, 284, 26), Color("#141726")); _l.draw_rect(Rect2(0, 138, 284, 1), Color("#333a58"))
	var n: String = _sitio[0] if _sitio else gps.datos().sala(Vector2i(centro.floor())); var tr := Tema.ancho("Ir aquí") + Tema.ancho(Ajustes.tecla("actuar")) + 14
	Tema.escribe(_l, _cabe(n if n else "Sin nombre", 272 - tr), Vector2(6, 138), Color(Plano.CLASES[_sitio[1]][1]) if _sitio else Tema.CLARO)
	var aqui_es := not d.is_empty() and gps.meta().distance_to(Vector2(_sitio[2], _sitio[3]) if _sitio else centro) < 6.0
	_ayuda([["actuar", "Quitar" if aqui_es else "Ir aquí"]], 138)
	if d: Tema.escribe(_l, _cabe("%d m, %s" % [gps.metros(), d[2]], 150), Vector2(6, 150), Color("#49a6ff"))
	_ayuda([["correr", "Sitios"], ["vista", "Tú"], ["atras", "Cerrar"]] if not d else [["correr", "Sitios"], ["atras", "Cerrar"]], 150)

func _ayuda(l: Array, y: float) -> void:
	var x := 279.0
	for k in range(l.size() - 1, -1, -1): x -= Tema.ancho(l[k][1]); Tema.escribe(_l, l[k][1], Vector2(x, y), Tema.HUESO); x -= Tema.ancho(Ajustes.tecla(l[k][0])) + 4; Tema.escribe(_l, Ajustes.tecla(l[k][0]), Vector2(x, y), Tema.SANGRE); x -= 9

func _rotulo(t: String, p: Vector2, col: Color, ocupado: Array[Rect2], dentro: Rect2) -> void:
	var r := Rect2((p - Vector2(Tema.ancho(t) / 2.0, 7)).floor(), Vector2(Tema.ancho(t), 12))
	if not dentro.grow(-4).encloses(r): return
	for o in ocupado: if o.intersects(r): return
	ocupado.append(r.grow(2)); var b := Color("#0e111d")
	for q in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]: Tema.escribe(_l, t, r.position + q, b, null, 13, false)
	Tema.escribe(_l, t, r.position, col, null, 13, false)
