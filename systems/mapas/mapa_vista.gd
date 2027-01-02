class_name MapaVista
extends Node2D
## Dibuja un mapa: casillas, muebles, luces, lluvia, fondo y los vecinos presentes.
const C := MapaDatos.C
static var _tiles: TileSet
static var _idx: Dictionary
static var _piezas: Dictionary
static var _hoja: Image
var datos: MapaDatos
var fuera := false                # mapa de exterior: fachadas, tráfico, lluvia
var foco := Vector2i.ZERO         # casilla a la que se mira: lo que queda lejos no existe
var alcance := 46                 # hasta dónde hace falta tráfico, en casillas
var _trozos := {}                # trozo -> {nodo, edificios, nodos, conds, luces, anim}
var _cola: Array[Vector2i] = []   # trozos por poner
var trafico: Trafico
var lluvia: Lluvia
var orden := Node2D.new()        # lo que se ordena por profundidad: personajes y muebles
var ambiente := CanvasModulate.new()
var fondo: FondoCiudad
var jugador: Actor
var vecinos := {}                # id -> Actor
var asientos := {}               # Vector3i(banco, número) -> quién lo tiene cogido (Quehacer)
var _pasaron := {}               # id -> minuto en que salió de aquí por su pie
var _halo: PointLight2D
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

static func conjunto() -> void:
	if _tiles: return
	_idx = Catalogo.leer_json("res://art/casillas.json")
	_tiles = TileSet.new(); _tiles.tile_size = Vector2i(C, C)
	var s := TileSetAtlasSource.new(); s.texture = load("res://art/casillas.png"); s.texture_region_size = Vector2i(C, C)
	_tiles.add_source(s, 0)

static func azulejo(n: String) -> Vector2i:
	## Dónde está en la hoja, que ya tiene más de cincuenta mil: se dan de alta al usarse. Todos de golpe eran diez segundos de espera al entrar.
	var at := Vector2i(_idx[n][0], _idx[n][1]); var s := _tiles.get_source(0) as TileSetAtlasSource
	if s.has_tile(at): return at                             # lo repetido comparte casilla
	if n.begins_with("suelo/agua/"):                         # un solo azulejo animado de cuatro fotogramas seguidos
		if n.ends_with("/0"):
			s.create_tile(at); s.set_tile_animation_frames_count(at, 4)
			for f in 4: s.set_tile_animation_frame_duration(at, f, 0.45)
	else: s.create_tile(at)
	return at

func _init(d: MapaDatos, donde := Vector2i.ZERO) -> void:
	datos = d; foco = donde; fuera = d.ficha.get("exterior", false)

func _ready() -> void:
	conjunto()
	if datos.ficha.has("fondo"):
		fondo = FondoCiudad.new(); fondo.tipo = datos.ficha.get("vista", "barrio"); fondo.z_index = -10; fondo.position = Vector2(datos.ficha.fondo[0], datos.ficha.fondo[1]); add_child(fondo)
	orden.y_sort_enabled = true; add_child(orden); add_child(ambiente)
	if fuera: lluvia = Lluvia.new(); add_child(lluvia)
	if datos.grande: cerca(Vector2(foco * C), true)
	else: for q in datos.trozos(datos.region): _poner_trozo(q)
	if datos.ficha.get("trafico", {}).get("rutas", []): trafico = Trafico.new(self); add_child(trafico)
	if not fuera: _sombras()
	Avisos.minuto_cambiado.connect(_minuto)
	Avisos.hecho_cambiado.connect(func(_k: String) -> void: refrescar())
	Cuerpos.cambia.connect(func(_id: String) -> void: poner_tendidos())
	Objetos.cambia.connect(func(m: String, c: Vector2i) -> void: if m == datos.id: _tirado(c))
	refrescar()
	_poner_vecinos(true)

