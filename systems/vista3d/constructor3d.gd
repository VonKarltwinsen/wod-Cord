class_name Constructor3D
extends RefCounted
## Levanta un mapa en tres dimensiones a partir de las mismas fichas que la vista desde arriba.
## Una casilla mide 1; x es x, el sur del mapa es +z. No hay contenido propio: si cambia el mapa, cambia el 3D.
const TECHO := 3.0
const LADOS := {"norte": 0, "este": 1, "sur": 2, "oeste": 3}
const DIRS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const SOMBRA := [0.86, 0.78, 1.0, 0.78]    # cada orientación con su claridad: así se leen las esquinas
## Cómo se pone en pie cada dibujo. Lo que no está aquí es un cartel que mira a la cámara.
##   grueso: silueta con fondo (coches, muebles)   caja: visto desde arriba (cama)   plano: valla a lo ancho   lado: valla a lo largo
const GRUESO := {"coche_mini": 1.7, "coche_picasso": 1.8, "coche_util": 1.7, "coche_berlina": 1.7, "coche_furgon": 1.9, "coche_camper": 2.0, "contenedor": 1.1, "sofa": 0.9, "armario": 0.9, "estanteria": 0.6, "nevera": 0.9, "lavadora": 0.9,
	"cocina_gas": 0.9, "encimera": 0.9, "fregadero": 0.9, "tele": 0.7, "tocadiscos": 0.7, "ampli": 0.5, "estufa": 0.5, "cajas": 0.9, "mesilla": 0.8, "zapatero": 0.6, "jardinera": 0.9, "kiosco": 2.0, "banco": 0.7,
	"pilar": 1.25, "trastero": 1.0, "moto": 0.35, "bici": 0.15, "lavabo": 0.6, "vater": 0.7, "escritorio": 0.9, "mesa_cocina": 0.9, "cubeta": 1.7, "belen": 0.9, "seto": 0.9, "ducha": 0.1, "pizarra": 0.25, "perchero": 0.3, "paraguero": 0.5, "bajo": 0.12, "cortina": 0.1, "extractor": 0.5, "caballito": 0.3, "tobogan": 0.8, "carrito": 0.8, "pozo": 1.5}
const CAJA := {"cama": [3.0, 10], "banera": [2.0, 10]}
const PLANO := ["puerta_rampa", "pintada"]
const LISO := Rect2(-16, -16, 0, 0)        # sin dibujo: color liso con un poco de grano
const PINTURA := Rect2(-16, -8, 0, 0)      # pintura de pared o techo, casi sin grano
const HOJAS := Rect2(-16, -32, 0, 0)       # follaje; con -48, además, naranjas
const FRUTA := Rect2(-16, -48, 0, 0)
const FINO := 100000.0                     # en la x de un recorte: es de la hoja fina, la de doble detalle
const EN_TEJADO := ["chimenea", "antena_tele", "parabolica", "claraboya"]
static var _grosor := {}                   # dibujo -> malla extruida (se comparte)
static var _cerrojo := Mutex.new()         # lo compartido lo pueden calcular varios hilos
static var _indices := []
var d: MapaDatos
var finas: Dictionary
var huecos: Dictionary
var idx: Dictionary
var piezas: Dictionary
var fuera := false
var techo := TECHO
var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _u := PackedVector2Array(); var _c := PackedColorArray(); var _w := PackedVector2Array()
var _tam := Vector2(512, 512)
var _modelos := Modelos3D.new(self)
var zona := Rect2i()                       # lo que se levanta: el mapa entero o un trozo

func _init(datos: MapaDatos, trozo := Rect2i()) -> void:
	d = datos; fuera = d.ficha.get("exterior", false); techo = d.ficha.get("techo", TECHO); zona = trozo if trozo.size.x > 0 else d.region
	preparar(); idx = _indices[0]; piezas = _indices[1]; _tam = _indices[2]; finas = _indices[4].casillas; huecos = _indices[4].huecos

static func preparar() -> void:
	## Lo compartido. Lo lee el hilo principal antes de mandar trabajo a otros: si lo leyera otro mientras el principal espera, se esperarían los dos para siempre.
	_cerrojo.lock()
	if _indices.is_empty(): MapaVista.existe_pieza("cama"); _indices = [Catalogo.leer_json("res://art/casillas.json"), MapaVista._piezas, Vector2(load("res://art/casillas.png").get_size()), Vector2(load("res://art/objetos3d.png").get_size()), Catalogo.leer_json("res://art/finas.json"), Vector2(load("res://art/finas.png").get_size())]; MapaVista.hoja()
	_cerrojo.unlock()

static func alto(h: float) -> float:
	## En la calle, las plantas de arriba son algo más altas que en el dibujo: desde el suelo se verían aplastadas.
	return h * 1.13 if h <= 3.0 else 3.39 + (h - 3.0) * 1.35

# --- piezas básicas ---
func _vacia() -> void:
	_v = PackedVector3Array(); _n = PackedVector3Array(); _u = PackedVector2Array(); _c = PackedColorArray(); _w = PackedVector2Array()

func _cuadro(a: Vector3, b: Vector3, c: Vector3, e: Vector3, r: Rect2, n: Vector3, color := Color.WHITE) -> void:
	## Esquinas: arriba izquierda, arriba derecha, abajo derecha, abajo izquierda. r, en píxeles del dibujo.
	var p := (r.position + Vector2(0.02, 0.02)) / _tam; var q := (r.end - Vector2(0.02, 0.02)) / _tam
	if r.position.x < 0: p = Vector2(-1, r.position.y / 16.0); q = p
	elif r.position.x >= FINO: var f: Vector2 = _indices[5]; p = (r.position - Vector2(FINO, 0) + Vector2(0.04, 0.04)) / f + Vector2(2, 0); q = (r.end - Vector2(FINO, 0) - Vector2(0.04, 0.04)) / f + Vector2(2, 0)
	_v.append_array([a, b, c, a, c, e])
	_u.append_array([p, Vector2(q.x, p.y), q, p, q, Vector2(p.x, q.y)])
	for _i in 6: _n.append(n); _c.append(color)

func malla(con_uv2 := false) -> ArrayMesh:
	return subir(listas(con_uv2))

static func subir(a: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	if not a.is_empty(): m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func obra_fija() -> Array:
	## Lo que no cambia nunca, en listas: se puede calcular en segundo plano.
	return [fijo(), ventanas()]

func listas(con_uv2 := false) -> Array:
	if _v.is_empty(): return []
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_COLOR] = _c
	if con_uv2: a[Mesh.ARRAY_TEX_UV2] = _w
	return a

func _casilla(n: String) -> Rect2:
	if finas.has(n): return Rect2(FINO + finas[n][0] * 32, finas[n][1] * 32, 32, 32)
	return Rect2(idx[n][0] * 16, idx[n][1] * 16, 16, 16)

func _pared(c: Vector2i, k: int, h0: float, h1: float, n: String, hacia := 0.0, color := -1.0, recorte := 0) -> void:
	## Trozo de pared en el borde de la casilla c (de suelo) que mira hacia dentro de ella. k: lado donde está la pared.
	if not idx.has(n) and not finas.has(n): return
	var x := float(c.x); var z := float(c.y); var s: float = SOMBRA[(k + 2) % 4] if color < 0 else color; var a: Vector3; var b: Vector3; var nor: Vector3
	match k:                                            # a = izquierda según se mira, b = derecha
		0: a = Vector3(x, 0, z + hacia); b = Vector3(x + 1, 0, z + hacia); nor = Vector3(0, 0, 1)
		1: a = Vector3(x + 1 - hacia, 0, z); b = Vector3(x + 1 - hacia, 0, z + 1); nor = Vector3(-1, 0, 0)
		2: a = Vector3(x + 1, 0, z + 1 - hacia); b = Vector3(x, 0, z + 1 - hacia); nor = Vector3(0, 0, -1)
		_: a = Vector3(x + hacia, 0, z + 1); b = Vector3(x + hacia, 0, z); nor = Vector3(1, 0, 0)
	var u0 := Vector3(0, h0, 0); var u1 := Vector3(0, h1, 0)
	var px := _casilla(n); px.position.y += recorte; px.size.y -= recorte
	_cuadro(a + u1, b + u1, b + u0, a + u0, px, nor, Color(s, s, s))

func _suelo(c: Vector2i, n: String, y := 0.0, color := Color.WHITE) -> void:
	if not idx.has(n): return
	_cuadro(Vector3(c.x, y, c.y), Vector3(c.x + 1, y, c.y), Vector3(c.x + 1, y, c.y + 1), Vector3(c.x, y, c.y + 1), _casilla(n), Vector3.UP, color)

