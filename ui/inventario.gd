class_name Inventario
extends Control
## Lo que llevas puesto y encima, al lado de lo que tienes a mano. El mundo está parado mientras se mira.
signal cerrado
const FILA := 13
const SITIO := [Rect2(74, 4, 120, 130), Rect2(196, 4, 120, 130)]
const COSAS := preload("res://art/objetos/cosas.png")
static var _donde := {}
var t: Trasiego
var lado := 0
var i := [0, 0]
var desde := [0, 0]
var filas := [[], []]
var aviso := ""
var _cae := 0.0                  # segundos que lleva el aviso
var _yo: Retrato

static func icono(c: CanvasItem, cosa: Dictionary, p: Vector2, lado_px := 12.0) -> void:
	if _donde.is_empty(): _donde = Catalogo.leer_json("res://art/objetos/cosas.json")
	var q: Array = _donde[cosa.o]; c.draw_texture_rect_region(COSAS, Rect2(p, Vector2(lado_px, lado_px)), Rect2(q[0], q[1], 12, 12), tinte(cosa))

static func imagen(o: String) -> Image:
	if _donde.is_empty(): _donde = Catalogo.leer_json("res://art/objetos/cosas.json")
	return COSAS.get_image().get_region(Rect2i(_donde[o][0], _donde[o][1], 12, 12))

static func tinte(cosa: Dictionary) -> Color:
	return Color(Equipo.color(cosa)) * Color(1.35, 1.35, 1.35) if Equipo.clase(cosa).clase == "ropa" else Color.WHITE

func _init(tr: Trasiego) -> void: t = tr

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); _yo = Retrato.pon(self, _aspecto(), Rect2(9, 9, 56, 96), 2.15); _lee()
	if t.mueble or t.otro_id or filas[1].any(func(f: Dictionary) -> bool: return f.has("c")): lado = 1
	_lee(); Sonido.suena("aceptar", -18)

func _aspecto() -> Dictionary: return Equipo.aspecto(Partida.personaje.aspecto, t.yo)

func _lee() -> void:
	filas = [t.mias(), t.suyas()]
	for k in 2:
		i[k] = clampi(i[k], 0, maxi(0, filas[k].size() - 1))
		if not _vale(k, i[k]): i[k] = _busca(k, i[k], 1) if _vale(k, _busca(k, i[k], 1)) else _busca(k, i[k], -1)
	_yo.viste(_aspecto())

func _vale(k: int, n: int) -> bool: return n >= 0 and n < filas[k].size() and filas[k][n].has("c")

func _busca(k: int, n: int, d: int) -> int:
	var q: int = n + d
	while q >= 0 and q < filas[k].size():
		if _vale(k, q): return q
		q += d
	return n

func fila() -> Dictionary: return filas[lado][i[lado]] if _vale(lado, i[lado]) else {}

func manda(boton: String) -> void:
	var o: Array = t.ordenes(fila()).get(boton, []) if fila() else []
	if o.is_empty(): return
	var c: Dictionary = fila().get("c", {}).duplicate(); aviso = o[1].call(); _cae = 0.0; _lee(); _yo.viste(_aspecto())
	var g := gesto(o[0], c); _yo.hace(g, 1.35, c if g in ["comer", "beber"] else {}); Sonido.suena({"ponerse": "tela", "comer": "mordisco", "beber": "trago", "registrar": "cajon"}.get(g, "aceptar"), -16)