# --- trozos: la ciudad se pinta solo alrededor de la cámara ---
func _poner_trozo(q: Vector2i) -> void:
	var r := Rect2i(q * MapaDatos.T, Vector2i(MapaDatos.T, MapaDatos.T)).intersection(datos.region)
	var t := {"nodo": Node2D.new(), "nodos": [], "conds": [], "luces": [], "anim": [], "edificios": null}; _trozos[q] = t
	var capa := TileMapLayer.new(); capa.tile_set = _tiles; capa.z_index = -6; t.nodo.add_child(capa)
	if fuera: t.edificios = Edificios.new(_tiles, _idx); t.edificios.z_index = -5; t.nodo.add_child(t.edificios)
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
		var c := Vector2i(x, y); var n := datos.casilla(c)
		if n != "": capa.set_cell(c, 0, azulejo(n))
		var b := datos.orla(c)
		if b != "" and fuera: t.edificios.orla.set_cell(c, 0, azulejo(b))
		if fuera: t.edificios.levantar(datos, c)
	add_child(t.nodo); move_child(t.nodo, 0)
	for o in datos.en_trozo(q, "objetos"): _objeto(o, t)
	for l in datos.en_trozo(q, "luces"): _luz(l, t)
	var suelo := Objetos.del_mapa(datos.id)
	for c in suelo: if r.has_point(c): _tirado(c)

var _tirados := {}                # casilla -> dibujo de lo que hay por el suelo
func _tirado(c: Vector2i) -> void:
	## Lo que alguien ha dejado en esa casilla.
	if _tirados.has(c): _tirados[c].queue_free(); _tirados.erase(c)
	var t: Dictionary = _trozos.get(MapaDatos.trozo_de(c.x, c.y), {}); var l: Array = Objetos.suelo(datos.id, c).lista
	if t.is_empty() or l.is_empty(): return
	var n := Node2D.new(); n.position = Vector2(c * C) + Vector2(8, 9); n.z_index = -2; t.nodo.add_child(n); _tirados[c] = n; n.tree_exiting.connect(func() -> void: if _tirados.get(c) == n: _tirados.erase(c))
	n.draw.connect(func() -> void:
		for k in range(maxi(0, l.size() - 4), l.size()): var q := Vector2([0, -5, 4, -2][k % 4], [0, 3, 2, -4][k % 4]); Inventario.icono(n, l[k], q - Vector2(5, 5), 10.0))

func _quitar_trozo(q: Vector2i) -> void:
	for n in _trozos[q].nodos: n.queue_free()
	_trozos[q].nodo.queue_free(); _trozos.erase(q)

func cerca(p: Vector2, todo := false) -> void:
	## Lo que queda lejos de la cámara ni se dibuja ni se calcula. p: centro de la cámara, en píxeles.
	if not fuera: return
	var m := Vector2(get_viewport().size) / 2; lluvia.position = (p - m).floor(); var antes := MapaDatos.trozo_de(foco.x, foco.y); foco = Vector2i((p / C).floor())
	for t in _trozos.values(): for l in t.luces: l[0].enabled = absf(l[0].position.x - p.x) < m.x + 110 and absf(l[0].position.y - p.y) < m.y + 110
	if not datos.grande: return
	var ver := Rect2i(Vector2i(((p - m) / C).floor()) - Vector2i(6, 3), Vector2i((m * 2 / C).ceil()) + Vector2i(12, 29))      # por abajo, más: fachadas y farolas asoman desde su base
	var faltan := datos.trozos(ver if todo else ver.grow(10)).filter(func(q: Vector2i) -> bool: return not _trozos.has(q))
	if faltan:
		var urge := faltan.filter(func(q: Vector2i) -> bool: return ver.intersects(Rect2i(q * MapaDatos.T, Vector2i(MapaDatos.T, MapaDatos.T))))
		for q in (faltan if todo else (urge if urge.size() > 0 else [faltan[0]])): _poner_trozo(q); _al_dia(_trozos[q])
	var sobra := ver.grow(40)
	for q in _trozos.keys(): if not sobra.intersects(Rect2i(q * MapaDatos.T, Vector2i(MapaDatos.T, MapaDatos.T))): _quitar_trozo(q); break
	if not todo and MapaDatos.trozo_de(foco.x, foco.y) != antes: _poner_vecinos(true, false)