func _bloque(c: Vector2i) -> Dictionary: return d.bloque(c)
func _letra(c: Vector2i) -> String: return d.letra(c)
func _es_bloque(c: Vector2i) -> bool: return not d.bloque(c).is_empty()

# --- suelos, paredes y fachadas ---
func fijo() -> Array:
	_vacia()
	if d.ficha.has("obra"): return listas()                 # la levanta ObraPortal con sus propios materiales
	for y in range(zona.position.y, zona.end.y): for x in range(zona.position.x, zona.end.x):
		var c := Vector2i(x, y); var l := d.letra(c)
		if fuera and _es_bloque(c): _tejado(c); continue
		if l == " " or l == "#": continue
		var aire := d.al_aire(c); var ley: Dictionary = d.ficha.leyenda[l]
		if ley.has("alto"): _murete(c, ley); continue
		if ley.has("cubierto"):                        # un paso bajo el edificio: techo a la altura del tejado y tejas encima
			var h := alto(float(ley.cubierto)); _cuadro(Vector3(x, h, y), Vector3(x + 1, h, y), Vector3(x + 1, h, y + 1), Vector3(x, h, y + 1), LISO, Vector3.DOWN, Color("#a8957a")); _suelo(c, "suelo/teja/%d" % (absi(hash(c)) % 3), h + 0.5)
		_suelo(c, d.casilla(c), -0.12 if d.ficha.leyenda[l].get("orla", "") == "orilla" else 0.0)
		var o := d.orla(c); if o != "": _suelo(c, o, 0.01)
		if not aire:
			var px := _casilla("pared/yeso/alta/0"); px.position.y += 6; px.size.y = 8
			_cuadro(Vector3(x, techo, y), Vector3(x + 1, techo, y), Vector3(x + 1, techo, y + 1), Vector3(x, techo, y + 1), px, Vector3.DOWN, Color(0.62, 0.6, 0.64))
		if not fuera: _muros(c, aire)
	if fuera: _fachadas(false)
	return listas()

func _murete(c: Vector2i, ley: Dictionary) -> void:
	## Lo que levanta poco del suelo y no es un objeto: muretes y jardineras de obra, blancos arriba y albero abajo, con su seto recortado.
	var h: float = ley.alto; var x := float(c.x); var z := float(c.y); var libre := []
	for k in 4:
		var v: Vector2i = c + DIRS[k]; var q: Dictionary = d.ficha.leyenda.get(d.letra(v), {}); libre.append(float(q.get("alto", 0.0)) < h and not q.has("bloque"))
		if libre[k]: _pared(v, (k + 2) % 4, 0.0, h, "muro/poyete/0")
	_suelo(c, "suelo/murete/0", h)
	if not ley.has("seto"): return
	var m: Array = libre.map(func(b: bool) -> float: return 0.2 if b else 0.0); var a := Vector3(x + m[3], h, z + m[0]); var b := Vector3(x + 1 - m[1], h + float(ley.seto) + 0.07 * (absi(hash(c)) % 3), z + 1 - m[2])
	_cuadro(Vector3(a.x, h + 0.005, a.z), Vector3(b.x, h + 0.005, a.z), b * Vector3(1, 0, 1) + Vector3(0, h + 0.005, 0), Vector3(a.x, h + 0.005, b.z), _casilla("suelo/jardin/0"), Vector3.UP); prisma(a, b, Color("#3f6a38") if absi(hash(c)) % 5 else Color("#6f8340"), HOJAS)

static func altura(q: Dictionary) -> float:
	## Hasta dónde llega un edificio: a ras de la azotea.
	return 6.5 if q.has("muro") else alto(3 + int(q.plantas) * 2)

func _tejado(c: Vector2i) -> void:
	var n := d.casilla(c)
	if n.begins_with("suelo/negro") or n.begins_with("suelo/centro"): n = "suelo/rasilla/%d" % (absi(hash(c)) % 3)
	_suelo(c, n if idx.has(n) else "suelo/rasilla/0", altura(_bloque(c)) + 0.02)

const TONO_SUELO := {"acera": "#8f8a84", "rosa": "#a07f78", "losa": "#b9aa98", "rojizo": "#9a6a55", "patio": "#9c8672", "asfalto": "#33353d", "adoquin": "#6b4038", "cebra": "#8a8a8a", "cebra_v": "#8a8a8a", "cesped": "#3f6038", "hierba": "#7c7848", "balasto": "#6f6a63", "pista": "#5f8a6c", "albero": "#a5854f", "agua": "#2f6f80", "porche": "#86695a", "franja": "#b98a80", "murete": "#e2dfd6", "jardin": "#3f6a38", "teja": "#8a5440", "caballete": "#8a5440", "caballete_v": "#8a5440", "rasilla": "#8a5f4c", "cubierta": "#7d7a74", "placas": "#6f7480", "hormigon": "#8b8379"}
const TONO_MURO := {"albero": "#c4aa83", "naranja": "#b5673f", "oscuro": "#7c4636", "ladrillo": "#96543f", "beis": "#b59d80", "crema": "#cfbf9f", "cal": "#e6e0d4", "blanco": "#cfcabf", "reciente": "#b8976b", "nave": "#a9afb1", "palmera": "#cba96c", "coso": "#ddd2b8"}
func lejos() -> Array:
	## El mismo trozo para verlo desde lejos: volúmenes lisos con ventanas pintadas, suelo por tiras y copas de árbol.
	_vacia()
	for y in range(zona.position.y, zona.end.y):
		var x := zona.position.x
		while x < zona.end.x:                              # tiras de casillas iguales, a lo ancho
			var l := d.letra(Vector2i(x, y)); var x0 := x
			while x < zona.end.x and d.letra(Vector2i(x, y)) == l: x += 1
			if l == "#" or l == " ": continue
			var q := d.bloque(Vector2i(x0, y)); var h := altura(q) if q else 0.0
			_cuadro(Vector3(x0, h, y), Vector3(x, h, y), Vector3(x, h, y + 1), Vector3(x0, h, y + 1), LISO, Vector3.UP, Color(TONO_SUELO.get(d.ficha.leyenda[l].suelo, "#8b8379")))
	for k in 4:                                            # paredes, también por tiras
		var eje := k % 2; var n0 := zona.position.x if eje else zona.position.y; var n1 := zona.end.x if eje else zona.end.y; var m0 := zona.position.y if eje else zona.position.x; var m1 := zona.end.y if eje else zona.end.x
		for n in range(n0, n1):
			var desde := m0; var que := {}; var piso := 0.0
			for m in range(m0, m1 + 1):
				var b := Vector2i(n, m) if eje else Vector2i(m, n); var q := {}; var h0 := 0.0
				if m < m1: h0 = _pared_vista(b, k)
				if h0 >= 0.0 and m < m1: q = d.bloque(b)
				if (q.is_empty() and que.is_empty()) or (is_same(q, que) and h0 == piso): continue
				if not que.is_empty(): _lienzo(n, desde, m, k, que, piso)
				que = q; desde = m; piso = h0
	for o in d.en_trozo(MapaDatos.trozo_de(zona.position.x, zona.position.y), "objetos"):
		if o.t == "naranjo": prisma(Vector3(o.x - 0.3, 2.0, o.y - 0.3), Vector3(o.x + 1.3, 3.7, o.y + 1.3), Color("#3a5f36")); prisma(Vector3(o.x + 0.4, 0, o.y + 0.4), Vector3(o.x + 0.6, 2.0, o.y + 0.6), Color("#6b4a36"))
		elif o.t == "cipres": prisma(Vector3(o.x + 0.1, 0, o.y + 0.2), Vector3(o.x + 0.9, 3.8, o.y + 0.9), Color("#2c4a34"))
	return listas()

func _pared_vista(b: Vector2i, k: int) -> float:
	## Desde qué altura se ve la pared de ese lado: 0 si da a la calle, el tejado del vecino si es más bajo, -1 si no se ve.
	var q := d.bloque(b)
	if q.is_empty(): return -1.0
	var c: Vector2i = b + DIRS[k]; var v := d.bloque(c)
	if v.is_empty(): return 0.0 if d.letra(c) != "#" else -1.0
	return altura(v) if not is_same(v, q) and altura(v) < altura(q) - 0.05 else -1.0

