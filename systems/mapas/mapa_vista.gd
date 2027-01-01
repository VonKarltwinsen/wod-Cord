class_name MapaVista
extends Node2D
## Dibuja un mapa: casillas, muebles, luces, lluvia, fondo y los vecinos presentes.
const C := MapaDatos.C
static var _tiles: TileSet
static var _idx: Dictionary
static var _piezas: Dictionary
static var _hoja: Image
var datos: MapaDatos
var capa: TileMapLayer
var edificios: Edificios         # fachadas y ventanas, si es un mapa de exterior
var trafico: Trafico
var lluvia: Lluvia
var orden := Node2D.new()        # lo que se ordena por profundidad: personajes y muebles
var ambiente := CanvasModulate.new()
var fondo: FondoCiudad
var jugador: Actor
var vecinos := {}                # id -> Actor
var _pasaron := {}               # id -> bloque de rutina en el que ya salió de aquí
var _conds: Array = []           # [nodo, condiciones]
var _luces: Array = []
var _halo: PointLight2D
var _anim: Array = []
var _t := 0.0

static func pieza(n: String, f := 0, total := 1) -> AtlasTexture:
	if _piezas.is_empty(): _piezas = Catalogo.leer_json("res://art/objetos.json")
	var r: Array = _piezas[n]
	var a := AtlasTexture.new()
	a.atlas = load("res://art/objetos.png")
	var w := float(r[2]) / total
	a.region = Rect2(r[0] + w * f, r[1], w, r[3])
	return a

static func hoja() -> Image:
	if _hoja == null: _hoja = load("res://art/objetos.png").get_image()
	return _hoja

static func existe_pieza(n: String) -> bool:
	pieza("cama"); return _piezas.has(n)

func _init(d: MapaDatos) -> void:
	datos = d

func _ready() -> void:
	if _tiles == null:
		_idx = Catalogo.leer_json("res://art/casillas.json")
		_tiles = TileSet.new(); _tiles.tile_size = Vector2i(C, C)
		var s := TileSetAtlasSource.new(); s.texture = load("res://art/casillas.png"); s.texture_region_size = Vector2i(C, C)
		for k in _idx:
			var at := Vector2i(_idx[k][0], _idx[k][1])
			if k.begins_with("suelo/agua/"):                # un solo azulejo animado de cuatro fotogramas seguidos
				if not k.ends_with("/0"): continue
				s.create_tile(at); s.set_tile_animation_frames_count(at, 4)
				for f in 4: s.set_tile_animation_frame_duration(at, f, 0.45)
			elif not s.has_tile(at): s.create_tile(at)          # lo repetido comparte casilla
		_tiles.add_source(s, 0)
	if datos.ficha.has("fondo"):
		fondo = FondoCiudad.new(); fondo.tipo = datos.ficha.get("vista", "barrio"); fondo.z_index = -10; fondo.position = Vector2(datos.ficha.fondo[0], datos.ficha.fondo[1]); add_child(fondo)
	capa = TileMapLayer.new(); capa.tile_set = _tiles; capa.z_index = -5; add_child(capa)
	if datos.ficha.get("exterior", false):
		edificios = Edificios.new(_tiles, _idx); edificios.z_index = -5; add_child(edificios)
		for e in datos.ficha.get("edificios", []): edificios.levantar(e)
		lluvia = Lluvia.new(); add_child(lluvia)
	pintar(Rect2i(0, 0, datos.ancho, datos.alto))
	orden.y_sort_enabled = true; add_child(orden)
	add_child(ambiente)
	for o in datos.ficha.objetos: _objeto(o)
	for l in datos.ficha.get("luces", []): _luz(l)
	if datos.ficha.has("trafico"): trafico = Trafico.new(self); add_child(trafico)
	if edificios == null: _sombras()
	Avisos.minuto_cambiado.connect(_minuto)
	Avisos.hecho_cambiado.connect(func(_k: String) -> void: refrescar())
	refrescar()
	_poner_vecinos(true)

func pintar(r: Rect2i) -> void:
	## Por trozos: cuando la ciudad crezca se pintará solo lo que rodea a la cámara.
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
		var n := datos.casilla(Vector2i(x, y))
		if n != "": capa.set_cell(Vector2i(x, y), 0, Vector2i(_idx[n][0], _idx[n][1]))
		var b := datos.orla(Vector2i(x, y))
		if b != "" and edificios: edificios.orla.set_cell(Vector2i(x, y), 0, Vector2i(_idx[b][0], _idx[b][1]))

