class_name Creacion
extends Control
## ¿Quién eres? Nombre, aspecto y arquetipo opcional.
signal terminado(ficha: Dictionary)
const NOMBRES := ["Alex", "Rafa", "Lola", "Noa", "Curro", "Ángel", "Sol", "Lucía", "Azahara", "Dani", "Mar", "Julián"]
const OPC := {
	"cuerpo": [["Mujer", "f"], ["Hombre", "m"]],
	"cara": [["1", 0], ["2", 1], ["3", 2], ["4", 3], ["5", 4]],
	"pelo": [["Corto", "corto"], ["Rapado", "rapado"], ["Rizado", "rizado"], ["Media melena", "media"], ["Largo", "largo"], ["Coleta", "coleta"], ["Moño", "mono"], ["Cresta", "cresta"], ["Calva", "calvo"]],
	"color_pelo": [["Negro", "#241a2c"], ["Castaño", "#4a2a20"], ["Castaño claro", "#6b4a30"], ["Rojo", "#7a1626"], ["Rubio sucio", "#9a7440"], ["Verde", "#22583c"], ["Ceniza", "#857f8c"], ["Canas", "#c9c4b8"]],
	"piel": [["Clara", "#e6bda6"], ["Tostada", "#cf9f7c"], ["Morena", "#a8744e"], ["Oscura", "#6e4630"]],
	"talla": [["Mediana", 1.0], ["Alta", 1.045], ["Muy alta", 1.085], ["Muy baja", 0.915], ["Baja", 0.955]],
	"grosor": [["Normal", 0.0], ["Fuerte", 0.018], ["Grande", 0.04], ["Delgada", -0.015]],
	"torso": [["Abrigo", "abrigo"], ["Cazadora", "cazadora"], ["Anorak", "plumas"], ["Sudadera", "sudadera"], ["Jersey", "jersey"]],
	"abrigo": [["Cuero negro", "#332d3c"], ["Burdeos", "#5a1826"], ["Verde militar", "#3c4630"], ["Gris", "#565763"], ["Azul noche", "#253254"], ["Camel", "#8a6a44"]],
	"camisa": [["Roja", "#8a1c2a"], ["Negra", "#1e1a26"], ["Blanca", "#c9c0b4"], ["Morada", "#5a2d68"], ["Verde", "#3f5d4a"]],
	"piernas": [["Vaquero", "vaquero"], ["Pantalón", "pantalon"], ["Chándal", "chandal"], ["Falda", "falda"]],
	"pantalon": [["Azul", "#2c3656"], ["Negro", "#232129"], ["Gris", "#55555f"], ["Marrón", "#4f3f33"]],
	"pies": [["Zapatos", "zapatos"], ["Zapatillas", "zapatillas"], ["Botas", "botas"]],
	"extras": [["Nada", []], ["Gafas", ["gafas"]], ["Gorro", ["gorro"]], ["Bufanda", ["bufanda"]], ["Mochila", ["mochila"]], ["Bolso", ["bolso"]]]}
const ROTULO := {"cuerpo": "Cuerpo", "cara": "Cara", "pelo": "Pelo", "color_pelo": "Color de pelo", "piel": "Piel", "talla": "Estatura", "grosor": "Complexión", "torso": "Ropa de calle", "abrigo": "De color", "camisa": "Camiseta", "piernas": "Abajo", "pantalon": "De color", "pies": "Calzado", "extras": "Además"}
var nombre := "Alex"
var sel := {}
var arq := 0
var _arqs: Array = []
var _menu: Menu
var _escribe := false
var _retrato: Retrato

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); for k in OPC: sel[k] = 0
	_retrato = Retrato.pon(self, aspecto(), Rect2(222, 18, 82, 120), 2.35); _retrato.gira = 0.12
	for a in Catalogo.todas("arquetipo"): _arqs.append(a)
	_arqs.sort_custom(func(a: String, b: String) -> bool: return Catalogo.ficha("arquetipo", a).orden < Catalogo.ficha("arquetipo", b).orden)
	var ops := [{"t": "Nombre", "valor": func() -> String: return nombre + ("_" if _escribe else ""), "cambia": func(d: int) -> void: nombre = NOMBRES[posmod(NOMBRES.find(nombre) + d, NOMBRES.size())]}]
	for k in sel: ops.append({"t": ROTULO[k], "valor": func() -> String: return OPC[k][sel[k]][0], "cambia": func(d: int) -> void: sel[k] = posmod(sel[k] + d, OPC[k].size())})
	ops.append({"t": "Pasado", "valor": func() -> String: return Catalogo.ficha("arquetipo", _arqs[arq]).nombre, "cambia": func(d: int) -> void: arq = posmod(arq + d, _arqs.size())})
	ops.append({"t": "Despertar"})
	_menu = Menu.abrir(self, ops, Vector2(6, 2), {"titulo": "¿Quién eres?", "ancho_fijo": 200, "filas": 7})
	while true:
		var i: int = await _menu.elegido
		if i == -1: terminado.emit({}); return
		if i == 0: _escribe = true; _menu.activo = false
		elif i == ops.size() - 1: terminado.emit(Ficha.crear("jugador", nombre, _arqs[arq], aspecto(), Tiempo.de_fecha("2027-01-01", "07:10"))); return
		else: ops[i].cambia.call(1)

func aspecto() -> Dictionary:
	var r := {}
	for k in sel: r[k] = OPC[k][sel[k]][1]
	return r

func _input(e: InputEvent) -> void:
	if not _escribe or not (e is InputEventKey or e is InputEventJoypadButton) or not e.pressed: return
	get_viewport().set_input_as_handled()
	if e is InputEventJoypadButton or e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		_escribe = false
		if nombre.strip_edges() == "": nombre = NOMBRES[0]
		nombre = nombre.strip_edges()
		await get_tree().process_frame
		_menu.activo = true
	elif e.keycode == KEY_BACKSPACE: nombre = nombre.left(-1)
	elif e.unicode >= 32 and nombre.length() < 12 and Tema.letra().has_char(e.unicode): nombre += char(e.unicode)

func _process(_d: float) -> void: _retrato.viste(aspecto()); queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-500, -500, 1320, 1180), Color(0.03, 0.02, 0.05, 0.55))
	draw_style_box(Tema.marco(), Rect2(214, 10, 98, 136))
	draw_rect(Rect2(222, 18, 82, 120), Color("#26101f"))
	draw_style_box(Tema.marco(), Rect2(6, 149, 308, 28))
	var t: String = Catalogo.ficha("arquetipo", _arqs[arq]).texto
	if _menu and _menu.i == 0: t = "Escribe el nombre y pulsa Intro." if _escribe else "Izquierda y derecha: nombres sugeridos. %s: escribir el tuyo." % Ajustes.tecla("actuar")
	Tema.escribe(self, t, Vector2(16, 156), Tema.HUESO)