func _lienzo(n: int, a: int, b: int, k: int, q: Dictionary, h0 := 0.0) -> void:
	var h := altura(q) + (0.0 if q.has("muro") else 0.75); var tono: Color = Color(TONO_MURO.get(q.get("estilo", ""), "#b9b2a4")) * SOMBRA[k]; tono.a = 1.0
	match k:
		0: _cuadro(Vector3(b, h, n), Vector3(a, h, n), Vector3(a, h0, n), Vector3(b, h0, n), LISO, Vector3.FORWARD, tono)
		1: _cuadro(Vector3(n + 1, h, b), Vector3(n + 1, h, a), Vector3(n + 1, h0, a), Vector3(n + 1, h0, b), LISO, Vector3.RIGHT, tono)
		2: _cuadro(Vector3(a, h, n + 1), Vector3(b, h, n + 1), Vector3(b, h0, n + 1), Vector3(a, h0, n + 1), LISO, Vector3.BACK, tono)
		_: _cuadro(Vector3(n, h, a), Vector3(n, h, b), Vector3(n, h0, b), Vector3(n, h0, a), LISO, Vector3.LEFT, tono)

func _liso(x: float, z: float, lado: float, y: float, color: Color) -> void:
	_cuadro(Vector3(x, y, z), Vector3(x + lado, y, z), Vector3(x + lado, y, z + lado), Vector3(x, y, z + lado), LISO, Vector3.UP, color)

func lejania() -> Array:
	## La ciudad hasta el horizonte, alrededor del barrio: bloques sencillos con sus ventanas, entre calles, y la tierra debajo.
	_vacia(); var az := RandomNumberGenerator.new(); az.seed = 1957; var r := d.region
	var tonos := ["#b9a183", "#a8785a", "#c2b69c", "#8f6a55", "#b3aa9a", "#a58f74", "#c9bfa8"]
	_cuadro(Vector3(-2000, -0.25, -2000), Vector3(2400, -0.25, -2000), Vector3(2400, -0.25, 2400), Vector3(-2000, -0.25, 2400), LISO, Vector3.UP, Color("#6f6a62"))
	if d.ficha.has("horizonte"): r = _horizonte(d.ficha.horizonte)
	for cy in range(r.position.y / 24 - 9, r.end.y / 24 + 10): for cx in range(r.position.x / 24 - 9, r.end.x / 24 + 10):
		var x := cx * 24.0 + az.randf_range(0, 3); var z := cy * 24.0 + az.randf_range(0, 3); var w := az.randf_range(15, 20); var f := az.randf_range(12, 19); var h := roundf(az.randf_range(2, 7)) * 2.7 + 0.8; var c := Color(tonos[az.randi() % tonos.size()])
		if x + w > r.position.x - 4 and x < r.end.x + 4 and z + f > r.position.y - 4 and z < r.end.y + 4: continue
		prisma(Vector3(x, -0.2, z), Vector3(x + w, h, z + f), c)
		if az.randf() < 0.6: prisma(Vector3(x + w * 0.3, h, z + f * 0.3), Vector3(x + w * 0.55, h + 2.4, z + f * 0.6), c.darkened(0.12))
	return listas()

func _horizonte(f: Dictionary) -> Rect2i:
	## Los barrios de alrededor tal como son, por cuadros de varias casillas: las calles siguen rectas hasta perderse de vista. Devuelve lo que abarca.
	var n := int(f.lado); var o := Vector2i(int(f.origen[0]), int(f.origen[1])); var alto_ := (f.filas as Array).size(); var largo := str(f.filas[0]).length(); var hs: Array[PackedFloat32Array] = []; var tonos := {}
	for y in alto_:
		var fila: String = f.filas[y]; var altos: String = f.altos[y]; var h := PackedFloat32Array(); h.resize(largo)
		for x in largo:
			var l := fila.unicode_at(x); h[x] = 0.0 if l < 256 else alto((altos.unicode_at(x) - 48) * 2.0 + 1.0)
			if not tonos.has(l): tonos[l] = Color(TONO_MURO.get(f.estilos[l - 256], "#b9b2a4")) if l >= 256 else Color(TONO_SUELO.get(d.ficha.leyenda[fila[x]].suelo, "#8b8379")) if l != 32 else Color.BLACK
		hs.append(h); var x := 0
		while x < largo:                                   # suelos y tejados, por tiras
			var l := fila.unicode_at(x); var x0 := x
			while x < largo and fila.unicode_at(x) == l and h[x] == h[x0]: x += 1
			if l == 32: continue
			var a := Vector3(o.x + x0 * n, h[x0] - 0.05, o.y + y * n); var w := (x - x0) * float(n)
			_cuadro(a, a + Vector3(w, 0, 0), a + Vector3(w, 0, n), a + Vector3(0, 0, n), LISO, Vector3.UP, Color("#8a5f4c") if l >= 256 else tonos[l])
	for k in 4:                                            # paredes, donde lo de al lado es más bajo
		var p: Vector2i = DIRS[k]; var fijo := alto_ if k % 2 == 0 else largo; var movil := largo if k % 2 == 0 else alto_
		for a in fijo:
			var b := 0
			while b < movil:
				var c := Vector2i(b, a) if k % 2 == 0 else Vector2i(a, b); var h := hs[c.y][c.x]; var v := c + p; var h0 := hs[v.y][v.x] if v.x >= 0 and v.y >= 0 and v.x < largo and v.y < alto_ else 0.0; var b0 := b; var l := str(f.filas[c.y]).unicode_at(c.x); b += 1
				if h <= h0: continue
				while b < movil:
					c = Vector2i(b, a) if k % 2 == 0 else Vector2i(a, b); v = c + p
					if hs[c.y][c.x] != h or str(f.filas[c.y]).unicode_at(c.x) != l or (hs[v.y][v.x] if v.x >= 0 and v.y >= 0 and v.x < largo and v.y < alto_ else 0.0) != h0: break
					b += 1
				var t: Color = tonos[l] * SOMBRA[k]; t.a = 1.0; var u0 := float((o.x if k % 2 == 0 else o.y) + b0 * n); var u1 := float((o.x if k % 2 == 0 else o.y) + b * n); var w := float((o.y if k % 2 == 0 else o.x) + (a + (1 if k in [1, 2] else 0)) * n)
				match k:
					0: _cuadro(Vector3(u1, h, w), Vector3(u0, h, w), Vector3(u0, h0, w), Vector3(u1, h0, w), LISO, Vector3.FORWARD, t)
					1: _cuadro(Vector3(w, h, u1), Vector3(w, h, u0), Vector3(w, h0, u0), Vector3(w, h0, u1), LISO, Vector3.RIGHT, t)
					2: _cuadro(Vector3(u0, h, w), Vector3(u1, h, w), Vector3(u1, h0, w), Vector3(u0, h0, w), LISO, Vector3.BACK, t)
					_: _cuadro(Vector3(w, h, u0), Vector3(w, h, u1), Vector3(w, h0, u1), Vector3(w, h0, u0), LISO, Vector3.LEFT, t)
	return Rect2i(o, Vector2i(largo, alto_) * n)

func _muros(c: Vector2i, aire: bool) -> void:
	var p: String = d.ficha.leyenda[d.letra(c)].get("pared", "yeso")
	for k in 4:
		var v: Vector2i = c + DIRS[k]
		var dentro := d.region.has_point(v)
		var h2 := 2.68 if aire else 3.0      # al aire libre manda la altura de la fachada
		if aire and not dentro: _pared(c, k, 0, 1.1, "pared/%s/baja/0" % p); continue
		if aire and d.letra(v) == "#" and d.ficha.leyenda[d.letra(c)].has("fachada"):      # un balcón: lo que tiene detrás es la fachada del edificio, no el papel pintado de dentro
			for h in 2: _pared(c, k, alto(4 - h) - alto(3), alto(5 - h) - alto(3), "fachada/%s/ciega/0/%d/%d" % [d.ficha.leyenda[d.letra(c)].fachada, posmod(c.x + c.y, 3), h])
			continue
		if not dentro or d.letra(v) == "#" or (d.letra(v) == " " and not aire):
			_pared(c, k, 0, 1, "pared/%s/baja/0" % p)
			for h in [1, 2]: _pared(c, k, h, minf(h + 1, h2), "pared/%s/alta/%d" % [p, (absi(hash([c.x, c.y, k, h])) % 3) if h == 1 else 0], 0.0, -1.0, 5 if h == 1 else 0)      # el remate oscuro, solo junto al techo

func ventanas() -> Array:
	_vacia(); 
	if fuera: _fachadas(true)
	return listas()

