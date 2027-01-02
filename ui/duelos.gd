class_name Duelos
extends Control
## Duelos: quién eres, contra quién, con qué y dónde. Nada de lo que pasa aquí toca la partida.
signal terminado(q: Dictionary)
const SITIOS := [["Azotea", "azotea", Vector2i(18, 13)], ["Cocheras", "cocheras", Vector2i(6, 8)], ["La calle", "manzana", Vector2i(100, 36)], ["Tu piso", "piso", Vector2i(16, 16)], ["Portal", "portal", Vector2i(5, 5)]]
const HORAS := [["De noche", "23:40"], ["Al amanecer", "08:20"], ["De día", "13:00"], ["Al anochecer", "18:25"]]
const EN_MANO := {"navaja": "navaja", "porra": "porra", "baston": "baston"}      # arma -> cosa que se ve
var puesto := {}
var i := [1, 0, 3, 0, 0, 0]
var _gente: Array = []
var _armas: Array = []
var _menu: Menu
var _r: Array[Retrato] = []
var _con_controles := false

static func ficha(id: String, como: String) -> Dictionary:
	var f := Catalogo.ficha("duelista", id).duplicate(true); var n: String = f.nombre; f.merge(Ficha.crear(como, n, "cero", f.aspecto, Tiempo.de_fecha("2027-01-08", "12:00"))); f.id = como; return f

static func vestido(f: Dictionary, arma: String) -> Dictionary:
	var r: Dictionary = f.aspecto.duplicate(); if EN_MANO.has(arma): r.en_mano = EN_MANO[arma]
	return r

static func sitio(mapa: String) -> Vector2i:
	## La casilla más cercana a la prevista con sitio para cuatro pasos a la derecha y uno a cada lado; en un sitio estrecho basta con que quepan los dos, frente a frente.
	var d := MapaDatos.de(mapa); var h: Vector2i = SITIOS.filter(func(s: Array) -> bool: return s[1] == mapa)[0][2]
	for hueco: Rect2i in [Rect2i(-1, -1, 7, 3), Rect2i(0, 0, 5, 1)]:
		for r in 30: for y in range(-r, r + 1): for x in range(-r, r + 1):
			if maxi(absi(x), absi(y)) != r: continue
			var vale := true
			for b in range(hueco.position.y, hueco.end.y): for a in range(hueco.position.x, hueco.end.x): vale = vale and d.pisable(h + Vector2i(x + a, y + b))
			if vale: return h + Vector2i(x, y)
	return h

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); _gente = Catalogo.todas("duelista").keys(); _gente.sort_custom(func(a: String, b: String) -> bool: return Catalogo.ficha("duelista", a).orden < Catalogo.ficha("duelista", b).orden); _armas = ["suya"] + Catalogo.todas("arma").keys()
	if puesto: i = puesto.i.duplicate()
	for k in 2: var re := Retrato.pon(self, vestido(Catalogo.ficha("duelista", _gente[i[k * 2]]), _arma(k)), Rect2(10 + 236 * k, 22, 64, 106), 2.3, "guardia"); _r.append(re)
	_r[1].mira = -0.75; _r[0].mira = 0.75
	var ops := []; var n := func(k: int) -> String: return Catalogo.ficha("duelista", _gente[i[k]]).nombre
	var ar := func(k: int) -> String: return ("La suya" if k else "La tuya") if i[k * 2 + 1] == 0 else Catalogo.ficha("arma", _armas[i[k * 2 + 1]]).nombre
	ops.append({"t": "Tú", "valor": n.bind(0), "cambia": _gira.bind(0)}); ops.append({"t": "Arma", "valor": ar.bind(0), "cambia": _gira.bind(1)}); ops.append({"t": "Rival", "valor": n.bind(2), "cambia": _gira.bind(2)}); ops.append({"t": "Arma", "valor": ar.bind(1), "cambia": _gira.bind(3)})
	ops.append({"t": "Dónde", "valor": func() -> String: return SITIOS[i[4]][0], "cambia": _gira.bind(4)}); ops.append({"t": "Cuándo", "valor": func() -> String: return HORAS[i[5]][0], "cambia": _gira.bind(5)}); ops.append({"t": "Controles"}); ops.append({"t": "Empezar"})
	_menu = Menu.abrir(self, ops, Vector2(78, 0), {"titulo": "Duelos", "ancho_fijo": 164, "i": ops.size() - 1})
	while true:
		var k: int = await _menu.elegido
		if k == -1: terminado.emit({}); return
		if k == ops.size() - 1: terminado.emit({"yo": _gente[i[0]], "rival": _gente[i[2]], "arma": _arma(0), "su_arma": _arma(1), "lugar": SITIOS[i[4]][1], "hora": HORAS[i[5]][1], "i": i.duplicate()}); return
		elif k == ops.size() - 2: _menu.activo = false; var c := Controles.new(); add_child(c); await c.cerrado; c.queue_free(); await get_tree().process_frame; _menu.activo = true
		else: ops[k].cambia.call(1)

