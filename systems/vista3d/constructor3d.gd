class_name Constructor3D
extends RefCounted
## Levanta un mapa en tres dimensiones a partir de las mismas fichas que la vista desde arriba.
## Una casilla mide 1; x es x, el sur del mapa es +z. No hay contenido propio: si cambia el mapa, cambia el 3D.
const TECHO := 3.0
const BLOQUE := "tuvX"                     # letras que en la calle son edificio visto desde arriba
const PLANTAS := 5
const DIRS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const SOMBRA := [0.86, 0.78, 1.0, 0.78]    # cada orientación con su claridad: así se leen las esquinas
## Cómo se pone en pie cada dibujo. Lo que no está aquí es un cartel que mira a la cámara.
##   grueso: silueta con fondo (coches, muebles)   caja: visto desde arriba (cama)   plano: valla a lo ancho   lado: valla a lo largo
const GRUESO := {"coche_mini": 1.7, "coche_util": 1.7, "coche_berlina": 1.7, "coche_furgon": 1.9, "coche_camper": 2.0, "contenedor": 1.1, "sofa": 0.9, "armario": 0.9, "estanteria": 0.6, "nevera": 0.9, "lavadora": 0.9,
	"cocina_gas": 0.9, "encimera": 0.9, "fregadero": 0.9, "tele": 0.7, "tocadiscos": 0.7, "ampli": 0.5, "estufa": 0.5, "cajas": 0.9, "mesilla": 0.8, "zapatero": 0.6, "jardinera": 0.9, "kiosco": 2.0, "banco": 0.7,
	"pilar": 1.25, "trastero": 1.0, "moto": 0.35, "bici": 0.15, "lavabo": 0.6, "vater": 0.7, "escritorio": 0.9, "mesa_cocina": 0.9, "belen": 0.9, "aire": 0.7, "seto": 0.9, "deposito": 1.5, "tobogan": 0.8, "carrito": 0.8, "pozo": 1.5}
const CAJA := {"cama": [3.0, 10], "banera": [2.0, 10], "mesa_baja": [0.9, 10], "fuente_patio": [2.4, 12], "hamaca": [1.0, 6]}
const PLANO := ["valla", "valla_piscina", "verja", "barandilla", "pretil", "pergola", "puerta_rampa", "pintada"]
const LADO := {"valla_lado": "valla", "valla_piscina_v": "valla_piscina", "barandilla_lado": "barandilla"}
const TEJADO := ["chimenea", "antena_tele", "parabolica", "claraboya", "antena_torre", "baliza"]
static var _grosor := {}                   # dibujo -> malla extruida (se comparte)
var d: MapaDatos
var idx: Dictionary
var piezas: Dictionary
var fuera := false
var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _u := PackedVector2Array(); var _c := PackedColorArray(); var _w := PackedVector2Array()
var _tam := Vector2(512, 512)
var _baja := 0.0                          # para lo que se ve desde un balcón

func _init(datos: MapaDatos) -> void:
	_tam = Vector2(load("res://art/casillas.png").get_size()); d = datos; fuera = d.ficha.get("exterior", false)
	idx = Catalogo.leer_json("res://art/casillas.json"); MapaVista.existe_pieza("cama"); piezas = MapaVista._piezas

static func alto(h: float) -> float:
	## En la calle, las plantas de arriba son algo más altas que en el dibujo: desde el suelo se verían aplastadas.
	return h * 1.13 if h <= 3.0 else 3.39 + (h - 3.0) * 1.35

# --- piezas básicas ---
func _vacia() -> void:
	_v = PackedVector3Array(); _n = PackedVector3Array(); _u = PackedVector2Array(); _c = PackedColorArray(); _w = PackedVector2Array()

func _cuadro(a: Vector3, b: Vector3, c: Vector3, e: Vector3, r: Rect2, n: Vector3, color := Color.WHITE) -> void:
	## Esquinas: arriba izquierda, arriba derecha, abajo derecha, abajo izquierda. r, en píxeles del dibujo.
	var p := (r.position + Vector2(0.02, 0.02)) / _tam; var q := (r.end - Vector2(0.02, 0.02)) / _tam
	_v.append_array([a, b, c, a, c, e])
	_u.append_array([p, Vector2(q.x, p.y), q, p, q, Vector2(p.x, q.y)])
	for _i in 6: _n.append(n); _c.append(color)