func _fachadas(luz: bool) -> void:
	for y in range(zona.position.y, zona.end.y): for x in range(zona.position.x, zona.end.x):
		var b := Vector2i(x, y); var q := _bloque(b)
		if q.is_empty(): continue
		for k in 4:
			var c: Vector2i = b + DIRS[k]
			if d.letra(c) == "#": continue
			if _es_bloque(c):                            # medianera: lo que sobresale por encima del vecino
				if not luz: var h0 := _pared_vista(b, k); if h0 > 0.0: _lienzo(b.x if k % 2 else b.y, b.y if k % 2 else b.x, (b.y if k % 2 else b.x) + 1, k, q, h0)
				continue
			var lado := (k + 2) % 4
			if q.has("muro"):                           # el centro comercial
				if not luz: for h in 5: _pared(c, lado, h * 1.3, h * 1.3 + 1.3, "suelo/%s%d/0" % [q.muro, 4 - h])
				continue
			var f: Variant = d.frente(b, k)
			if f: _columna(c, lado, f[0], f[1], f[2], f[0].bajos[f[1]], luz)
			elif q.get("liso", false): _columna(c, lado, Edificios.liso(q), 0, 0, [q.bajos[-1], 0], luz)
			else:                                       # costado sin declarar: se inventa con el estilo del edificio, siempre igual
				var a: int = [-b.x, -b.y, b.x, b.y][k]; var mod := floori(a / 3.0)
				_columna(c, lado, {"estilo": q.estilo, "plantas": q.plantas, "semilla": 7 + k, "columnas": "vbvcb"}, mod, posmod(a, 3), [q.bajos[absi(hash([mod, k])) % q.bajos.size()], 0], luz)

func _columna(c: Vector2i, lado: int, e: Dictionary, mod: int, col: int, bajo: Array, luz: bool) -> void:
	## Una casilla de ancho de fachada, del suelo a la cornisa.
	var hb := "%s/%d" % [bajo[0], int(bajo[1])]; var plantas := int(e.plantas)
	if luz:
		var q := "luz/bajo/%s/calida/%d/" % [hb, col]
		var horario: Array = bajo[2] if bajo.size() > 2 else []
		var k := Color(0, horario[0] / 24.0, horario[1] / 24.0, 1.0) if horario else Color(0, 0, 0, 0.5)
		_pano(c, lado, 0, 3, "bajo/" + hb, q, col, true, k)
	else: _pano(c, lado, 0, 3, "bajo/" + hb, "bajo/%s/%d/" % [hb, col], col)
	for p in plantas:
		var m := Edificios.modulo(e, mod, p); var az: int = m[2]
		var base := 3 + p * 2; var clave := "%s/%s/%d" % [e.estilo, m[0], m[1]]
		if luz:
			var tono: String = ["calida", "calida", "blanca", "tele"][az / 11 % 4]
			_pano(c, lado, base, 2, "fachada/" + clave, "luz/%s/%s/%d/" % [clave, tono, col], col, true, Color(float(az / 7 % 1000) / 1000.0, col / 3.0, 0, 0))
		else: _pano(c, lado, base, 2, "fachada/" + clave, "fachada/%s/%d/" % [clave, col], col)
		if not luz and m[0] in ["balcon", "azul", "corrida"] and e.estilo != "coso": _vuelo(c, lado, ("vuelo/%s/%d/0" if finas.has("vuelo/%s/0/0" % clave) else "fachada/%s/%d/1") % [clave, col], alto(base), alto(base + 1), col, m[0] == "corrida" or e.estilo != "albero", e.estilo)
	if not luz:
		var t := alto(3 + plantas * 2); _pared(c, lado, t, t + 0.75, "fachada/%s/cornisa" % e.estilo); _repisa(c, lado, t + 0.42, t + 0.75, 0.0, 0.16, 0, 0, Color({"oscuro": "#8f5644", "cal": "#a8583a", "coso": "#b8893f"}.get(e.estilo, "#d9ceb6")))

func _sitio(c: Vector2i, lado: int, u: float, y: float, f: float) -> Vector3:
	## Un punto de la fachada: u, a lo ancho de la casilla según se mira; f, cuánto sale hacia la calle.
	match lado:
		0: return Vector3(c.x + u, y, c.y + f)
		1: return Vector3(c.x + 1 - f, y, c.y + u)
		2: return Vector3(c.x + 1 - u, y, c.y + 1 - f)
	return Vector3(c.x + f, y, c.y + 1 - u)

func _pano(c: Vector2i, lado: int, base: int, filas: int, clave: String, n: String, col: int, luz := false, k := Color.WHITE) -> void:
	## Una casilla de ancho de un módulo de fachada. Si el dibujo declara huecos, cada uno va a su fondo (o sale), con sus cantos.
	var hs: Array = huecos.get(clave, []); var nor := Vector3(-DIRS[lado].x, 0, -DIRS[lado].y); var g: float = SOMBRA[(lado + 2) % 4]
	for h in filas:
		var nombre := n + str(h)
		if not (finas.has(nombre) or idx.has(nombre)): continue
		var y0 := alto(base + filas - 1 - h); var y1 := alto(base + filas - h); var celda := Rect2(col * 32, h * 32, 32, 32); var mios := hs.filter(func(q: Array) -> bool: return Rect2(q[0], q[1], q[2], q[3]).intersects(celda)) if finas.has(nombre) else []
		if mios.is_empty():
			if luz: _luz(c, lado, base + filas - 1 - h, nombre, k)
			else: _pared(c, lado, y0, y1, nombre)
			continue
		var px := _casilla(nombre); var xs := [0.0, 32.0]; var ys := [0.0, 32.0]; var Y := func(v: float) -> float: return lerpf(y1, y0, v / 32.0)
		for q in mios:
			for v: float in [q[0] - celda.position.x, q[0] + q[2] - celda.position.x]: if v > 0 and v < 32 and not xs.has(v): xs.append(v)
			for v: float in [q[1] - celda.position.y, q[1] + q[3] - celda.position.y]: if v > 0 and v < 32 and not ys.has(v): ys.append(v)
		xs.sort(); ys.sort()
		for j in ys.size() - 1:
			var i := 0
			while i < xs.size() - 1:
				var f := _fondo(mios, celda.position + Vector2(xs[i] + 0.1, ys[j] + 0.1)); var i0 := i; i += 1
				while i < xs.size() - 1 and _fondo(mios, celda.position + Vector2(xs[i] + 0.1, ys[j] + 0.1)) == f: i += 1
				var u0: float = xs[i0] / 32.0; var u1: float = xs[i] / 32.0; var ya: float = Y.call(ys[j]); var yb: float = Y.call(ys[j + 1]); var s := -f + (0.02 if luz else 0.0)
				_cuadro(_sitio(c, lado, u0, ya, s), _sitio(c, lado, u1, ya, s), _sitio(c, lado, u1, yb, s), _sitio(c, lado, u0, yb, s), Rect2(px.position + Vector2(xs[i0], ys[j]), Vector2(xs[i] - xs[i0], ys[j + 1] - ys[j])), nor, k if luz else Color(g, g, g))
		if not luz: for q in mios: _cantos(c, lado, q, celda, px, Y, g)

static func _fondo(hs: Array, p: Vector2) -> float:
	var f := 0.0
	for q in hs: if str(q[5]) != "toldo" and p.x >= q[0] and p.x < q[0] + q[2] and p.y >= q[1] and p.y < q[1] + q[3]: f = q[4]
	return f

func _cantos(c: Vector2i, lado: int, q: Array, celda: Rect2, px: Rect2, Y: Callable, g: float) -> void:
	## Las jambas, el dintel y el umbral de un hueco, o la lona de un toldo, en lo que toca a esta casilla.
	var r := Rect2(q[0] - celda.position.x, q[1] - celda.position.y, q[2], q[3]); var a := Vector2(maxf(r.position.x, 0), maxf(r.position.y, 0)); var b := Vector2(minf(r.end.x, 32), minf(r.end.y, 32)); var s: float = -q[4]; var ya: float = Y.call(a.y); var yb: float = Y.call(b.y)
	if str(q[5]) == "toldo":
		var fa := s * (a.y - r.position.y) / r.size.y + 0.03; var fb := s * (b.y - r.position.y) / r.size.y + 0.03
		_cuadro(_sitio(c, lado, a.x / 32, ya, fa), _sitio(c, lado, b.x / 32, ya, fa), _sitio(c, lado, b.x / 32, yb, fb), _sitio(c, lado, a.x / 32, yb, fb), Rect2(px.position + a, b - a), Vector3.UP, Color(g, g, g)); return
	var t := Color(str(q[5])); var ancho := Vector3(DIRS[(lado + 1) % 4].x, 0, DIRS[(lado + 1) % 4].y)
	for v: Array in [[r.position.x, r.position.x >= 0 and r.position.x < 32, 1.0], [r.end.x, r.end.x > 0 and r.end.x <= 32, -1.0]]:
		if v[1]: var u: float = v[0] / 32.0; _cuadro(_sitio(c, lado, u, ya, 0), _sitio(c, lado, u, ya, s), _sitio(c, lado, u, yb, s), _sitio(c, lado, u, yb, 0), LISO, ancho * v[2] * signf(-s), t * (g * 0.84))
	for v: Array in [[r.position.y, r.position.y >= 0 and r.position.y < 32, 0.6 if s < 0 else 1.1], [r.end.y, r.end.y > 0 and r.end.y <= 32, 1.1 if s < 0 else 0.55]]:
		if v[1]: var y: float = Y.call(v[0]); _cuadro(_sitio(c, lado, a.x / 32, y, 0), _sitio(c, lado, b.x / 32, y, 0), _sitio(c, lado, b.x / 32, y, s), _sitio(c, lado, a.x / 32, y, s), LISO, Vector3.UP, t * (g * v[2]))