func _arma(k: int) -> String: return Catalogo.ficha("duelista", _gente[i[k * 2]]).arma if i[k * 2 + 1] == 0 else _armas[i[k * 2 + 1]]

func _gira(d: int, k: int) -> void:
	i[k] = posmod(i[k] + d, [_gente.size(), _armas.size(), _gente.size(), _armas.size(), SITIOS.size(), HORAS.size()][k])
	for q in 2: _r[q].viste(vestido(Catalogo.ficha("duelista", _gente[i[q * 2]]), _arma(q)), "guardia")

func _process(_d: float) -> void: queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-500, -500, 1320, 1180), Color(0.03, 0.02, 0.05, 0.6))
	for k in 2: draw_style_box(Tema.marco(), Rect2(4 + 236 * k, 14, 76, 122)); draw_rect(Rect2(10 + 236 * k, 20, 64, 110), Color("#26101f"))
	draw_style_box(Tema.marco(), Rect2(4, 149, 312, 31)); var q := 2 if _menu and _menu.i in [2, 3] else 0; var y := 151.0
	for l in Tema.lineas(Catalogo.ficha("duelista", _gente[i[q]]).texto, 292): Tema.escribe(self, l, Vector2(14, y), Tema.HUESO); y += 13

class Controles extends Control:
	signal cerrado
	func _ready() -> void: set_anchors_preset(PRESET_FULL_RECT)
	func _unhandled_input(e: InputEvent) -> void:
		if e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton): get_viewport().set_input_as_handled(); Sonido.suena("atras", -14); cerrado.emit()
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(-500, -500, 1320, 1180), Color(0.03, 0.02, 0.05, 0.7)); draw_style_box(Tema.marco(), Rect2(16, 6, 288, 168)); Tema.escribe(self, "Cómo se pelea", Vector2(28, 9), Tema.SANGRE, Tema.gotica(), 21); var y := 34.0
		for l in [["pegar", "golpe rápido. Si lo mantienes, fuerte"], ["cubrirse", "bloquear. Justo a tiempo, lo paras"], ["saltar", "esquivar hacia donde te muevas"], ["correr", "correr, para alejarte o acercarte"], ["pensar", "pensar: el tiempo casi se para"], ["vista", "cambiar de vista"]]:
			var t := Ajustes.tecla(l[0]); Tema.escribe(self, t, Vector2(28, y), Tema.SANGRE); Tema.escribe(self, l[1], Vector2(92, y), Tema.HUESO); y += 14
		for l in Tema.lineas("Pegar y esquivar gastan aire: sin aire no hay golpe. Empujar a alguien contra una pared o un mueble lo deja vendido un momento.", 262): Tema.escribe(self, l, Vector2(28, y + 3), Tema.GRIS); y += 13
