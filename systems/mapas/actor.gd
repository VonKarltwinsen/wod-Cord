class_name Actor
extends Node2D
## Cuerpo en el mapa de cualquier persona, jugador incluido. Se mueve casilla a casilla en cuatro direcciones.
const DIR := {"abajo": Vector2i.DOWN, "arriba": Vector2i.UP, "izquierda": Vector2i.LEFT, "derecha": Vector2i.RIGHT}
const ANDAR := 0.23
const CORRER := 0.13
static var _ropero := {}         # aspecto -> textura ya teñida (se comparte entre personas iguales)
var mapa: MapaVista
var aspecto: Dictionary
var casilla := Vector2i.ZERO
var destino := Vector2i.ZERO
var mira := "abajo"
var moviendo := false
var ficha_id := ""
var nombre := ""
var habla := ""
var puesto := Vector2i(-1, -1)   # adónde quiere ir un vecino
var ronda := 0                   # casillas que pasea alrededor de su puesto
var se_va := false
var quieto := false              # conversando
var _dur := ANDAR
var _t := 0.0
var _ciclo := 0
var _espera := 0.0
var _s := Sprite2D.new()

func _init(m: MapaVista, a: Dictionary) -> void:
	mapa = m; aspecto = a

func _ready() -> void:
	var som := Sprite2D.new(); som.texture = MapaVista.pieza("sombra"); som.position = Vector2(8, -2); add_child(som)
	_s.texture = vestir(aspecto); _s.region_enabled = true; _s.centered = false; _s.offset = Vector2(0, -33); add_child(_s)
	_foto()

static func vestir(a: Dictionary) -> ImageTexture:
	var k := JSON.stringify(a)
	if _ropero.has(k): return _ropero[k]
	var im: Image = load("res://art/personajes/cuerpo.png").get_image().duplicate()
	var pelo: Image = load("res://art/personajes/pelo_%s.png" % a.pelo).get_image()
	im.convert(Image.FORMAT_RGBA8); pelo = pelo.duplicate(); pelo.convert(Image.FORMAT_RGBA8)
	im.blend_rect(pelo, Rect2i(0, 0, 64, 96), Vector2i.ZERO)
	var claves: Dictionary = Catalogo.leer_json("res://art/personajes/claves.json")
	var cambio := {}
	# cada prenda es una rampa: [claves, color base]
	for par in [["sS", "piel", [1.0, 0.74]], ["CcD", "abrigo", [1.0, 1.5, 0.6]], ["tT", "camisa", [1.0, 0.64]], ["Hh", "color_pelo", [1.0, 1.7]], ["pP", "pantalon", [1.0, 0.66]]]:
		if not a.has(par[1]): continue
		for i in par[0].length():
			var b := Color(a[par[1]]); var f: float = par[2][i]
			cambio[Color(claves[par[0][i]]).to_rgba32()] = Color(minf(b.r * f, 1), minf(b.g * f, 1), minf(b.b * f, 1))
	for y in 96: for x in 64:
		var c := im.get_pixel(x, y)
		if c.a > 0 and cambio.has(c.to_rgba32()): im.set_pixel(x, y, cambio[c.to_rgba32()])
	_ropero[k] = ImageTexture.create_from_image(im)
	return _ropero[k]

func colocar(c: Vector2i, hacia := "") -> void:
	casilla = c; destino = c; moviendo = false
	if hacia != "": mira = hacia
	position = Vector2(c * MapaDatos.C) + Vector2(0, MapaDatos.C)
	_foto()

func mirar(d: String) -> void:
	mira = d; _foto()

func libre(c: Vector2i) -> bool:
	return mapa.datos.pisable(c) and mapa.actor_en(c) == null

func mover(d: String, corriendo := false) -> bool:
	if moviendo: return false
	mira = d
	var c: Vector2i = casilla + DIR[d]
	if not libre(c): _foto(); return false
	destino = c; moviendo = true; _t = 0.0; _dur = CORRER if corriendo else ANDAR
	_ciclo = (_ciclo + 1) % 2
	return true

func _process(d: float) -> void:
	if moviendo:
		_t += d
		var k := minf(_t / _dur, 1.0)
		position = (Vector2(casilla).lerp(Vector2(destino), k) * MapaDatos.C + Vector2(0, MapaDatos.C)).round()
		if k >= 1.0: casilla = destino; moviendo = false
	elif puesto.x >= 0 and not quieto: _rutina(d)
	_foto()

func _rutina(d: float) -> void:
	_espera -= d
	if _espera > 0: return
	if casilla != puesto and (se_va or ronda == 0 or casilla.distance_squared_to(puesto) > ronda * ronda):
		var c := mapa.datos.camino(casilla, puesto)
		if c.size() > 1 and not mover(DIR.find_key(c[1] - casilla)): _espera = 0.6
	elif se_va: mapa.quitar(self)
	elif ronda > 0:
		_espera = randf_range(0.5, 2.2)
		mover(DIR.keys().pick_random())

func _foto() -> void:
	var fila: int = {"abajo": 0, "arriba": 1, "izquierda": 2, "derecha": 2}[mira]
	var col := 0
	if moviendo and _t / _dur < 0.6: col = 1 if _ciclo == 0 else 3
	_s.region_rect = Rect2(col * 16, fila * 32, 16, 32)
	_s.flip_h = mira == "derecha"