func _caja_en(c: Vector2i, lado: int, h0: float, h1: float, u0: float, u1: float, f0: float, f1: float, color: Color) -> void:
	## Un prisma pegado a la fachada: u, a lo ancho de la casilla según se mira; f, cuánto sale.
	var a := Vector3.ZERO; var b := Vector3.ZERO; var x := float(c.x); var z := float(c.y)
	match lado:
		0: a = Vector3(x + u0, h0, z + f0); b = Vector3(x + u1, h1, z + f1)
		1: a = Vector3(x + 1 - f1, h0, z + u0); b = Vector3(x + 1 - f0, h1, z + u1)
		2: a = Vector3(x + 1 - u1, h0, z + 1 - f1); b = Vector3(x + 1 - u0, h1, z + 1 - f0)
		_: a = Vector3(x + f0, h0, z + 1 - u1); b = Vector3(x + f1, h1, z + 1 - u0)
	prisma(a, b, color)

func _repisa(c: Vector2i, lado: int, h0: float, h1: float, f0: float, f1: float, i0: float, i1: float, color: Color) -> void:
	_caja_en(c, lado, h0, h1, i0, 1.0 - i1, f0, f1, color)

func _vuelo(c: Vector2i, lado: int, n: String, h0: float, h1: float, col: int, entero: bool, estilo: String) -> void:
	## Un balcón que sale de verdad: losa, antepecho con el mismo dibujo y costados.
	var s := 0.62; var i0 := 0.12 if col == 0 and not entero else 0.0; var i1 := 0.12 if col == 2 and not entero else 0.0; var dh := h1 - h0
	_repisa(c, lado, h0 - 0.02, h0 + 0.16, 0.0, s + 0.04, i0, i1, Color("#d3c4a6") if estilo != "oscuro" else Color("#8f5644"))
	var px := _casilla(n); var g16 := px.size.x / 16.0; var r := Rect2(px.position + Vector2(i0 * 16, 0) * g16, Vector2(16 * (1 - i0 - i1), 14) * g16); var x := float(c.x); var z := float(c.y); var a := Vector3.ZERO; var b := Vector3.ZERO; var nor: Vector3 = Vector3(-DIRS[lado].x, 0, -DIRS[lado].y)
	match lado:
		0: a = Vector3(x + i0, 0, z + s); b = Vector3(x + 1 - i1, 0, z + s)
		1: a = Vector3(x + 1 - s, 0, z + i0); b = Vector3(x + 1 - s, 0, z + 1 - i1)
		2: a = Vector3(x + 1 - i0, 0, z + 1 - s); b = Vector3(x + i1, 0, z + 1 - s)
		_: a = Vector3(x + s, 0, z + 1 - i0); b = Vector3(x + s, 0, z + i1)
	var y0 := Vector3(0, h0 + 0.16, 0); var y1 := Vector3(0, h1 + dh * 0.1, 0); var g: float = SOMBRA[(lado + 2) % 4]
	_cuadro(a + y1, b + y1, b + y0, a + y0, r, nor, Color(g, g, g)); _repisa(c, lado, h1 + dh * 0.1, h1 + dh * 0.16, s - 0.05, s + 0.04, i0, i1, Color("#6b4634") if estilo != "naranja" else Color("#e6dfd0"))
	for q in [[0, a], [2, b]]:
		if col != q[0]: continue
		var w: Vector3 = q[1] - nor * s; _cuadro(w + y1, q[1] + y1, q[1] + y0, w + y0, Rect2(px.position + Vector2(5, 0) * g16, Vector2(8, 14) * g16), Vector3.ZERO, Color(0.8, 0.8, 0.8))

func _luz(c: Vector2i, lado: int, h: int, n: String, k: Color) -> void:
	var desde := _c.size(); _pared(c, lado, alto(h), alto(h + 1), n, 0.02)
	for i in range(desde, _c.size()): _c[i] = k

# --- muebles y objetos ---
func _raiz(t: String) -> String:
	for k in GRUESO: if t == k or t.begins_with(k + "_"): return k
	return ""

func objetos(lista: Array, con_si := 0) -> Array:
	## Devuelve [lista de objetos con cuerpo, lista de carteles]. con_si: 0 todos, 1 solo los que dependen de algo, -1 solo los fijos.
	## Lo que tiene condición y no se cumple, no se pone; los fijos se pueden calcular en otro hilo.
	_vacia(); _tam = _indices[3]
	var carteles := []; var base := {}
	for o in lista:
		if o.has("si") and (con_si < 0 or not Narrativa.cumple(o.si)): continue
		if con_si > 0 and not o.has("si"):
			if o.get("capa", "normal") == "normal": base[Vector2i(int(o.x), int(o.y))] = o
			continue
		if o.t == "farola_luz" or o.t.begins_with("toldo"): continue                     # en 3D, la farola ya lleva su lámpara y su resplandor
		if o.t in ObraPatio.LUCES: ObraPatio.pon(self, o); continue
		if o.get("capa", "") == "encima": carteles.append(o); continue
		base[Vector2i(int(o.x), int(o.y))] = o if not base.has(Vector2i(int(o.x), int(o.y))) or o.get("capa", "normal") == "normal" else base[Vector2i(int(o.x), int(o.y))]
		var bl := _bloque(Vector2i(int(o.x), int(o.y))) if fuera else {}
		if not bl.is_empty() and o.t in EN_TEJADO:          # las antenas y chimeneas, arriba, en su azotea
			var de := _v.size(); var rr: Array = piezas[o.t]; _modelos.pon(o, Rect2(rr[0], rr[1], rr[2], rr[3]), o.x + o.get("dx", 0) / 16.0, rr[2] / 16.0, rr[3] / 16.0)
			for i in range(de, _v.size()): _v[i].y += altura(bl)
			continue
		if fuera and (o.t in ["aplique", "antena_torre", "baliza"] or not bl.is_empty() and o.get("capa", "") in ["suelo", "techo"]): continue
		if o.t.begins_with("coche_") and (o.t.ends_with("_n") or o.t.ends_with("_s")): _coche_largo(o); continue
		var r: Array = piezas[o.t]; var total := int(o.get("fotos", 1)); var px := Rect2(r[0], r[1], float(r[2]) / total, r[3])
		var w := px.size.x / 16.0; var h := px.size.y / 16.0
		var x0: float = o.x + o.get("dx", 0) / 16.0; var z1: float = o.y + 1 + o.get("dy", 0) / 16.0
		if ObraPortal.pon(self, o) or fuera and ObraPatio.pon(self, o) or _modelos.pon(o, px, x0, w, h): continue
		if o.t in PLANO:
			var z := z1 - 0.1 if o.get("capa", "") != "suelo" else float(o.y) + 0.5
			_de_pie(x0, z, w, h, px)
		elif o.get("capa", "") == "pared": _en_pared(o, px, w, h, x0)
		elif o.get("capa", "") == "suelo":
			_cuadro(Vector3(x0, 0.02, z1 - h), Vector3(x0 + w, 0.02, z1 - h), Vector3(x0 + w, 0.02, z1), Vector3(x0, 0.02, z1), px, Vector3.UP)
			if o.t == "umbral" and o.has("pasa"): _puerta_sur(o)
		elif CAJA.has(o.t): _caja(px, x0, z1, w, CAJA[o.t][0], CAJA[o.t][1])
		elif _raiz(o.t) != "": _silueta(o.t, px, Vector3(x0, 0, o.y + 1.0 - 0.06), GRUESO[_raiz(o.t)], o.get("espejo", false))
		else: carteles.append(o)
	for o in carteles.filter(func(q: Dictionary) -> bool: return q.t.begins_with("pantalla_")): _pantalla(o, base); carteles.erase(o)
	if d.ficha.has("obra"): ObraPortal.obra(self)
	var cuerpos := listas(); _vacia()
	for o in carteles: _cartel(o, base)
	_tam = _indices[2]
	return [cuerpos, listas(true)]

func _de_pie(x0: float, z: float, w: float, h: float, px: Rect2, y := 0.0, n := Vector3.BACK) -> void:
	_cuadro(Vector3(x0, y + h, z), Vector3(x0 + w, y + h, z), Vector3(x0 + w, y, z), Vector3(x0, y, z), px, n)