static func gesto(verbo: String, c: Dictionary) -> String:
	## Lo que hace tu cuerpo con cada orden de la lista.
	match verbo:
		"Ponerte", "Quitar", "Vendarte", "Hacer tiras": return "ponerse"
		"Beber": return "beber"
		"Comer", "Tomar", "Fumar": return "comer"
		"Abrir", "Cerrar": return "abrir"
		"Dejar", "Al suelo": return "dejar"
	return "comer" if Equipo.clase(c).get("clase", "") == "comida" and Equipo.clase(c).has("uso") and Equipo.clase(c).uso.verbo == verbo else "coger"

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		var p: Vector2 = make_input_local(e).position
		for k in 2:
			if not SITIO[k].has_point(p): continue
			if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]: lado = k; i[k] = _busca(k, i[k], 1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			else:
				var n: int = desde[k] + floori((p.y - SITIO[k].position.y - 6) / FILA)
				if _vale(k, n) and n < desde[k] + _caben(): lado = k; i[k] = n
				else: return
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: manda("actuar")
			elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: manda("correr")
			get_viewport().set_input_as_handled()
		return
	var eco := e.is_echo()
	if e.is_action_pressed("abajo", true): i[lado] = _busca(lado, i[lado], 1); Sonido.suena("mover", -16)
	elif e.is_action_pressed("arriba", true): i[lado] = _busca(lado, i[lado], -1); Sonido.suena("mover", -16)
	elif e.is_action_pressed("izquierda") or e.is_action_pressed("derecha"): lado = 0 if e.is_action_pressed("izquierda") else 1; Sonido.suena("mover", -16)
	elif (e.is_action_pressed("atras") or e.is_action_pressed("menu") or e.is_action_pressed("inventario")) and not eco: Sonido.suena("atras", -14); cerrado.emit()
	elif eco: return
	elif e.is_action_pressed("actuar"): manda("actuar")
	elif e.is_action_pressed("correr"): manda("correr")
	elif e.is_action_pressed("movil") or e.is_action_pressed("soltar"): manda("movil")
	else: return
	if is_inside_tree(): get_viewport().set_input_as_handled()

func _process(d: float) -> void:
	_cae += d; _yo.gira = 0.0; queue_redraw()

func _caben() -> int: return 9

func _draw() -> void:
	draw_rect(Rect2(-500, -500, 1320, 1180), Color(0.03, 0.02, 0.05, 0.62))
	draw_style_box(Tema.marco(), Rect2(4, 4, 68, 130)); draw_rect(Rect2(9, 9, 58, 96), Color("#26101f"))
	var kg := Equipo.carga(t.yo); var k := Equipo.comodo(Partida.personaje); var la := Equipo.lastre({"atributos": Partida.personaje.atributos, "cosas": t.yo})
	draw_rect(Rect2(10, 109, 56, 3), Color("#120c18")); draw_rect(Rect2(10, 109, minf(56, 28.0 * kg / k), 3), Tema.SANGRE if la > 0.0 else Color("#c9b27a")); draw_rect(Rect2(38, 108, 1, 5), Tema.GRIS)
	var peso := Trasiego.kilos(kg); Tema.escribe(self, peso, Vector2(38 - Tema.ancho(peso) / 2.0, 115), Tema.SANGRE if la > 0.0 else Tema.HUESO)
	for q in 2: _columna(q)
	draw_style_box(Tema.marco(), Rect2(4, 136, 312, 42))
	var f := fila(); var x := 12.0
	if f:
		var tx: String = aviso if aviso and _cae < 3.5 else t.explica(f); var col := Tema.ORO if aviso and _cae < 3.5 else Tema.GRIS
		var n := Equipo.nombre(f.c); Tema.escribe(self, n, Vector2(12, 139), Tema.CLARO); var w := Trasiego.kilos(Equipo.peso(f.c)); Tema.escribe(self, w, Vector2(308 - Tema.ancho(w), 139), Tema.GRIS)
		var est := t.estado(f); var xe := 22.0 + Tema.ancho(n)
		if est: Tema.escribe(self, Movil._cabe(est, 298 - Tema.ancho(w) - xe), Vector2(xe, 139), Tema.GRIS)
		if not tx.is_empty(): Tema.escribe(self, Movil._cabe(tx, 296), Vector2(12, 151), col)
		var o := t.ordenes(f)
		for b in ["actuar", "correr", "movil"]:
			if not o.has(b): continue
			var te := Ajustes.tecla(b if b != "movil" else "soltar"); Tema.escribe(self, te, Vector2(x, 163), Tema.SANGRE); x += Tema.ancho(te) + 4; Tema.escribe(self, o[b][0], Vector2(x, 163), Tema.HUESO); x += Tema.ancho(o[b][0]) + 11
	elif aviso and _cae < 3.5: Tema.escribe(self, Movil._cabe(aviso, 296), Vector2(12, 145), Tema.ORO)
	var ce := Ajustes.tecla("atras"); Tema.escribe(self, "Cerrar", Vector2(308 - Tema.ancho("Cerrar"), 163), Tema.GRIS); Tema.escribe(self, ce, Vector2(304 - Tema.ancho("Cerrar") - Tema.ancho(ce), 163), Tema.SANGRE)

func _columna(q: int) -> void:
	var r: Rect2 = SITIO[q]; draw_style_box(Tema.marco(), r); var l: Array = filas[q]; var caben := _caben()
	desde[q] = clampi(desde[q], maxi(0, i[q] - caben + 1), maxi(0, i[q] - (1 if i[q] > 0 and not _vale(q, i[q] - 1) else 0))); desde[q] = clampi(desde[q], 0, maxi(0, l.size() - caben))
	var y := r.position.y + 6
	for n in range(desde[q], mini(l.size(), desde[q] + caben)):
		var f: Dictionary = l[n]; var x := r.position.x + 7
		if f.has("t"): Tema.escribe(self, f.t + (": nada" if f.vacio else ""), Vector2(x, y - 1), Tema.GRIS if f.vacio else Tema.SANGRE); y += FILA; continue
		x += 7 * int(f.sangra)
		if n == i[q]: draw_style_box(Tema.seleccion(), Rect2(r.position.x + 5, y - 1, r.size.x - 10, FILA)) if q == lado else draw_rect(Rect2(r.position.x + 5, y - 1, r.size.x - 10, FILA), Color(1, 1, 1, 0.05))
		icono(self, f.c, Vector2(x, y - 1)); Tema.escribe(self, Movil._cabe(Equipo.nombre(f.c) + (" (%d)" % f.veces if f.has("veces") else ""), int(r.end.x - x - 22)), Vector2(x + 15, y - 1), Tema.CLARO if n == i[q] and q == lado else Tema.HUESO); y += FILA
	if desde[q] > 0: _flecha(Vector2(r.end.x - 10, r.position.y + 7), -1)
	if desde[q] + caben < l.size(): _flecha(Vector2(r.end.x - 10, r.end.y - 8), 1)

func _flecha(p: Vector2, d: int) -> void: draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 0), p + Vector2(4, 0), p + Vector2(0, 4 * d)]), Tema.ORO)