func malla(con_uv2 := false) -> ArrayMesh:
	var m := ArrayMesh.new()
	if _v.is_empty(): return m
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_COLOR] = _c
	if con_uv2: a[Mesh.ARRAY_TEX_UV2] = _w
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

func _casilla(n: String) -> Rect2:
	return Rect2(idx[n][0] * 16, idx[n][1] * 16, 16, 16)

func _pared(c: Vector2i, k: int, h0: float, h1: float, n: String, hacia := 0.0, color := -1.0, recorte := 0) -> void:
	## Trozo de pared en el borde de la casilla c (de suelo) que mira hacia dentro de ella. k: lado donde está la pared.
	if not idx.has(n): return
	var x := float(c.x); var z := float(c.y); var s: float = SOMBRA[(k + 2) % 4] if color < 0 else color; var a: Vector3; var b: Vector3; var nor: Vector3
	match k:                                            # a = izquierda según se mira, b = derecha
		0: a = Vector3(x, 0, z + hacia); b = Vector3(x + 1, 0, z + hacia); nor = Vector3(0, 0, 1)
		1: a = Vector3(x + 1 - hacia, 0, z); b = Vector3(x + 1 - hacia, 0, z + 1); nor = Vector3(-1, 0, 0)
		2: a = Vector3(x + 1, 0, z + 1 - hacia); b = Vector3(x, 0, z + 1 - hacia); nor = Vector3(0, 0, -1)
		_: a = Vector3(x + hacia, 0, z + 1); b = Vector3(x + hacia, 0, z); nor = Vector3(1, 0, 0)
	var u0 := Vector3(0, h0 + _baja, 0); var u1 := Vector3(0, h1 + _baja, 0)
	var px := _casilla(n); px.position.y += recorte; px.size.y -= recorte
	_cuadro(a + u1, b + u1, b + u0, a + u0, px, nor, Color(s, s, s))

func _suelo(c: Vector2i, n: String, y := 0.0, color := Color.WHITE) -> void:
	if not idx.has(n): return
	_cuadro(Vector3(c.x, y, c.y), Vector3(c.x + 1, y, c.y), Vector3(c.x + 1, y, c.y + 1), Vector3(c.x, y, c.y + 1), _casilla(n), Vector3.UP, color)