func _coche_largo(o: Dictionary) -> void:
	## Aparcado de norte a sur: el mismo perfil, girado.
	var t: String = o.t.left(-2); var r: Array = piezas[t]; var v: Array = piezas[o.t]; var w: float = r[2] / 16.0
	var centro := Vector3(o.x + (o.get("dx", 0) + v[2] / 2.0) / 16.0, 0, o.y + 1 - w / 2)
	var desde := _v.size(); _silueta(t, Rect2(r[0], r[1], r[2], r[3]), Vector3(-w / 2, 0, 0.9), GRUESO[_raiz(t)])
	var g := Transform3D(Basis(Vector3.UP, PI / 2 if o.t.ends_with("_n") else -PI / 2), centro)
	for i in range(desde, _v.size()): _v[i] = g * _v[i]; _n[i] = g.basis * _n[i]

func _en_pared(o: Dictionary, px: Rect2, w: float, h: float, x0: float) -> void:
	## Cuadros, puertas y rótulos: pegados a la pared que tienen debajo, a la altura a la que están dibujados.
	var zf := int(o.y) + 1; var cx := clampi(floori(x0 + w / 2), d.region.position.x, d.region.end.x - 1)
	while zf < d.region.end.y and (_es_bloque(Vector2i(cx, zf)) if fuera else not d.es_suelo(Vector2i(cx, zf))): zf += 1
	if zf >= d.region.end.y: return
	var y: float = zf - (o.y + 1) - o.get("dy", 0) / 16.0
	if fuera: y = alto(maxf(y, 0))
	var z := zf + 0.03 + (0.02 if o.has("habla") else 0.0) + 0.0005 * (absi(hash(o.t)) % 20)
	if o.t.begins_with("toldo"):
		_cuadro(Vector3(x0, y + h, z), Vector3(x0 + w, y + h, z), Vector3(x0 + w, y + h * 0.35, z + 1.1), Vector3(x0, y + h * 0.35, z + 1.1), px, Vector3.BACK); return
	_de_pie(x0, z, w, minf(h, techo - y) if not fuera else h, px, y)
	if o.t == "piloto": for i in range(_c.size() - 6, _c.size()): _c[i] = Color(1, 1, 1, 0)

func _puerta_sur(o: Dictionary) -> void:
	## Las salidas por abajo no se ven en la vista aérea; en primera persona hace falta ver la puerta.
	var r: Array = piezas["puerta_calle"]; var z: float = o.y + 1 - 0.03; var x: float = o.x
	_cuadro(Vector3(x + 2, 2.4, z), Vector3(x, 2.4, z), Vector3(x, 0, z), Vector3(x + 2, 0, z), Rect2(r[0], r[1], r[2], r[3]), Vector3.FORWARD)

# --- cuerpos sencillos, de color liso ---
func prisma(a: Vector3, b: Vector3, c: Color, piel := LISO) -> void:
	var t := func(g: float) -> Color: return Color(c.r * g, c.g * g, c.b * g)
	_cuadro(Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), piel, Vector3.BACK, c)
	_cuadro(Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), piel, Vector3.FORWARD, t.call(0.86))
	_cuadro(Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), piel, Vector3.RIGHT, t.call(0.78))
	_cuadro(Vector3(a.x, b.y, a.z), Vector3(a.x, b.y, b.z), Vector3(a.x, a.y, b.z), Vector3(a.x, a.y, a.z), piel, Vector3.LEFT, t.call(0.78))
	_cuadro(Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z), piel, Vector3.UP, t.call(1.08))
	if a.y > 0.1: _cuadro(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z), piel, Vector3.ZERO, t.call(0.55))

func viga(a: Vector3, b: Vector3, g: float, c: Color, ancho := 0.0) -> void:
	## Un palo inclinado de a a b; «ancho», si es una tabla (a lo largo de z).
	var z := Vector3(0, 0, maxf(g, ancho) / 2); var eje := (b - a).normalized(); var n := eje.cross(Vector3.BACK).normalized() * g / 2
	if ancho == 0.0 and absf(eje.z) > 0.1: z = Vector3(g / 2, 0, 0); n = eje.cross(Vector3.RIGHT).normalized() * g / 2
	var q := [z + n, z - n, -z - n, -z + n]
	for i in 4: var u: Vector3 = q[i]; var v: Vector3 = q[(i + 1) % 4]; _cuadro(a + u, b + u, b + v, a + v, LISO, Vector3.ZERO, c * [0.9, 1.0, 0.8, 1.06][i])

func hoja(a: Vector3, b: Vector3, g: float, c: Color) -> void:
	var s := (b - a).cross(Vector3.UP).normalized() * g / 2; var q := Vector3(0, -0.08, 0)
	_cuadro(a, b, b + s * 0.4 + q, a + s + q, LISO, Vector3.ZERO, c); _cuadro(a, b, b - s * 0.4 + q, a - s + q, LISO, Vector3.ZERO, c * 0.85)

func disco(p: Vector3, r: float, c: Color, inclina := 0.0) -> void:
	var v := Vector3(0, cos(inclina), -sin(inclina)) * r; var u := Vector3(r, 0, 0)
	for i in 6: var a := i * TAU / 12 * 2; var b := a + TAU / 12; var e := b + TAU / 12; _cuadro(p, p + u * cos(a) + v * sin(a), p + u * cos(b) + v * sin(b), p + u * cos(e) + v * sin(e), LISO, Vector3.BACK, c)

func tapa(p: Vector3, r: float, grueso: float, c: Color) -> void:
	## Cilindro con la cara de arriba en p.
	for i in 12:
		var a := i * TAU / 12; var b := a + TAU / 12; var u := Vector3(cos(a), 0, sin(a)) * r; var v := Vector3(cos(b), 0, sin(b)) * r; var y := Vector3(0, grueso, 0)
		_cuadro(p + u, p + v, p + v - y, p + u - y, LISO, Vector3.ZERO, c * (0.84 + 0.14 * sin((a + b) / 2)))
		if i % 2 == 0: var w := Vector3(cos(b + TAU / 12), 0, sin(b + TAU / 12)) * r; _cuadro(p, p + u, p + v, p + w, LISO, Vector3.UP, c * 1.06)

func bola(p: Vector3, r: float, c: Color, piel := LISO, filas := 4, lados := 8) -> void:
	for j in filas:
		var t0 := PI * j / filas; var t1 := PI * (j + 1) / filas
		for i in lados:
			var a := i * TAU / lados; var b := a + TAU / lados; var f := func(t: float, q: float) -> Vector3: return p + Vector3(sin(t) * cos(q), cos(t), sin(t) * sin(q)) * r
			_cuadro(f.call(t0, a), f.call(t0, b), f.call(t1, b), f.call(t1, a), piel, Vector3.ZERO, c * (1.1 - 0.5 * (j + 0.5) / filas) * (0.96 + 0.06 * sin(a + 0.8)))

func cruz(px: Rect2, p: Vector3, n: int) -> void:
	## Hojas y ramas: varios planos cruzados por el centro; se ven bien desde cualquier lado.
	var w := px.size.x / 32.0; var h := px.size.y / 16.0
	for i in n: var a := i * PI / n + 0.2; var u := Vector3(cos(a), 0, sin(a)) * w; var y := Vector3(0, h, 0); _cuadro(p - u + y, p + u + y, p + u, p - u, px, Vector3.ZERO, Color.WHITE * (0.94 + 0.06 * (i % 2)))

func placa(px: Rect2, p: Vector3, detras: Color) -> void:
	var w := px.size.x / 16.0; var h := px.size.y / 16.0; _de_pie(p.x - w / 2, p.z, w, h, px, p.y - h); prisma(Vector3(p.x - w / 2 + 0.06, p.y - h + 0.06, p.z - 0.05), Vector3(p.x + w / 2 - 0.06, p.y - 0.06, p.z - 0.01), detras)

func caja_dibujo(px: Rect2, p: Vector3, fondo: float) -> void:
	var w := px.size.x / 16.0; var h := px.size.y / 16.0
	for s: float in [-1, 1]:
		_de_pie(p.x - w / 2, p.z + s * fondo / 2, w, h, px, p.y); var x := p.x + s * (w / 2 - 0.01)
		_cuadro(Vector3(x, p.y + h, p.z - fondo / 2), Vector3(x, p.y + h, p.z + fondo / 2), Vector3(x, p.y, p.z + fondo / 2), Vector3(x, p.y, p.z - fondo / 2), px, Vector3.ZERO, Color(0.8, 0.8, 0.8))
	_cuadro(Vector3(p.x - w / 2, p.y + h, p.z - fondo / 2), Vector3(p.x + w / 2, p.y + h, p.z - fondo / 2), Vector3(p.x + w / 2, p.y + h, p.z + fondo / 2), Vector3(p.x - w / 2, p.y + h, p.z + fondo / 2), Rect2(px.position + Vector2(3, 3), Vector2(4, 1)), Vector3.UP)