func _objeto(o: Dictionary) -> void:
	var n: int = int(o.get("fotos", 1))
	var s := Sprite2D.new()
	s.centered = false
	s.texture = pieza(o.t, 0, n)
	s.offset = Vector2(0, -s.texture.get_height())
	var base := Vector2(o.x * C + o.get("dx", 0), (o.y + 1) * C + o.get("dy", 0))
	match o.get("capa", "normal"):
		"suelo": s.position = base; s.z_index = -4; add_child(s)
		"pared": s.position = base; s.z_index = -3; add_child(s)
		"encima":                       # apoyado sobre otro mueble: comparte su profundidad
			s.position = Vector2(base.x, (o.y + 1) * C + 0.5); s.offset.y += o.get("dy", 0); orden.add_child(s)
		_: s.position = base; orden.add_child(s)
	if o.get("espejo", false): s.flip_h = true
	if o.get("capa", "") == "techo": s.z_index = 5
	if o.get("brilla", false):
		var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; s.material = m
	if o.has("tinte"): s.modulate = Color(o.tinte)
	if o.has("si"): _conds.append([s, o.si])
	if n > 1: _anim.append([s, o.t, n, float(o.get("ritmo", 4))])

func _luz(l: Dictionary) -> void:
	var p := PointLight2D.new()
	p.texture = load("res://art/interfaz/%s.png" % l.t)
	p.position = Vector2(l.x * C, l.y * C)
	p.color = Color(l.get("color", "#ffffff")); p.energy = l.get("energia", 1.0)
	p.range_z_min = -6; p.range_z_max = 10
	p.shadow_enabled = l.get("sombra", true); p.shadow_color = Color(0, 0, 0, 1)
	add_child(p)
	_luces.append([p, l.get("anim", "fija"), p.energy, _luces.size() * 1.7])
	if l.has("si"): _conds.append([p, l.si])

func _sombras() -> void:
	## Los remates de muro cortan la luz: cada lámpara ilumina su habitación.
	for y in datos.alto:
		var x := 0
		while x < datos.ancho:
			if datos.casilla(Vector2i(x, y)).begins_with("remate"):
				var x0 := x
				while x < datos.ancho and datos.casilla(Vector2i(x, y)).begins_with("remate"): x += 1
				var oc := LightOccluder2D.new(); var pol := OccluderPolygon2D.new()
				var r := Rect2(x0 * C, y * C, (x - x0) * C, C)
				pol.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
				oc.occluder = pol; add_child(oc)
			else: x += 1

func refrescar() -> void:
	for c in _conds: c[0].visible = Narrativa.cumple(c[1])
	var alt := Tiempo.altura_sol()
	var noche := Color(datos.ficha.get("noche", "#47405f")); var dia := Color(datos.ficha.get("dia", "#a7a2ad")); var alba := Color(datos.ficha.get("alba", "#6f5a72"))
	ambiente.color = noche.lerp(alba, smoothstep(-9, -1, alt)).lerp(dia, smoothstep(-1, 12, alt))
	for l in _luces:
		if l[1] == "sol": l[0].energy = l[2] * smoothstep(-5, 10, alt); l[0].color = Color("#ff9a6b").lerp(Color("#dfe2ea"), smoothstep(0, 14, alt))
	if _halo: _halo.visible = ambiente.color.v < 0.55
	if edificios: edificios.ajustar(Tiempo.hora(), Tiempo.minuto / 1440, Tiempo.es_de_noche())
	if lluvia: lluvia.visible = Tiempo.llueve()
	if fondo: fondo.ajustar(alt, Tiempo.hora(), Tiempo.llueve(), Tiempo.luna())

func cerca(p: Vector2) -> void:
	## Lo que queda lejos de la cámara no se calcula.
	if edificios == null: return
	var m := Vector2(get_viewport().size) / 2; lluvia.position = (p - m).floor()
	for l in _luces: l[0].enabled = absf(l[0].position.x - p.x) < m.x + 110 and absf(l[0].position.y - p.y) < m.y + 110