func _es_bloque(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < d.ancho and c.y < d.alto and (BLOQUE + "ceT56789").contains(d.letra(c))

# --- suelos, paredes y fachadas ---
func fijo() -> ArrayMesh:
	_vacia()
	for y in d.alto: for x in d.ancho:
		var c := Vector2i(x, y); var l := d.letra(c)
		if l == " " or l == "#" or (fuera and _es_bloque(c)): continue
		var aire := d.al_aire(c)
		_suelo(c, d.casilla(c), -0.12 if d.ficha.leyenda[l].get("orla", "") == "orilla" else 0.0)
		var o := d.orla(c); if o != "": _suelo(c, o, 0.01)
		if not aire:
			var px := _casilla("pared/yeso/alta/0"); px.position.y += 6; px.size.y = 8
			_cuadro(Vector3(x, TECHO, y), Vector3(x + 1, TECHO, y), Vector3(x + 1, TECHO, y + 1), Vector3(x, TECHO, y + 1), px, Vector3.DOWN, Color(0.62, 0.6, 0.64))
		if not fuera: _muros(c, aire)
	if fuera: _fachadas(false)
	elif d.ficha.get("vista", "") == "patio": _patio_debajo(false)
	return malla()

func _muros(c: Vector2i, aire: bool) -> void:
	var p: String = d.ficha.leyenda[d.letra(c)].get("pared", "yeso")
	for k in 4:
		var v: Vector2i = c + DIRS[k]
		var dentro := v.x >= 0 and v.y >= 0 and v.x < d.ancho and v.y < d.alto
		if aire and not dentro: _pared(c, k, 0, 1.1, "pared/%s/baja/0" % p); continue
		if not dentro or d.letra(v) == "#" or (d.letra(v) == " " and not aire):
			_pared(c, k, 0, 1, "pared/%s/baja/0" % p)
			for h in [1, 2]: _pared(c, k, h, h + 1, "pared/%s/alta/%d" % [p, (absi(hash([c.x, c.y, k, h])) % 3) if h == 1 else 0], 0.0, -1.0, 5 if h == 1 else 0)      # el remate oscuro, solo junto al techo

func ventanas() -> ArrayMesh:
	_vacia(); 
	if fuera: _fachadas(true)
	elif d.ficha.get("vista", "") == "patio": _patio_debajo(true)
	return malla()

func _patio_debajo(luz: bool) -> void:
	## Lo que se ve desde el balcón: el patio de la comunidad, dos plantas más abajo, y el bloque de enfrente.
	var piso := -alto(5.0); _baja = piso
	var e := {"estilo": "beis", "semilla": 3, "bajos": []}; e.erase("bajos")
	for x in range(-30, 62): _columna(Vector2i(x, -24), Vector2i(x, -23), 0, [e, floori((x + 30) / 3.0), (x + 30) % 3], -1, luz)
	_baja = 0.0
	if luz: return
	for y in range(-23, 9): for x in range(-30, 62):
		var agua := x > -4 and x < 12 and y > -17 and y < -7; var hierba := x > -7 and x < 24 and y > -19 and y < -5
		_suelo(Vector2i(x, y), "suelo/agua/0" if agua else ("suelo/cesped/0" if hierba else "suelo/patio/0"), piso)

func _estilo(b: Vector2i) -> Array:
	## El de la fachada declarada más cercana, para que los costados de un bloque casen con su frente.
	var mejor := 1e9; var r := ["ladrillo", 3]
	for e in d.ficha.edificios:
		var dx := maxf(maxf(e.x - b.x, b.x - (e.x + e.modulos * 3 - 1)), 0); var dy := absf(e.y - 7 - b.y)
		if dx + dy < mejor: mejor = dx + dy; r = [e.estilo, int(e.semilla)]
	return r if mejor < 45 and b.x > 5 else ["ladrillo", 7 + b.x]

func _fachadas(luz: bool) -> void:
	var frente := {}                                    # casilla de la base -> [edificio, módulo, columna]
	for e in d.ficha.edificios:
		for k in int(e.modulos) * 3: frente[Vector2i(int(e.x) + k, int(e.y))] = [e, k / 3, k % 3]
	var portal := {}                                    # entradas a los portales por el patio
	for o in d.ficha.objetos: if o.t == "porche": for i in 3: portal[Vector2i(int(o.x) + i, int(o.y))] = 2 - i
	for y in d.alto: for x in d.ancho:
		var b := Vector2i(x, y)
		if not _es_bloque(b): continue
		for k in 4:
			var c: Vector2i = b + DIRS[k]
			if c.x < 0 or c.y < 0 or c.x >= d.ancho or c.y >= d.alto or _es_bloque(c): continue
			var lado := (k + 2) % 4; var l := d.letra(b)
			if l == "T":
				if not luz: for h in 3: _pared(c, lado, h, h + 1, "suelo/tapia%d/0" % (1 if h == 1 else 0))
				continue
			if (BLOQUE).contains(l) == false:           # el centro comercial y el muro largo
				if not luz: for h in 5: _pared(c, lado, h * 1.3, h * 1.3 + 1.3, "suelo/centro%d/0" % (4 - h))
				continue
			_columna(b, c, lado, frente.get(b) if k == 2 else null, portal.get(b, -1) if k == 0 else -1, luz)

func _columna(b: Vector2i, c: Vector2i, lado: int, f: Variant, puerta: int, luz: bool) -> void:
	var estilo: String; var sem: int; var mod: int; var col: int; var bajo := ["piedra", 0]; var tipo: String
	if f: estilo = f[0].estilo; sem = int(f[0].semilla); mod = f[1]; col = f[2]
	else:
		var e := _estilo(b); estilo = e[0]; sem = e[1]
		var a: int = {0: b.x, 2: -b.x, 1: b.y, 3: -b.y}[lado]
		mod = floori(a / 3.0) + 100; col = posmod(a, 3); bajo = ["piedra", absi(hash([mod, sem])) % 3]
		if absi(hash([mod, sem, 5])) % 7 == 0: bajo = ["rejilla", 0]
	tipo = Edificios.COLUMNAS[(mod + sem) % 5]
	if f and f[0].has("bajos"): bajo = f[0].bajos[mod]
	if puerta >= 0: bajo = ["portal", 0]; col = puerta; tipo = "ventana"
	var hb := "%s/%d" % [bajo[0], int(bajo[1])]
	if luz:
		var q := "luz/bajo/%s/calida/%d/" % [hb, col]
		var horario: Array = bajo[2] if bajo.size() > 2 else []
		var k := Color(0, horario[0] / 24.0, horario[1] / 24.0, 1.0) if horario else Color(0, 0, 0, 0.5)
		for h in 3: if idx.has(q + str(h)): _luz(c, lado, 2 - h, q + str(h), k)
	else: for h in 3: _pared(c, lado, alto(2 - h), alto(3 - h), "bajo/%s/%d/%d" % [hb, col, h])
	for p in PLANTAS:
		var az := absi(hash([sem, mod, p])); var v := (mod + sem) % 3 if tipo == "ciega" else az % 3
		var base := 3 + p * 2; var clave := "%s/%s/%d" % [estilo, tipo, v]
		if luz:
			var tono: String = ["calida", "calida", "blanca", "tele"][az / 11 % 4]
			for h in 2:
				var n := "luz/%s/%s/%d/%d" % [clave, tono, col, h]
				if idx.has(n): _luz(c, lado, base + 1 - h, n, Color(float(az / 7 % 1000) / 1000.0, 0, 0, 0))
		else: for h in 2: _pared(c, lado, alto(base + 1 - h), alto(base + 2 - h), "fachada/%s/%d/%d" % [clave, col, h])
	if not luz: _pared(c, lado, alto(13), alto(14), "fachada/%s/cornisa" % estilo)

func _luz(c: Vector2i, lado: int, h: int, n: String, k: Color) -> void:
	var desde := _c.size(); _pared(c, lado, alto(h), alto(h + 1), n, 0.02)
	for i in range(desde, _c.size()): _c[i] = k

# --- muebles y objetos ---
func _raiz(t: String) -> String:
	for k in GRUESO: if t == k or t.begins_with(k + "_"): return k
	return ""

func objetos() -> Array:
	## Devuelve [malla de objetos con cuerpo, malla de carteles]. Lo que tiene condición y no se cumple, no se pone.
	_vacia(); _tam = Vector2(load("res://art/objetos.png").get_size())
	var carteles := []; var base := {}
	for o in d.ficha.objetos:
		if o.has("si") and not Narrativa.cumple(o.si): continue
		if o.get("capa", "") == "encima": carteles.append(o); continue
		base[Vector2i(int(o.x), int(o.y))] = o if not base.has(Vector2i(int(o.x), int(o.y))) or o.get("capa", "normal") == "normal" else base[Vector2i(int(o.x), int(o.y))]
		if fuera and o.t in TEJADO: continue
		var r: Array = piezas[o.t]; var total := int(o.get("fotos", 1)); var px := Rect2(r[0], r[1], float(r[2]) / total, r[3])
		var w := px.size.x / 16.0; var h := px.size.y / 16.0
		var x0: float = o.x + o.get("dx", 0) / 16.0; var z1: float = o.y + 1 + o.get("dy", 0) / 16.0
		if LADO.has(o.t): _valla_lado(o, h)
		elif o.t in PLANO:
			var y := 2.9 if o.t == "pergola" else 0.0; var z := z1 - 0.1 if o.get("capa", "") != "suelo" else float(o.y) + 0.5
			if o.t == "barandilla" or o.t == "valla_piscina": z = o.y + (0.06 if o.t == "barandilla" else 0.9)
			if o.t == "pergola": _cuadro(Vector3(x0, y, z), Vector3(x0 + w, y, z), Vector3(x0 + w, y - h, z), Vector3(x0, y - h, z), px, Vector3.BACK)
			else: _de_pie(x0, z, w, h, px)
		elif o.get("capa", "") == "pared": _en_pared(o, px, w, h, x0)
		elif o.get("capa", "") == "suelo":
			_cuadro(Vector3(x0, 0.02, z1 - h), Vector3(x0 + w, 0.02, z1 - h), Vector3(x0 + w, 0.02, z1), Vector3(x0, 0.02, z1), px, Vector3.UP)
			if o.t == "umbral" and o.has("pasa"): _puerta_sur(o)
		elif CAJA.has(o.t): _caja(px, x0, z1, w, CAJA[o.t][0], CAJA[o.t][1])
		elif _raiz(o.t) != "": _silueta(o.t, px, Vector3(x0, 0, o.y + 1.0 - 0.06), GRUESO[_raiz(o.t)], o.get("espejo", false))
		else: carteles.append(o)
	var cuerpos := malla(); _vacia()
	for o in carteles: _cartel(o, base)
	_tam = Vector2(load("res://art/casillas.png").get_size())
	return [cuerpos, malla(true)]

func _de_pie(x0: float, z: float, w: float, h: float, px: Rect2, y := 0.0, n := Vector3.BACK) -> void:
	_cuadro(Vector3(x0, y + h, z), Vector3(x0 + w, y + h, z), Vector3(x0 + w, y, z), Vector3(x0, y, z), px, n)

func _valla_lado(o: Dictionary, h: float) -> void:
	var r: Array = piezas[LADO[o.t]]; var x: float = o.x + o.get("dx", 0) / 16.0 + 0.2; var z: float = o.y + 1; var al: float = r[3] / 16.0
	var largo := h if o.t != "valla_piscina_v" else 1.0
	_cuadro(Vector3(x, al, z), Vector3(x, al, z - largo), Vector3(x, 0, z - largo), Vector3(x, 0, z), Rect2(r[0], r[1], r[2], r[3]), Vector3.RIGHT)

func _en_pared(o: Dictionary, px: Rect2, w: float, h: float, x0: float) -> void:
	## Cuadros, puertas y rótulos: pegados a la pared que tienen debajo, a la altura a la que están dibujados.
	var zf := int(o.y) + 1; var cx := clampi(int(x0 + w / 2), 0, d.ancho - 1)
	while zf < d.alto and (_es_bloque(Vector2i(cx, zf)) if fuera else not d.es_suelo(Vector2i(cx, zf))): zf += 1
	if zf >= d.alto: return
	var y: float = zf - (o.y + 1) - o.get("dy", 0) / 16.0
	if fuera: y = alto(maxf(y, 0))
	var z := zf + 0.03 + (0.02 if o.has("habla") else 0.0) + 0.0005 * (absi(hash(o.t)) % 20)
	if o.t.begins_with("toldo"):
		_cuadro(Vector3(x0, y + h, z), Vector3(x0 + w, y + h, z), Vector3(x0 + w, y + h * 0.35, z + 1.1), Vector3(x0, y + h * 0.35, z + 1.1), px, Vector3.BACK); return
	_de_pie(x0, z, w, minf(h, TECHO - y) if not fuera else h, px, y)

func _puerta_sur(o: Dictionary) -> void:
	## Las salidas por abajo no se ven en la vista aérea; en primera persona hace falta ver la puerta.
	var r: Array = piezas["puerta_calle"]; var z: float = o.y + 1 - 0.03; var x: float = o.x
	_cuadro(Vector3(x + 2, 2.4, z), Vector3(x, 2.4, z), Vector3(x, 0, z), Vector3(x + 2, 0, z), Rect2(r[0], r[1], r[2], r[3]), Vector3.FORWARD)

func _caja(px: Rect2, x0: float, z1: float, w: float, fondo: float, frente: int) -> void:
	var h := frente / 16.0; var arriba := Rect2(px.position, Vector2(px.size.x, px.size.y - frente)); var cara := Rect2(px.position + Vector2(0, px.size.y - frente), Vector2(px.size.x, frente))
	var z0 := z1 - fondo; var g := Color(0.8, 0.8, 0.8)
	_cuadro(Vector3(x0, h, z0), Vector3(x0 + w, h, z0), Vector3(x0 + w, h, z1), Vector3(x0, h, z1), arriba, Vector3.UP)
	_de_pie(x0, z1, w, h, cara); _de_pie(x0, z0, w, h, cara)
	for x: float in [x0 + 0.02, x0 + w - 0.02]: _cuadro(Vector3(x, h, z0), Vector3(x, h, z1), Vector3(x, 0, z1), Vector3(x, 0, z0), cara, Vector3.ZERO, g)

func _silueta(t: String, px: Rect2, p: Vector3, fondo: float, espejo := false) -> void:
	## Da cuerpo a un dibujo de perfil: la cara, la espalda y un canto por cada borde del contorno.
	if not _grosor.has(t): _grosor[t] = _contorno(px)
	var w := px.size.x / 16.0; var h := px.size.y / 16.0; var z0 := p.z - fondo
	var X := func(x: float) -> float: return p.x + (w - x / 16.0 if espejo else x / 16.0)
	var Y := func(y: float) -> float: return h - y / 16.0
	for z: float in [p.z, z0]:
		_cuadro(Vector3(X.call(0), h, z), Vector3(X.call(px.size.x), h, z), Vector3(X.call(px.size.x), 0, z), Vector3(X.call(0), 0, z), px, Vector3(0, 0, 1 if z == p.z else -1))
	for s in _grosor[t]:                                 # [horizontal, fijo, desde, hasta, píxel de color]
		if s[0]:
			var y: float = Y.call(s[1]); var r := Rect2(px.position + Vector2(s[2], s[4]), Vector2(s[3] - s[2], 1))
			_cuadro(Vector3(X.call(s[2]), y, z0), Vector3(X.call(s[3]), y, z0), Vector3(X.call(s[3]), y, p.z), Vector3(X.call(s[2]), y, p.z), r, Vector3.ZERO, Color(1.08, 1.08, 1.08))
		else:
			var x: float = X.call(s[1]); var r := Rect2(px.position + Vector2(s[4], s[2]), Vector2(1, s[3] - s[2]))
			_cuadro(Vector3(x, Y.call(s[2]), z0), Vector3(x, Y.call(s[2]), p.z), Vector3(x, Y.call(s[3]), p.z), Vector3(x, Y.call(s[3]), z0), r, Vector3.ZERO, Color(0.8, 0.8, 0.8))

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
	## Un coche suelto, para el tráfico. El origen, en la esquina inferior izquierda de su costado.
	_vacia(); _tam = Vector2(load("res://art/objetos.png").get_size()); var r: Array = piezas[t]
	_silueta(t, Rect2(r[0], r[1], r[2], r[3]), Vector3.ZERO, 1.7); return malla()

# --- luz ---
func lucernario(lista: Array) -> Array:
	## Pinta en dos imágenes (fija y parpadeante) cuánta luz llega a cada media casilla. Las paredes tapan.
	var w := d.ancho * 2; var h := d.alto * 2
	var im := [PackedFloat32Array(), PackedFloat32Array()]
	for k in 2: im[k].resize(w * h * 3)
	for l in lista:                                      # [x, y, radio, color·energía, viva, tapan las paredes]
		var r: float = l[2]; var cx: float = l[0]; var cy: float = l[1]; var col: Color = l[3]; var b: PackedFloat32Array = im[1 if l[4] else 0]
		var foco := Vector2i(floori(cx), floori(cy))
		if l[5]: for _i in 4: if not d.es_suelo(foco): foco.y += 1
		var visto := {}
		for y in range(maxi(int((cy - r) * 2), 0), mini(int((cy + r) * 2) + 1, h)):
			for x in range(maxi(int((cx - r) * 2), 0), mini(int((cx + r) * 2) + 1, w)):
				var q := Vector2((x + 0.5) / 2 - cx, (y + 0.5) / 2 - cy).length() / r
				if q >= 1.0: continue
				if l[5]:
					var c := Vector2i(x / 2, y / 2)
					if not visto.has(c): visto[c] = _se_ven(foco, c)
					if not visto[c]: continue
				var f := (1.0 - q) * (1.0 - q * 0.6); var i := (y * w + x) * 3
				b[i] += col.r * f; b[i + 1] += col.g * f; b[i + 2] += col.b * f
		im[1 if l[4] else 0] = b
	return im.map(func(a: PackedFloat32Array) -> Image: return Image.create_from_data(w, h, false, Image.FORMAT_RGBF, a.to_byte_array()))

func _se_ven(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in range(1, n):
		if not d.es_suelo(Vector2i((Vector2(a).lerp(Vector2(b), float(i) / n)).round())): return false
	return true