func vidrio(x: float, z0: float, z1: float, y0: float, y1: float) -> void:
	for s: float in [-0.035, 0.085]: _cuadro(Vector3(x + s, y1, z0), Vector3(x + s, y1, z1), Vector3(x + s, y0, z1), Vector3(x + s, y0, z0), LISO, Vector3.ZERO, Color("#6f93ad"))

static var _perfiles := {}                 # dibujo -> radio en cada fila
func torno(px: Rect2, p: Vector3, hojas := Color.TRANSPARENT) -> void:
	## Da cuerpo a lo redondo haciendo girar su silueta: copas, tiestos, bombonas.
	if not _perfiles.has(px):
		var im: Image = MapaVista.hoja().get_region(Rect2i(px)); var f := []
		for y in im.get_height():
			var a := -1; var b := -1
			for x in im.get_width():
				if im.get_pixel(x, y).a > 0.5: b = x + 1; a = x if a < 0 else a
			if a >= 0: f.append([y, a, b])
		var l := [f[0]]                                     # solo las filas donde cambia el perfil
		for i in range(1, f.size() - 1): if absi((f[i][2] - f[i][1]) - (l[-1][2] - l[-1][1])) > 2 or f[i][0] - l[-1][0] > 7: l.append(f[i])
		l.append(f[-1]); _perfiles[px] = l
	var l: Array = _perfiles[px]; var h := px.size.y / 16.0; var lados := 10
	for j in l.size() - 1:
		var r0: float = (l[j][2] - l[j][1]) / 32.0; var r1: float = (l[j + 1][2] - l[j + 1][1]) / 32.0; var y0: float = h - l[j][0] / 16.0; var y1: float = h - l[j + 1][0] / 16.0
		if absf(r0 - r1) > 0.25 and l[j + 1][0] - l[j][0] <= 1: y1 = y0
		var m: float = (l[j + 1][1] + l[j + 1][2]) / 2.0; var semi: float = maxf((l[j + 1][2] - l[j + 1][1]) / 2.0 - 1.5, 0.5)
		for i in lados:
			var a := i * TAU / lados; var b := a + TAU / lados; var u := Vector3(cos(a), 0, sin(a)); var v := Vector3(cos(b), 0, sin(b)); var ua := m + cos(a) * semi; var ub := m + cos(b) * semi; var g := 0.9 + 0.12 * sin((a + b) / 2) + (0.06 if r1 > r0 else -0.12 if r1 < r0 - 0.02 else 0.0)
			_cuadro(p + u * r0 + Vector3(0, y0, 0), p + v * r0 + Vector3(0, y0, 0), p + v * r1 + Vector3(0, y1, 0), p + u * r1 + Vector3(0, y1, 0), HOJAS if hojas.a > 0 and r0 + r1 > 0.3 else Rect2(px.position + Vector2(ua, l[j][0] + 0.5), Vector2(ub - ua, l[j + 1][0] - l[j][0])), Vector3.ZERO, hojas * g if hojas.a > 0 and r0 + r1 > 0.3 else Color(g, g, g))

func _caja(px: Rect2, x0: float, z1: float, w: float, fondo: float, frente: int) -> void:
	var h := frente / 16.0; var arriba := Rect2(px.position, Vector2(px.size.x, px.size.y - frente)); var cara := Rect2(px.position + Vector2(0, px.size.y - frente), Vector2(px.size.x, frente))
	var z0 := z1 - fondo; var g := Color(0.8, 0.8, 0.8)
	_cuadro(Vector3(x0, h, z0), Vector3(x0 + w, h, z0), Vector3(x0 + w, h, z1), Vector3(x0, h, z1), arriba, Vector3.UP)
	_de_pie(x0, z1, w, h, cara); _de_pie(x0, z0, w, h, cara)
	for x: float in [x0 + 0.02, x0 + w - 0.02]: _cuadro(Vector3(x, h, z0), Vector3(x, h, z1), Vector3(x, 0, z1), Vector3(x, 0, z0), cara, Vector3.ZERO, g)

func _silueta(t: String, px: Rect2, p: Vector3, fondo: float, espejo := false) -> void:
	## Da cuerpo a un dibujo de perfil: la cara, la espalda y un canto por cada borde del contorno.
	_cerrojo.lock()
	if not _grosor.has(t): _grosor[t] = _contorno(px)
	_cerrojo.unlock()
	var w := px.size.x / 16.0; var h := px.size.y / 16.0; var z0 := p.z - fondo
	var X := func(x: float) -> float: return p.x + (w - x / 16.0 if espejo else x / 16.0)
	var Y := func(y: float) -> float: return h - y / 16.0
	for z: float in [p.z, z0]:
		_cuadro(Vector3(X.call(0), h, z), Vector3(X.call(px.size.x), h, z), Vector3(X.call(px.size.x), 0, z), Vector3(X.call(0), 0, z), px, Vector3(0, 0, 1 if z == p.z else -1))
	if t.begins_with("coche_"): _chapa(t, px, X, Y, p.z, z0); return
	for s in _grosor[t]:                                 # [horizontal, fijo, desde, hasta, píxel de color]
		if s[0]:
			var y: float = Y.call(s[1]); var r := Rect2(px.position + Vector2(s[2], s[4]), Vector2(s[3] - s[2], 1))
			_cuadro(Vector3(X.call(s[2]), y, z0), Vector3(X.call(s[3]), y, z0), Vector3(X.call(s[3]), y, p.z), Vector3(X.call(s[2]), y, p.z), r, Vector3.ZERO, Color(1.08, 1.08, 1.08))
		else:
			var x: float = X.call(s[1]); var r := Rect2(px.position + Vector2(s[4], s[2]), Vector2(1, s[3] - s[2]))
			_cuadro(Vector3(x, Y.call(s[2]), z0), Vector3(x, Y.call(s[2]), p.z), Vector3(x, Y.call(s[3]), p.z), Vector3(x, Y.call(s[3]), z0), r, Vector3.ZERO, Color(0.8, 0.8, 0.8))

static var _chapas := {}                   # coche -> [puntos del techo, colores]
func _chapa(t: String, px: Rect2, X: Callable, Y: Callable, z1: float, z0: float) -> void:
	## Capó, lunas, techo y maletero como planos inclinados, en vez de escalones de un píxel.
	_cerrojo.lock()
	if not _chapas.has(t):
		var im: Image = MapaVista.hoja().get_region(Rect2i(px)); var w := im.get_width(); var pts := PackedVector2Array()
		for x in w:
			for y in im.get_height():
				if im.get_pixel(x, y).a > 0.5: pts.append(Vector2(x + 0.5, y + 0.3)); break
		var a := pts[0]; var b := pts[-1]; var bajo := im.get_height() - 5.0
		pts = _simplifica(pts, 1.0); pts.insert(0, Vector2(a.x - 0.5, bajo)); pts.append(Vector2(b.x + 0.5, bajo)); var col := []
		for i in pts.size() - 1: var m := (pts[i] + pts[i + 1]) / 2; col.append(im.get_pixel(clampi(int(m.x), 2, w - 3), clampi(int(m.y) + 3, 0, im.get_height() - 1)))
		var chapa: Color = im.get_pixel(w / 2, int(im.get_height() * 0.62)); _chapas[t] = [pts, col, chapa]
	_cerrojo.unlock()
	var c: Array = _chapas[t]; var pts: PackedVector2Array = c[0]; var g := z1 - z0
	for i in pts.size() - 1:
		var a := pts[i]; var b := pts[i + 1]; var pend := absf(b.y - a.y) / maxf(absf(b.x - a.x), 0.01); var luna := pend > 0.35 and pend < 3.0 and a.distance_to(b) > 5.0 and minf(a.y, b.y) < px.size.y * 0.35
		var tono: Color = c[2] * (1.12 if pend < 0.35 else 0.85); tono.a = 1.0
		_cuadro(Vector3(X.call(a.x), Y.call(a.y), z0), Vector3(X.call(b.x), Y.call(b.y), z0), Vector3(X.call(b.x), Y.call(b.y), z1), Vector3(X.call(a.x), Y.call(a.y), z1), LISO, Vector3.ZERO, tono)
		if luna:
			var n := Vector3(Y.call(a.y) - Y.call(b.y), X.call(b.x) - X.call(a.x), 0).normalized() * 0.012; if n.y < 0: n = -n
			var a2 := a.lerp(b, 0.08); var b2 := a.lerp(b, 0.92); _cuadro(Vector3(X.call(a2.x), Y.call(a2.y), z0 + g * 0.09) + n, Vector3(X.call(b2.x), Y.call(b2.y), z0 + g * 0.09) + n, Vector3(X.call(b2.x), Y.call(b2.y), z1 - g * 0.09) + n, Vector3(X.call(a2.x), Y.call(a2.y), z1 - g * 0.09) + n, LISO, Vector3.ZERO, Color("#2b3d4e"))
		if pend >= 3.0:                                  # frontal y trasera: parachoques y faros o pilotos
			var x: float = X.call((a.x + b.x) / 2) + 0.01 * signf(X.call((a.x + b.x) / 2) - X.call(px.size.x / 2)); var arr: float = maxf(Y.call(a.y), Y.call(b.y)); var aba: float = minf(Y.call(a.y), Y.call(b.y))
			if arr - aba < 0.3: continue
			_cuadro(Vector3(x, aba + 0.2, z0), Vector3(x, aba + 0.2, z1), Vector3(x, aba, z1), Vector3(x, aba, z0), LISO, Vector3.ZERO, Color("#3a3d44"))
			var faro := Color("#e9dfb4") if (a.x + b.x) / 2 > px.size.x / 2 else Color("#a8242c")      # en el dibujo, el morro está a la derecha
			for q in [[0.05, 0.27], [0.73, 0.95]]: _cuadro(Vector3(x, arr - 0.08, z0 + g * q[0]), Vector3(x, arr - 0.08, z0 + g * q[1]), Vector3(x, arr - 0.28, z0 + g * q[1]), Vector3(x, arr - 0.28, z0 + g * q[0]), LISO, Vector3.ZERO, faro)
			var s := signf(x - X.call(px.size.x / 2)) * 0.01; _cuadro(Vector3(x + s, aba + 0.34, z0 + g * 0.36), Vector3(x + s, aba + 0.34, z0 + g * 0.64), Vector3(x + s, aba + 0.22, z0 + g * 0.64), Vector3(x + s, aba + 0.22, z0 + g * 0.36), LISO, Vector3.ZERO, Color("#d9d9d2"))