func _objeto(o: Dictionary, t: Dictionary) -> void:
	if o.t == "plafon": return                            # cuelga del techo: desde arriba no se ve
	var n: int = int(o.get("fotos", 1))
	var s := Sprite2D.new()
	s.centered = false
	s.texture = pieza(o.t, 0, n)
	s.offset = Vector2(0, -s.texture.get_height())
	var base := Vector2(o.x * C + o.get("dx", 0), (o.y + 1) * C + o.get("dy", 0))
	match o.get("capa", "normal"):
		"suelo": s.position = base; s.z_index = -4; t.nodo.add_child(s)
		"pared": s.position = base; s.z_index = -3; t.nodo.add_child(s)
		"encima":                       # apoyado sobre otro mueble: comparte su profundidad
			s.position = Vector2(base.x, (o.y + 1) * C + 0.5); s.offset.y += o.get("dy", 0); orden.add_child(s); t.nodos.append(s)
		_: s.position = base; orden.add_child(s); t.nodos.append(s)
	if o.get("espejo", false): s.flip_h = true
	if o.get("capa", "") == "techo": s.z_index = 5
	if o.get("brilla", false):
		var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; s.material = m
	if o.has("tinte"): s.modulate = Color(o.tinte)
	if o.has("si"): t.conds.append([s, o.si])
	if n > 1: t.anim.append([s, o.t, n, float(o.get("ritmo", 4))])

func _luz(l: Dictionary, t: Dictionary) -> void:
	var p := PointLight2D.new()
	p.texture = load("res://art/interfaz/%s.png" % l.t); if l.has("radio"): p.texture_scale = float(l.radio) / Luces.RADIO.get(l.t, l.radio)
	p.position = Vector2(l.x * C, l.y * C)
	p.color = Color(l.get("color", "#ffffff")); p.energy = l.get("energia", 1.0)
	p.range_z_min = -6; p.range_z_max = 10
	p.shadow_enabled = l.get("sombra", true); p.shadow_color = Color(0, 0, 0, 1)
	t.nodo.add_child(p)
	t.luces.append([p, l.get("anim", "fija"), p.energy, fposmod(l.x * 1.7 + l.y, 20.0)])
	if l.has("si"): t.conds.append([p, l.si])

func todas_las_luces() -> void:
	## Para las fotos del mapa entero.
	for t in _trozos.values(): for l in t.luces: l[0].enabled = true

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
	var alt := Tiempo.altura_sol(); ambiente.color = Luces.ambiente(datos)
	for t in _trozos.values(): _al_dia(t)
	if _halo: _halo.visible = ambiente.color.v < 0.55
	if lluvia: lluvia.visible = Tiempo.llueve()
	if fondo: fondo.ajustar(alt, Tiempo.hora(), Tiempo.llueve(), Tiempo.luna())

func _al_dia(t: Dictionary) -> void:
	for c in t.conds: c[0].visible = Narrativa.cumple(c[1])
	var alt := Tiempo.altura_sol()
	for l in t.luces:
		if l[1] == "sol": l[0].energy = l[2] * smoothstep(-5, 10, alt); l[0].color = Color("#ff9a6b").lerp(Color("#dfe2ea"), smoothstep(0, 14, alt))
	if t.edificios: t.edificios.ajustar(Tiempo.hora(), Tiempo.minuto / 1440, Tiempo.es_de_noche())

func alumbrar() -> void:
	## Claridad mínima alrededor del jugador: en lo oscuro hay que intuir, no quedarse a ciegas.
	var l := PointLight2D.new(); l.texture = load("res://art/interfaz/luz_grande.png"); l.color = Color("#b9c4e0"); l.energy = 0.3; l.position = Vector2(8, -12); l.range_z_min = -6; l.range_z_max = 10
	jugador.add_child(l); _halo = l; refrescar()
	var li := PointLight2D.new(); li.texture = _cono(); li.color = Color("#e6f2ff"); li.energy = 1.0; li.range_z_min = -6; li.range_z_max = 10; li.visible = false; li.texture_scale = 2.0; jugador.add_child(li); _foco = li

static var _tex_cono: ImageTexture
static func _cono() -> ImageTexture:
	## La luz de una linterna vista desde arriba: sale del centro hacia la derecha.
	if _tex_cono == null:
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128: for x in 128:
			var v := Vector2(x - 63.5, y - 63.5); var r := v.length() / 63.0; var f := (1.0 - smoothstep(0.25, 1.0, r)) * smoothstep(0.80, 0.96, v.normalized().x) * smoothstep(0.02, 0.10, r); im.set_pixel(x, y, Color(1, 1, 1, f))
		_tex_cono = ImageTexture.create_from_image(im)
	return _tex_cono

