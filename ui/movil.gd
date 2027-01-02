class_name Movil
extends Control
## El teléfono, en la mano. Aquí están el aparato, la mano que lo sujeta, la barra de estado y los botones; cada app vive en ui/movil/.
## La pantalla mide 168x332 y se amplía un número entero de veces, aparte de los menús: así caben un móvil entero de pie y letra nítida.
## Mientras lo miras el mundo sigue, a ritmo de reloj de verdad. Si pasa algo gordo, el móvil se guarda solo.
signal cerrado
const CRISTAL := Vector2(168, 332)
const MARCO := 6.0
const MANO := Vector2(-30, 150)           # de dónde salen los dibujos de la mano (tools/arte_movil.py)
const APPS := [["guasa", "Guasa"], ["navega", "Navega"], ["mapas", "Mapas"], ["camara", "Cámara"], ["fotos", "Fotos"], ["linterna", "Linterna"], ["calendario", "Calendario"], ["tiempo", "Tiempo"], ["notas", "Notas"], ["w:corrala", "Corrala"], ["w:persiana", "Persiana"], ["w:trastero", "Trastero"]]
const ICONOS := ["guasa", "navega", "camara", "mapas", "linterna", "calendario", "notas", "fotos", "tiempo", "ajustes"]
const DIBUJO := preload("res://art/interfaz/movil_iconos.png")
const DETRAS := [preload("res://art/interfaz/movil_manga.png"), preload("res://art/interfaz/movil_mano.png")]
const DEDOS := preload("res://art/interfaz/movil_dedos.png")
var gps: Gps
var app: AppMovil
var activo := true
var lienzo: SubViewport                   # en primera persona, la pantalla se pinta aquí y el aparato es de verdad (systems/vista3d/manos3d.gd)
var _a := Control.new()                   # el aparato, a su escala
var _cristal := Control.new()
var _barra := Control.new()
var _dedos := Control.new()
var _alza := 0.0                          # cuánto ha subido la mano: 0, en el bolsillo
var _pulsa := Vector2i.ZERO               # dirección apretada, y cuánto lleva
var _lleva := 0.0
var _abre := ""
var _dedo := Vector2.INF                  # dónde empezó el toque
var _roza := 0.0

func _init(g: Gps, abre := "") -> void: gps = g; _abre = abre

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	for c: Control in [_a, _cristal, _barra, _dedos]: c.mouse_filter = MOUSE_FILTER_IGNORE
	_a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; _a.draw.connect(_aparato); add_child(_a)
	_cristal.position = Vector2(MARCO, MARCO); _cristal.size = CRISTAL; _cristal.clip_contents = true; _a.add_child(_cristal)
	if Juego.i.ojos.activa: _a.visible = false; lienzo = SubViewport.new(); lienzo.disable_3d = true; lienzo.render_target_update_mode = SubViewport.UPDATE_ALWAYS; lienzo.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST; add_child(lienzo); _a.remove_child(_cristal); _cristal.position = Vector2.ZERO; lienzo.add_child(_cristal)
	_barra.size = CRISTAL; _barra.z_index = 1; _barra.draw.connect(_estado); _cristal.add_child(_barra)
	_dedos.draw.connect(_delante); _a.add_child(_dedos)
	_coloca(); inicio()
	if _abre: abrir(_abre)

# --- qué se ve
func inicio() -> void: _pon(InicioMovil.new())

func abrir(cual: String, con := {}) -> void:
	match cual:
		"guasa": _pon(GuasaMovil.new(con.get("id", ""), con.get("sin", "")))
		"navega": _pon(NavegaMovil.new(con.get("va", "")))
		"mapas": _pon(MapaMovil.new())
		"camara": _pon(CamaraMovil.new())
		"fotos": _pon(FotosMovil.new())
		"calendario": _pon(CalendarioMovil.new())
		"tiempo": _pon(TiempoMovil.new())
		"notas": _pon(NotasMovil.new())
		"linterna": Juego.i.encender_linterna()
		_: if cual.begins_with("w:"): abrir("navega", {"va": cual.substr(2)})

func _pon(a: AppMovil) -> void:
	if app: app.cierra(); app.hide(); app.queue_free()
	app = a; a.m = self; a.size = CRISTAL; a.clip_contents = true; a.mouse_filter = MOUSE_FILTER_IGNORE; _cristal.add_child(a); _cristal.move_child(a, 0)

func atras() -> void:
	if app.atras(): Sonido.suena("atras", -18); return
	if app is InicioMovil: guardar()
	else: Sonido.suena("atras", -18); inicio()

func guardar() -> void:
	## De vuelta al bolsillo.
	if not activo: return
	activo = false; app.cierra(); Sonido.suena("atras", -14); cerrado.emit()

# --- manos
func _process(d: float) -> void:
	_alza = move_toward(_alza, 1.0 if activo else 0.0, d * (5.0 if lienzo == null else 3.4)); _coloca()
	if activo: _dirige(d)
	for c: Control in [self, _a, _barra, _dedos]: c.queue_redraw()