static func _simplifica(l: PackedVector2Array, tol: float) -> PackedVector2Array:
	if l.size() < 3: return l
	var k := 0; var m := 0.0; var u := (l[-1] - l[0]).normalized()
	for i in range(1, l.size() - 1): var q := absf((l[i] - l[0]).cross(u)); if q > m: m = q; k = i
	if m <= tol: return PackedVector2Array([l[0], l[-1]])
	var a := _simplifica(l.slice(0, k + 1), tol); a.remove_at(a.size() - 1); a.append_array(_simplifica(l.slice(k), tol)); return a

static func _contorno(px: Rect2) -> Array:
	var im: Image = MapaVista.hoja().get_region(Rect2i(px)); var w := im.get_width(); var h := im.get_height(); var r := []
	var hay := func(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < w and y < h and im.get_pixel(x, y).a > 0.5
	for y in h:                                          # cantos de arriba
		var x := 0
		while x < w:
			if hay.call(x, y) and not hay.call(x, y - 1):
				var x0 := x
				while x < w and hay.call(x, y) and not hay.call(x, y - 1): x += 1
				r.append([true, y, x0, x, mini(y + (2 if hay.call(x0, y + 2) else 0), h - 1)])
			else: x += 1
	for lado in [-1, 1]:
		for x in w:
			var y := 0
			while y < h:
				if hay.call(x, y) and not hay.call(x + lado, y):
					var y0 := y
					while y < h and hay.call(x, y) and not hay.call(x + lado, y): y += 1
					r.append([false, x if lado < 0 else x + 1, y0, y, clampi(x - lado * 2, 0, w - 1)])
				else: y += 1
	return r

func _pantalla(o: Dictionary, base: Dictionary) -> void:
	## Lo que se ve en una tele o un portátil: pegado a su cara de delante y con luz propia (alfa 0 en el color).
	var r: Array = piezas[o.t]; var w: float = r[2] / 16.0 / int(o.get("fotos", 1)); var b: Dictionary = base.get(Vector2i(int(o.x), int(o.y)), o)
	_de_pie(o.x + o.get("dx", 0) / 16.0, b.y + 0.94 + 0.012, w, r[3] / 16.0, Rect2(r[0], r[1], w * 16, r[3]), -o.get("dy", 0) / 16.0)
	for i in range(_c.size() - 6, _c.size()): _c[i] = Color(1, 1, 1, 0)

func _cartel(o: Dictionary, base: Dictionary) -> void:
	var r: Array = piezas[o.t]; var total := int(o.get("fotos", 1)); var px := Rect2(r[0], r[1], float(r[2]) / total, r[3])
	var w := px.size.x / 16.0; var h := px.size.y / 16.0; var x0: float = o.x + o.get("dx", 0) / 16.0; var y0 := 0.0
	var pie := Vector3(x0 + w / 2, 0, o.y + 0.6); var delante := 0.0
	if o.get("capa", "") == "encima":                    # va montado en otro: gira con él
		var b: Dictionary = base.get(Vector2i(int(o.x), int(o.y)), {}); y0 = -o.get("dy", 0) / 16.0; delante = 1.0
		if not b.is_empty():
			var bw: float = piezas[b.t][2] / 16.0; var bx: float = b.x + b.get("dx", 0) / 16.0
			pie = Vector3(bx + bw / 2, 0, b.y + 0.6)
			if _raiz(b.t) != "" or CAJA.has(b.t): pie.z = b.y + 1.0; pie.x = x0 + w / 2; y0 = minf(y0, 2.2)
			if b.has("dy") and b.get("capa", "normal") == "normal": y0 += b.dy / 16.0
	elif o.has("dy") and o.dy < -4: y0 = -o.dy / 16.0
	var iz := x0 - pie.x; var p := (px.position + Vector2(0.02, 0.02)) / _tam; var q := (px.end - Vector2(0.02, 0.02)) / _tam
	if o.get("espejo", false): var t := p.x; p.x = q.x; q.x = t
	var e := [Vector2(iz, y0 + h), Vector2(iz + w, y0 + h), Vector2(iz + w, y0), Vector2(iz, y0)]; var u := [p, Vector2(q.x, p.y), q, Vector2(p.x, q.y)]
	for i in [0, 1, 2, 0, 2, 3]: _v.append(pie); _w.append(e[i]); _u.append(u[i]); _n.append(Vector3(1.0 if o.get("brilla", false) or o.t in ["llamas"] else 0.0, delante, 0)); _c.append(Color.WHITE)

func coche(t: String) -> ArrayMesh:
	## Un coche suelto, para el tráfico. El origen, en el centro, a ras de suelo; mira al este.
	_vacia(); _tam = _indices[3]; var r: Array = piezas[t]
	_silueta(t, Rect2(r[0], r[1], r[2], r[3]), Vector3(-r[2] / 32.0, 0, 0.85), 1.7); return malla()

# --- luz ---
func lucernario(lista: Array, r0: Rect2i) -> Array:
	## Pinta en dos imágenes (fija y parpadeante) cuánta luz llega a cada media casilla. Las paredes tapan.
	var w := r0.size.x * 2; var h := r0.size.y * 2
	var im := [PackedFloat32Array(), PackedFloat32Array()]
	for k in 2: im[k].resize(w * h * 3)
	for l in lista:                                      # [x, y, radio, color·energía, viva, tapan las paredes]
		var r: float = l[2]; var cx: float = l[0] - r0.position.x; var cy: float = l[1] - r0.position.y; var col: Color = l[3]; var b: PackedFloat32Array = im[1 if l[4] else 0]
		var foco := Vector2i(floori(l[0]), floori(l[1]))
		var visto := {}
		for y in range(maxi(int((cy - r) * 2), 0), mini(int((cy + r) * 2) + 1, h)):
			for x in range(maxi(int((cx - r) * 2), 0), mini(int((cx + r) * 2) + 1, w)):
				var q := Vector2((x + 0.5) / 2 - cx, (y + 0.5) / 2 - cy).length() / r
				if q >= 1.0: continue
				if l[5]:
					var c := Vector2i(x / 2, y / 2) + r0.position
					if not visto.has(c): visto[c] = d.se_ven(foco, c)
					if not visto[c]: continue
				var f := (1.0 - q) * (1.0 - q * 0.6); var i := (y * w + x) * 3
				b[i] += col.r * f; b[i + 1] += col.g * f; b[i + 2] += col.b * f
		im[1 if l[4] else 0] = b
	return im.map(func(a: PackedFloat32Array) -> Image: return Image.create_from_data(w, h, false, Image.FORMAT_RGBF, a.to_byte_array()))