var _foco: PointLight2D
func alumbra(si: bool) -> void:
	## La linterna del jugador y lo que sus ojos distinguen sin luz.
	if _halo: _halo.energy = lerpf(0.10, 0.42, Luces.ojos)
	if _foco: _foco.visible = si; _foco.position = Vector2(8, -8); _foco.rotation = lerp_angle(_foco.rotation, Vector2(Actor.DIR[jugador.mira]).angle(), 0.2)

func _process(d: float) -> void:
	_t += d
	for t in _trozos.values():
		for l in t.luces:
			if l[1] == "fija" or l[1] == "sol": continue
			match l[1]:
				"vela": l[0].energy = l[2] * (0.86 + 0.14 * sin(_t * 9.0 + l[3]) * sin(_t * 5.3 + l[3]))
				"tele": l[0].energy = l[2] * (0.75 + 0.25 * sin(floorf(_t * 7.0) * 12.9))
				"neon":
					var k := fmod(_t + l[3], 7.0)
					l[0].energy = l[2] * (0.25 if (k > 6.1 and k < 6.25) or (k > 6.4 and k < 6.75) else 1.0)
		for a in t.anim:
			var f := int(_t * a[3]) % int(a[2])
			if a[0].get_meta("f", 0) != f:
				a[0].set_meta("f", f); a[0].texture = pieza(a[1], f, a[2])

# --- vecinos ---
func _minuto(antes: int, ahora: int) -> void:
	refrescar()
	_poner_vecinos(ahora - antes > 5)

var lejos := 72                   # casillas (más en primera persona, que se ve hasta el fondo de la calle): más allá, nadie ocupa sitio ni gasta proceso; su rutina se calcula cuando te acercas
func _lejos(a: Vector2i, b := Vector2i(99999, 0)) -> bool:
	if not datos.grande: return false
	return not (Rect2i(a, Vector2i.ONE) if b.x == 99999 else Rect2i(a, Vector2i.ONE).merge(Rect2i(b, Vector2i.ONE))).grow(lejos).has_point(foco)

const PASO := 0.27                # minutos de juego que se tarda en andar una casilla

static func puntos(b: Dictionary) -> Array[Vector2i]:
	## Los puntos de paso de un trayecto largo, que vienen ya calculados en la ficha.
	var l: Array[Vector2i] = []; var v: Array = b.get("via", [])
	for k in range(0, v.size(), 2): l.append(Vector2i(int(v[k]), int(v[k + 1])))
	return l

func _a_medio_camino(l: Array[Vector2i], b: Dictionary) -> Array:
	## Por dónde va a esta hora quien recorre un trayecto: [casilla, puntos que le quedan]. Vacío si ya ha llegado.
	var anda := fposmod(Tiempo.hora() - float(b.desde), 24.0) * 60.0 / PASO
	for k in l.size() - 1:
		var r := (l[k + 1] - l[k]).abs(); var largo := maxf(r.x, r.y) + 0.42 * minf(r.x, r.y)
		if anda >= largo: anda -= largo; continue
		var c := Vector2i(Vector2(l[k]).lerp(Vector2(l[k + 1]), anda / largo))
		if not _lejos(c):                                  # de cerca, en una casilla de verdad del camino
			var t := datos.camino(l[k], l[k + 1]); if t.size() > 0: c = t[mini(int(t.size() * anda / largo), t.size() - 1)]
		return [c, l.slice(k + 1)]
	return []

func salpica(en: Vector2, hacia: Vector2, clase: String, cuanto: float) -> void:
	## Lo mismo que se ve en primera persona, desde arriba.
	if Retratista.i and Retratista.i.duerme: return
	var c := CPUParticles2D.new(); c.one_shot = true; c.explosiveness = 0.95; c.amount = maxi(3, int(18 * cuanto)); c.lifetime = 0.45; c.direction = Vector2(hacia.x, hacia.y - 0.6); c.spread = 40.0; c.initial_velocity_min = 14.0; c.initial_velocity_max = 62.0
	c.gravity = Vector2(0, 190); c.scale_amount_min = 1.0; c.scale_amount_max = 2.0; c.color = Color("#8a1420") if clase == "sangre" else Color("#b8ab98"); c.position = en * 16.0 + Vector2(0, -24); c.z_index = 5; add_child(c); c.emitting = true; c.finished.connect(c.queue_free)