func _dirige(d: float) -> void:
	## Las flechas, la cruceta o la palanca: un paso al pulsar y, si se mantiene, varios seguidos.
	var v := Vector2i(Vector2(Input.get_axis("izquierda", "derecha"), Input.get_axis("arriba", "abajo")).snapped(Vector2.ONE)) if app.teclado == null or not app.teclado.escribiendo() else Vector2i.ZERO
	if app.libre(Input.get_vector("izquierda", "derecha", "arriba", "abajo", 0.25), d): return
	if v != _pulsa:
		_pulsa = v; _lleva = 0.0
		if v: app.mueve(v)
	elif v:
		_lleva += d
		if _lleva > 0.36: _lleva -= 0.07; app.mueve(v)

func _unhandled_input(e: InputEvent) -> void:
	if not activo: return
	if e is InputEventMouse: _raton(e); return
	if app.teclado and app.teclado.tecla(e): get_viewport().set_input_as_handled(); return
	for a: String in ["actuar", "correr", "vista", "acercar", "alejar", "atras", "menu", "movil"]:
		if not e.is_action_pressed(a): continue
		get_viewport().set_input_as_handled(); if e.is_echo(): return
		match a:
			"movil": guardar()
			"atras": atras()
			"menu": guardar()
			_: app.pulsa(a)
		return

