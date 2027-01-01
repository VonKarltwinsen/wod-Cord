class_name MapaVista
extends Node2D
## Dibuja un mapa: casillas, muebles, luces, lluvia, fondo y los vecinos presentes.
const C := MapaDatos.C
static var _tiles: TileSet
static var _idx: Dictionary
static var _piezas: Dictionary
var datos: MapaDatos
var capa: TileMapLayer
var orden := Node2D.new()        # lo que se ordena por profundidad: personajes y muebles
var ambiente := CanvasModulate.new()
var fondo: FondoCiudad
var vecinos := {}                # id -> Actor
var _conds: Array = []           # [nodo, condiciones]
var _luces: Array = []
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

static func existe_pieza(n: String) -> bool:
	pieza("cama"); return _piezas.has(n)

func _init(d: MapaDatos) -> void:
	datos = d

func _ready() -> void:
	if _tiles == null:
		_idx = Catalogo.leer_json("res://art/casillas.json")
		_tiles = TileSet.new(); _tiles.tile_size = Vector2i(C, C)
		var s := TileSetAtlasSource.new(); s.texture = load("res://art/casillas.png"); s.texture_region_size = Vector2i(C, C)
		for k in _idx: s.create_tile(Vector2i(_idx[k][0], _idx[k][1]))
		_tiles.add_source(s, 0)
	if datos.ficha.has("fondo"):
		fondo = FondoCiudad.new(); fondo.z_index = -10; fondo.position = Vector2(datos.ficha.fondo[0], datos.ficha.fondo[1]); add_child(fondo)
	capa = TileMapLayer.new(); capa.tile_set = _tiles; capa.z_index = -5; add_child(capa)
	pintar(Rect2i(0, 0, datos.ancho, datos.alto))
	orden.y_sort_enabled = true; add_child(orden)
	add_child(ambiente)
	for o in datos.ficha.objetos: _objeto(o)
	for l in datos.ficha.get("luces", []): _luz(l)
	_sombras()
	Avisos.minuto_cambiado.connect(_minuto)
	Avisos.hecho_cambiado.connect(func(_k: String) -> void: refrescar())
	refrescar()
	_poner_vecinos(true)

func pintar(r: Rect2i) -> void:
	## Por trozos: en los mapas grandes de la ciudad se pintará solo lo que rodea a la cámara.
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
		var n := datos.casilla(Vector2i(x, y))
		if n != "": capa.set_cell(Vector2i(x, y), 0, Vector2i(_idx[n][0], _idx[n][1]))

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
	var noche := Color(datos.ficha.get("noche", "#47405f")); var dia := Color(datos.ficha.get("dia", "#a7a2ad")); var alba := Color("#6f5a72")
	ambiente.color = noche.lerp(alba, smoothstep(-9, -1, alt)).lerp(dia, smoothstep(-1, 12, alt))
	for l in _luces:
		if l[1] == "sol": l[0].energy = l[2] * smoothstep(-5, 10, alt); l[0].color = Color("#ff9a6b").lerp(Color("#dfe2ea"), smoothstep(0, 14, alt))
	if fondo: fondo.ajustar(alt, Tiempo.hora(), Tiempo.llueve(), Tiempo.luna())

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
	var puerta := Vector2i(datos.ficha.entrada_vecinos[0], datos.ficha.entrada_vecinos[1]) if datos.ficha.has("entrada_vecinos") else Vector2i.ZERO
	for id in hay:
		if vecinos.has(id): continue
		var b: Dictionary = hay[id]
		var a := Actor.new(self, Poblacion.ficha(id).aspecto)
		var sitio := Vector2i(b.casilla[0], b.casilla[1])
		a.ficha_id = id; a.nombre = Poblacion.ficha(id).nombre; a.habla = Poblacion.ficha(id).dialogo
		orden.add_child(a); vecinos[id] = a
		a.colocar(sitio if de_golpe else puerta, b.get("mira", "abajo"))
		a.puesto = sitio; a.ronda = int(b.get("ronda", 0))
	for id in vecinos.keys():
		if not hay.has(id):
			if de_golpe or not datos.ficha.has("entrada_vecinos"): vecinos[id].queue_free(); vecinos.erase(id)
			else: vecinos[id].puesto = puerta; vecinos[id].se_va = true

func actor_en(c: Vector2i) -> Actor:
	for a in orden.get_children():
		if a is Actor and (a.casilla == c or a.destino == c): return a
	return null

func quitar(a: Actor) -> void:
	vecinos.erase(a.ficha_id); a.queue_free()