var _sangre: Node2D
signal manchado(lista: Array)
func manchas() -> Array: return _sangre.get_meta("l", []) if _sangre else []
func manchar(l: Array) -> void:
	## Gotas en el suelo: [casilla con decimales, tamaño].
	if _sangre == null: _sangre = Node2D.new(); _sangre.z_index = -3; add_child(_sangre); _sangre.draw.connect(func() -> void: for m in _sangre.get_meta("l", []): _sangre.draw_rect(Rect2((m[0] * 16.0 - Vector2(m[1], m[1] * 0.7) * 16.0).round(), (Vector2(m[1], m[1] * 0.7) * 32.0).ceil()), Color("#4a0c14")))
	_sangre.set_meta("l", l); _sangre.queue_redraw(); manchado.emit(l)

var rivales := {}                 # id -> Actor: quien pelea; los mueve systems/combate/lid.gd
var desierta := false             # en un duelo no pasa nadie más
var tendidos := {}                # id -> Actor: quien está en el suelo, sin sentido o muerto
func poner_tendidos() -> void:
	var hay := Cuerpos.tendidos(datos.id)
	for id in tendidos.keys(): if not hay.has(id) or _lejos(tendidos[id].casilla): tendidos[id].queue_free(); tendidos.erase(id)
	for id in hay:
		var c := Vector2i(int(hay[id].casilla[0]), int(hay[id].casilla[1]))
		if vecinos.has(id): vecinos[id].queue_free(); vecinos.erase(id)
		if tendidos.has(id): tendidos[id].caido = Cuerpos.estado(id); continue
		if _lejos(c): continue
		var a := Actor.new(self, Objetos.aspecto(id)); a.ficha_id = id; a.nombre = Hebras.nombre(id); a.caido = Cuerpos.estado(id); a.senyales = Salud.aspecto(Cuerpos.ficha(id), Tiempo.minuto); a.t_caida = 0.0 if Tiempo.minuto <= int(hay[id].desde) else 99.0; orden.add_child(a); tendidos[id] = a; a.colocar(c, hay[id].mira)

var _otros := {}                  # id -> [bloque en su barrio, el mismo en este plano, hasta qué hora vale]
func _de_al_lado(hay: Dictionary) -> void:
	## La gente del barrio vecino que está a la vista de este: no aparece ni desaparece al cruzar la raya.
	var z := Ciudad.de_mapa(datos.id) if datos.grande else null
	if z == null or foco.x == 99999: return
	for x in Ciudad.cerca(datos.id, Vector2(foco), lejos - 8.0):
		if not Poblacion.a_punto(x[0]): continue           # aún se está leyendo
		var o := Ciudad.de_mapa(x[0]); var fo := Vector2i((x[1] as Vector2).floor()); var suyos := Poblacion.presentes(o.mapa, Tiempo.minuto, Rect2(fo, Vector2.ONE).grow(lejos + 4))
		for id in suyos:
			var b: Dictionary = suyos[id]; var t := _traducido(id, b, z, o, fo)
			if t: hay[id] = t

func _traducido(id: String, b: Dictionary, z: Ciudad.Zona, o: Ciudad.Zona, fo: Vector2i) -> Dictionary:
	var h := fposmod(Tiempo.hora() - float(b.desde), 24.0); var ya: Variant = _otros.get(id)
	if ya and _mismo(ya[0], b) and h < ya[2]: return ya[1]
	_otros.erase(id); var l := puntos(b)
	if l.is_empty():
		var c := Vector2i(int(b.casilla[0]), int(b.casilla[1]))
		if maxi(absi(c.x - fo.x), absi(c.y - fo.y)) > lejos or b.get("de_paso", false): return {}
		c = _aqui(c, z, o); if c.x == 99999: return {}
		var q := b.duplicate(); q.casilla = [c.x, c.y]; q.entra = "aqui"; q.ajeno = true; _otros[id] = [b, q, 25.0]; return q
	# de un trayecto, solo el trozo que cae dentro de este plano
	var va := 0.0; var k := 0; var ahora := h * 60.0 / PASO; var tramos := []; var total := 0.0
	for i in l.size() - 1: var r := (l[i + 1] - l[i]).abs(); tramos.append(maxf(r.x, r.y) + 0.42 * minf(r.x, r.y)); total += tramos[-1]
	if ahora >= total: 
		if not b.get("queda", false): return {}
		k = l.size() - 1; va = total
	else: while va + tramos[k] <= ahora: va += tramos[k]; k += 1
	if maxi(absi(l[k].x - fo.x), absi(l[k].y - fo.y)) > lejos + 40: return {}
	var a := _aqui(l[k], z, o)
	if a.x == 99999: return {}                             # aún no ha entrado en lo que se ve
	var v := [a.x, a.y]; var hasta := va; var entero := true
	for i in range(k + 1, l.size()):
		var c := _aqui(l[i], z, o)
		if c.x == 99999: entero = false; break
		v.append_array([c.x, c.y]); hasta += tramos[i - 1]
	if v.size() < 4: if not entero: return {}
	var q := b.duplicate(); q.via = v; q.casilla = [v[-2], v[-1]]; q.desde = fposmod(float(b.desde) + va * PASO / 60.0, 24.0); q.queda = entero and b.get("queda", false); q.ajeno = true
	if v.size() < 4: q.erase("via"); q.de_paso = false; q.entra = "aqui"
	_otros[id] = [b, q, 25.0 if entero else hasta * PASO / 60.0]; return q