func _raton(e: InputEventMouse) -> void:
	## El ratón o el dedo en la pantalla de la consola. Arrastrar mueve; tocar, elige.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: get_viewport().set_input_as_handled(); app.pulsa("actuar")
		return
	get_viewport().set_input_as_handled(); var p: Vector2 = _a.get_global_transform_with_canvas().affine_inverse() * e.global_position - Vector2(MARCO, MARCO)
	if e is InputEventMouseMotion:
		if _dedo != Vector2.INF: var r: Vector2 = p - _dedo; _dedo = p; _roza += r.length(); app.arrastra(r)
		elif Rect2(Vector2.ZERO, CRISTAL).has_point(p): app.apunta(p)
	elif e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed: app.rueda(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		elif e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			if Rect2(Vector2.ZERO, CRISTAL).has_point(p): _dedo = p; _roza = 0.0
		elif e.button_index == MOUSE_BUTTON_LEFT and _dedo != Vector2.INF:
			_dedo = Vector2.INF
			if _roza > 5.0: return
			if p.y > CRISTAL.y - AppMovil.PIE: (guardar if app is InicioMovil else inicio).call()
			elif app.cabeza > 0 and p.y < AppMovil.ALTA + app.cabeza and p.x < 22: atras()
			else: app.toca(p)

# --- el aparato
static func aumento(ventana: Vector2) -> float: return maxf(1.0, floorf(ventana.y / (CRISTAL.y + MARCO * 2 + 12)))

func _coloca() -> void:
	var pa := Juego.i.pantalla; var s := aumento(pa.ventana); var tam := (CRISTAL + Vector2(MARCO, MARCO) * 2) * s
	var k := 1.0 - pow(1.0 - _alza, 3.0); var en := Vector2(pa.ventana.x * 0.56 - tam.x / 2.0, (pa.ventana.y - tam.y) / 2.0 + (1.0 - k) * (tam.y + 40.0 * s)).round()
	var fuera := ((pa.ventana - Pantalla.BASE * pa.escala_ui) / 2).floor()
	_rect = Rect2(Vector2(en.x, (pa.ventana.y - tam.y) / 2.0), tam); if lienzo: lienzo.size = Vector2i(CRISTAL * s); _cristal.scale = Vector2.ONE * s; en = _rect.position
	_a.scale = Vector2.ONE * s / pa.escala_ui; _a.position = (en - fuera) / pa.escala_ui

var _rect := Rect2()
func donde() -> Rect2: return _rect          # el aparato ya subido, en puntos de la ventana
func alza() -> float: return _alza

func _luz() -> float: return 1.0 - 0.5 * Luces.ojos        # a oscuras, a la mano la alumbra la propia pantalla

func _aparato() -> void:
	var p := Partida.personaje; var a := Equipo.aspecto(p.aspecto, p.cosas); var l := _luz(); var piel := Color(Persona3D.entero(a).piel); var tela := piel if a.torso == "camiseta" else Color(a.camisa if a.torso == "camisa" else a.abrigo)
	for k in 2: var c: Color = [tela, piel][k]; var t: Texture2D = DETRAS[k]; _a.draw_texture_rect(t, Rect2(MANO, t.get_size() / 2.0), false, Color(c.r * l, c.g * l, c.b * l))
	var r := Rect2(Vector2.ZERO, CRISTAL + Vector2(MARCO, MARCO) * 2)
	for k in 4: var c: Color = [Color("#07080d"), Color("#454a60"), Color("#1a1c28"), Color("#08090e")][k]; var q := r.grow(-k * 0.5); _redondo(_a, q, 11.0 - k * 0.5, Color(c.r * l, c.g * l, c.b * l))
	for y in [70.0, 100.0]: _a.draw_rect(Rect2(r.end.x - 0.5, y, 1.5, 20), Color("#2a2d3c"))

static func _redondo(c: CanvasItem, r: Rect2, n: float, col: Color) -> void:
	c.draw_rect(r.grow_individual(-n, 0, -n, 0), col); c.draw_rect(r.grow_individual(0, -n, 0, -n), col)
	for q in [Vector2(n, n), Vector2(r.size.x - n, n), Vector2(n, r.size.y - n), r.size - Vector2(n, n)]: c.draw_circle(r.position + q, n, col)

func _delante() -> void:
	var c := Color(Persona3D.entero(Equipo.aspecto(Partida.personaje.aspecto, Partida.personaje.cosas)).piel); var l := _luz(); _dedos.draw_texture_rect(DEDOS, Rect2(MANO, DEDOS.get_size() / 2.0), false, Color(c.r * l, c.g * l, c.b * l))

func _estado() -> void:
	## Hora, cobertura y batería, que aquí siempre está llena. Abajo, la raya de volver al inicio. Y las esquinas romas del cristal.
	var c := app.tinta_barra(); var b := _barra
	if app.fondo_barra().a > 0.0: b.draw_rect(Rect2(0, 0, CRISTAL.x, AppMovil.ALTA), app.fondo_barra())
	Tema.escribe(b, Tiempo.hora_texto(), Vector2(9, 0), c, null, 13, false); var x := CRISTAL.x - 23.0
	b.draw_rect(Rect2(x, 4.5, 12, 6), c, false, 0.5); b.draw_rect(Rect2(x + 1.5, 6, 9, 3), c); b.draw_rect(Rect2(x + 12.5, 6, 1, 3), c)
	var bajo: bool = Juego.i.vista != null and Juego.i.vista.datos.id in ["cocheras", "bajada"]
	for k in 4: b.draw_rect(Rect2(x - 15 + k * 3, 9 - k * 1.5, 2, 2 + k * 1.5), c if k < (1 if bajo else 4) else Color(c, 0.3))
	if Juego.i.linterna: b.draw_rect(Rect2(x - 24, 4, 4, 2), Color("#f4d070")); b.draw_rect(Rect2(x - 23, 6, 2, 5), Color("#f4d070"))
	b.draw_rect(Rect2(CRISTAL.x / 2 - 26, CRISTAL.y - 6, 52, 2), Color(c, 0.8))
	for k in 6: var n: float = [6.0, 4.0, 3.0, 2.0, 1.0, 1.0][k]; for q in [Vector2(0, k), Vector2(CRISTAL.x - n, k), Vector2(0, CRISTAL.y - 1 - k), Vector2(CRISTAL.x - n, CRISTAL.y - 1 - k)]: b.draw_rect(Rect2(q, Vector2(n, 1)), Color("#08090e"))

func _draw() -> void:
	## Los botones se dicen fuera del aparato, a la izquierda.
	draw_rect(Rect2(-500, -500, 1320, 1180), Color(0.03, 0.02, 0.05, 0.28 * _alza))
	if not activo or _alza < 0.9: return
	var l := app.ayudas(); var x := _a.position.x - 22.0 * _a.scale.x; var y := 166.0 - l.size() * 13
	for q: Array in l:
		var t := Ajustes.tecla(q[0]); var w := Tema.ancho(t) + 5 + Tema.ancho(q[1]); draw_rect(Rect2(x - w - 4, y + 1, w + 8, 13), Color(0.05, 0.035, 0.075, 0.8))
		Tema.escribe(self, t, Vector2(x - w, y), Tema.SANGRE); Tema.escribe(self, q[1], Vector2(x - Tema.ancho(q[1]), y), Tema.HUESO); y += 14

static func icono(c: CanvasItem, id: String, p: Vector2, lado := 26.0) -> void:
	## El de una app o, para una web, su color y su inicial.
	if id.begins_with("w:"):
		var w := Catalogo.ficha("web", id.substr(2)); var col := Color(w.color); _redondo(c, Rect2(p, Vector2(lado, lado)), 6.0, col); _redondo(c, Rect2(p + Vector2(1, 1), Vector2(lado - 2, lado - 2)), 5.0, col.lightened(0.14)); _redondo(c, Rect2(p + Vector2(1, 3), Vector2(lado - 2, lado - 4)), 5.0, col)
		var t: String = str(w.nombre).replace("La ", "").left(1); c.draw_set_transform(p + Vector2(lado / 2 - Tema.ancho(t, Tema.gotica(), 21) / 2.0, lado / 2 - 11)); Tema.escribe(c, t, Vector2.ZERO, Tema.CLARO, Tema.gotica(), 21); c.draw_set_transform(Vector2.ZERO); return
	c.draw_texture_rect_region(DIBUJO, Rect2(p, Vector2(lado, lado)), Rect2(ICONOS.find(id) * 52, 0, 52, 52))
	if id == "calendario": var t := str(Tiempo.partes(Tiempo.minuto).day); Tema.escribe(c, t, p + Vector2(lado / 2 - Tema.ancho(t) / 2.0, 9), Color("#3a2f38"), null, 13, false)

static func _cabe(t: String, w: int) -> String:
	if Tema.ancho(t) <= w: return t
	while t and Tema.ancho(t + "…") > w: t = t.left(-1)
	return t + "…"