func alumbrar() -> void:
	## Claridad mínima alrededor del jugador: en lo oscuro hay que intuir, no quedarse a ciegas.
	var l := PointLight2D.new(); l.texture = load("res://art/interfaz/luz_grande.png"); l.color = Color("#b9c4e0"); l.energy = 0.3; l.position = Vector2(8, -12); l.range_z_min = -6; l.range_z_max = 10
	jugador.add_child(l); _halo = l; refrescar()

func _process(d: float) -> void:
	_t += d
	for l in _luces:
		match l[1]:
			"vela": l[0].energy = l[2] * (0.86 + 0.14 * sin(_t * 9.0 + l[3]) * sin(_t * 5.3 + l[3]))
			"tele": l[0].energy = l[2] * (0.75 + 0.25 * sin(floorf(_t * 7.0) * 12.9))
			"neon":
				var k := fmod(_t + l[3], 7.0)
				l[0].energy = l[2] * (0.25 if (k > 6.1 and k < 6.25) or (k > 6.4 and k < 6.75) else 1.0)
	for a in _anim:
		var f := int(_t * a[3]) % int(a[2])
		if a[0].get_meta("f", 0) != f:
			a[0].set_meta("f", f); a[0].texture = pieza(a[1], f, a[2])

# --- vecinos ---
func _minuto(antes: int, ahora: int) -> void:
	refrescar()
	_poner_vecinos(ahora - antes > 5)

func _poner_vecinos(de_golpe: bool) -> void:
	var hay := Poblacion.presentes(datos.id, Tiempo.minuto)
	for id in hay:
		var b: Dictionary = hay[id]; var de_paso: bool = b.get("de_paso", false)
		var sale := _puerta(id, b.get("sale", ""))
		var sitio := sale if de_paso else Vector2i(b.casilla[0], b.casilla[1])
		if vecinos.has(id):                            # sigue aquí, pero quizá le toca estar en otro sitio
			var v: Actor = vecinos[id]
			if v.puesto != Vector2i(-1, -1): v.puesto = sitio; v.ronda = int(b.get("ronda", 0)); v.se_va = de_paso; v.bloque = b; v.salida = sale
			continue
		if is_same(_pasaron.get(id), b): continue      # ya ha cruzado y se ha ido
		var entra := _puerta(id, b.get("entra", ""))
		var donde := entra
		if de_golpe or entra.x < 0:
			donde = sitio
			if de_paso:                                # va a medio camino
				var c := datos.camino(entra, sale); var h := fposmod(Tiempo.hora() - b.desde, 24.0)
				if c.is_empty() or h * 60 > c.size() * 0.27: _pasaron[id] = b; continue
				donde = c[clampi(int(h * 60 / 0.27), 0, c.size() - 1)]
		var f := Poblacion.ficha(id); var a := Actor.new(self, f.aspecto)
		a.ficha_id = id; a.nombre = f.nombre; a.habla = f.dialogo
		orden.add_child(a); vecinos[id] = a
		a.colocar(donde, b.get("mira", "abajo"))
		a.puesto = sitio; a.ronda = int(b.get("ronda", 0)); a.se_va = de_paso; a.bloque = b; a.salida = sale
	for id in vecinos.keys():
		if not hay.has(id):
			var v: Actor = vecinos[id]
			if de_golpe or v.salida.x < 0: v.queue_free(); vecinos.erase(id)
			else: v.puesto = v.salida; v.se_va = true

func _puerta(id: String, cual := "") -> Vector2i:
	## Por dónde entra y sale cada vecino: la que diga su rutina, la suya si la tiene en este mapa, o la común.
	var e: Dictionary = datos.ficha.entradas
	if cual == "": cual = Poblacion.ficha(id).get("puerta", "")
	var p: Array = e[cual] if e.has(cual) else datos.ficha.get("entrada_vecinos", [-1, -1])
	return Vector2i(p[0], p[1])

func actor_en(c: Vector2i) -> Actor:
	if jugador and (jugador.casilla == c or jugador.destino == c): return jugador
	for a in vecinos.values():
		if a.casilla == c or a.destino == c: return a
	return null

func quitar(a: Actor) -> void:
	_pasaron[a.ficha_id] = a.bloque; vecinos.erase(a.ficha_id); a.queue_free()