func _aqui(c: Vector2i, z: Ciudad.Zona, o: Ciudad.Zona) -> Vector2i:
	var p := Vector2i(z.de_mundo(o.a_mundo(Vector2(c) + Vector2(0.5, 0.5))).floor())
	return Paso.suelo(datos, p) if Rect2i(datos.origen, Vector2i(datos.ancho, datos.alto)).grow(-2).has_point(p) else Vector2i(99999, 0)

func foto_gente() -> Dictionary:
	## Dónde está y hacia dónde mira cada cual, en puntos del mundo: para seguir igual en el plano de al lado.
	var z := Ciudad.de_mapa(datos.id); var r := {}
	for id in vecinos: r[id] = [z.a_mundo(vecinos[id].pies() / 16.0), vecinos[id].mira]
	return r

func seguir_gente(l: Dictionary, giro: float) -> void:
	const CARAS := {"derecha": Vector2.RIGHT, "izquierda": Vector2.LEFT, "abajo": Vector2.DOWN, "arriba": Vector2.UP}
	var z := Ciudad.de_mapa(datos.id)
	for id in l:
		if not vecinos.has(id): continue
		var a: Actor = vecinos[id]; var p := z.de_mundo(l[id][0]); var cara := (CARAS[l[id][1]] as Vector2).rotated(-giro); var mejor := "abajo"
		for k: String in CARAS: if CARAS[k].dot(cara) > CARAS[mejor].dot(cara): mejor = k
		if a.casilla.distance_to(Vector2i(p)) < 12: a.ajusta(p); a.mirar(mejor)

static func _mismo(a: Dictionary, b: Dictionary) -> bool:
	## ¿Es el mismo tramo de rutina? Se compara lo que dice: una ficha olvidada y vuelta a leer es otro objeto con lo mismo dentro.
	return is_same(a, b) or a == b

func _ha_pasado(id: String, b: Dictionary) -> bool:
	## ¿Se fue ya en esta misma ronda? Lo de ayer no cuenta: quien cruza cada mañana vuelve a cruzar mañana.
	return _pasaron.has(id) and Tiempo.minuto - int(_pasaron[id]) <= fposmod(Tiempo.hora() - float(b.get("desde", 0.0)), 24.0) * 60.0 + 0.001

func _poner_vecinos(de_golpe: bool, quitar_ya := de_golpe) -> void:
	if desierta: return
	poner_tendidos(); var hay := Poblacion.presentes(datos.id, Tiempo.minuto, Rect2(foco, Vector2.ONE).grow(lejos + 4) if datos.grande else Rect2()); _de_al_lado(hay)
	for id in hay:
		var b: Dictionary = hay[id]; var de_paso: bool = b.get("de_paso", false)
		var sale := _puerta(id, b.get("sale", ""))
		var sitio := sale if de_paso else Vector2i(b.casilla[0], b.casilla[1])
		var l := puntos(b)
		if l: sale = l[-1]; sitio = sale
		elif b.has("ajeno"): sale = Vector2i(-1, -1)
		if rivales.has(id): continue                    # está en una pelea: no se duplica ni se va a casa
		if vecinos.has(id) and _lejos(vecinos[id].casilla): vecinos[id].queue_free(); vecinos.erase(id)
		if vecinos.has(id):                            # sigue aquí, pero quizá le toca estar en otro sitio
			var v: Actor = vecinos[id]
			if v.puesto != Vector2i(-1, -1):
				if not _mismo(v.bloque, b): v.via = l
				v.puesto = sitio; v.ronda = int(b.get("ronda", 0)); v.se_va = de_paso and not b.get("queda", false); v.bloque = b; v.salida = sale
			continue
		if _ha_pasado(id, b): continue                 # ya ha cruzado y se ha ido
		var va := _a_medio_camino(l, b) if l else []
		if l and va.is_empty() and not b.get("queda", false): _pasaron[id] = Tiempo.minuto; continue
		var entra: Vector2i = (va[0] if va else sitio) if l else _puerta(id, b.get("entra", ""))
		if l:
			if _lejos(entra): continue
		elif _lejos(entra if de_paso else sitio, sale if de_paso else Vector2i(99999, 0)): continue
		var donde := entra
		if not l and (de_golpe or entra.x < 0):
			donde = sitio
			if de_paso:                                # va a medio camino
				var c := datos.camino(entra, sale); var h := fposmod(Tiempo.hora() - b.desde, 24.0)
				if c.is_empty() or h * 60 > c.size() * 0.27: _pasaron[id] = Tiempo.minuto; continue
				donde = c[clampi(int(h * 60 / 0.27), 0, c.size() - 1)]
				if _lejos(donde): continue
		var f := Poblacion.ficha(id); var a := Actor.new(self, Objetos.aspecto(id))
		a.ficha_id = id; a.nombre = Hebras.nombre(id); a.habla = f.dialogo; if Partida.mundo.personas.has(id): a.senyales = Salud.aspecto(Cuerpos.ficha(id), Tiempo.minuto)
		orden.add_child(a); vecinos[id] = a; if datos.ficha.has("al_pasar") and (de_paso or not de_golpe): Luces.prende.call_deferred(datos.ficha.al_pasar); a.hace.call_deferred("pulsar", {}, 1.3)      # quien pasa da la luz
		a.colocar(donde, b.get("mira", "abajo")); a.andar_en = Quehacer.paso_de(id); a.andares = Quehacer.andares(id, Cuerpos.ficha(id) if Partida.mundo.personas.has(id) else f)
		a.puesto = sitio; a.ronda = int(b.get("ronda", 0)); a.se_va = de_paso and not b.get("queda", false); a.via.assign(va[1] if va else []); a.bloque = b; a.salida = sale
		if fuera and not a.se_va and a.via.is_empty() and donde == sitio and (de_golpe or b.get("ajeno", false)): Quehacer.parado(a, true)      # ya estaba allí: se le encuentra a lo suyo
	for id in vecinos.keys():
		if not hay.has(id):
			var v: Actor = vecinos[id]
			if v.mandado and not _lejos(v.casilla): continue
			if quitar_ya or v.salida.x < 0 or _lejos(v.casilla): v.queue_free(); vecinos.erase(id)
			else: v.puesto = v.salida; v.se_va = true

func _puerta(id: String, cual := "") -> Vector2i:
	## Por dónde entra y sale cada vecino: la que diga su rutina, la suya si la tiene en este mapa, o la común.
	var e: Dictionary = datos.ficha.entradas
	if cual == "aqui": return Vector2i(-1, -1)            # llega andando de otro sitio: ya está donde tiene que estar
	if cual == "": cual = Poblacion.ficha(id).get("puerta", "")
	var p: Array = e[cual] if e.has(cual) else datos.ficha.get("entrada_vecinos", [-1, -1])
	return Vector2i(p[0], p[1])

func entrada(c: Vector2i) -> bool:
	## ¿Es una puerta? Por ellas se sale y se entra aunque no se pueda estar.
	return datos.ficha.entradas.values().any(func(e: Array) -> bool: return int(e[0]) == c.x and int(e[1]) == c.y)

func trafico_encima(a: Actor) -> bool: return trafico != null and trafico.ocupa(a.casilla)

func actor_en(c: Vector2i) -> Actor:
	if jugador and (jugador.casilla == c or jugador.destino == c): return jugador
	for a in vecinos.values() + rivales.values():
		if a.casilla == c or a.destino == c: return a
	return null

func quitar(a: Actor) -> void:
	_pasaron[a.ficha_id] = Tiempo.minuto; vecinos.erase(a.ficha_id); a.queue_free()
