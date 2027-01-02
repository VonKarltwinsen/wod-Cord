class_name MapaDatos
## Un mapa leído de su ficha: suelo, muros, choques y con qué se puede interactuar. No dibuja nada.
const C := 16
const T := 32                     # lado de un trozo: los mapas grandes se dibujan a trozos
var id := ""
var ficha := {}
var ancho := 0
var alto := 0
var celdas: PackedStringArray = []
var origen := Vector2i.ZERO      # esquina noroeste: puede ser negativa
var region := Rect2i()
var grande := false              # ¿se carga por trozos?
var condiciones := {}            # las distintas condiciones («si») que aparecen en sus objetos
var _frente := {}                # Vector3i(x, y, lado) -> [fachada, módulo, columna]
var _por_trozo := {}             # trozo -> {objetos, luces}
static var _leidos := {}
static var _cerrojo := Mutex.new()
var zonas: Array = []           # [Rect2i, nombre]: sitios con nombre en mapas de exterior
var _solido := {}              # casillas ocupadas por muebles
var _toca := {}                # casilla -> objeto con el que se habla
var rejilla := AStarGrid2D.new()
var _a_veces: Array[Vector2i] = []      # casillas con algo que no está siempre: el árbol de Navidad
var _mirado := -1                       # a qué hora se miró si estaba

static func de(id_mapa: String) -> MapaDatos:
	## Se lee una sola vez: la ficha no cambia mientras se juega. Lo pueden pedir varios hilos.
	var f := Catalogo.ficha("mapa", id_mapa)
	_cerrojo.lock(); var m: MapaDatos = _leidos.get(id_mapa); _cerrojo.unlock()
	if m and is_same(m.ficha, f): return m
	m = MapaDatos.new(); m.leer(f)                       # sin el cerrojo: un barrio tarda, y mientras otros hilos siguen con el suyo
	_cerrojo.lock()
	var ya: MapaDatos = _leidos.get(id_mapa)
	if ya and is_same(ya.ficha, f): m = ya
	else: _leidos[id_mapa] = m
	_cerrojo.unlock()
	return m

static func listo(id_mapa: String) -> bool: _cerrojo.lock(); var r := _leidos.has(id_mapa); _cerrojo.unlock(); return r

static func soltar(menos: Array) -> void:
	## Olvida los barrios que ya no hacen falta.
	_cerrojo.lock()
	for m: String in _leidos.keys(): if _leidos[m].grande and not m in menos: _leidos.erase(m); Catalogo.soltar("mapa", m)
	_cerrojo.unlock()

func leer(f: Dictionary) -> void:
	ficha = f; id = f.id
	for fila in f.celdas: celdas.append(fila); ancho = maxi(ancho, fila.length())
	alto = celdas.size(); var og: Array = f.get("origen", [0, 0]); origen = Vector2i(int(og[0]), int(og[1])); region = Rect2i(origen, Vector2i(ancho, alto)); grande = ancho * alto > 60000
	for z in f.get("zonas", []): zonas.append([Rect2i(int(z.r[0]), int(z.r[1]), int(z.r[2]), int(z.r[3])), z.nombre])
	for o in f.objetos:
		_trozo(o).objetos.append(o)
		if o.has("si"): condiciones[str(o.si)] = o.si
		var s: Array = o.get("solido", [])
		var ocupa := Rect2i(int(o.x), int(o.y) - (int(s[1]) - 1 if s else 0), int(s[0]) if s else 1, int(s[1]) if s else 1)
		if s: _pon(_solido, ocupa, o)
		for c: Array in o.get("cierra", []):                 # los que no son un rectángulo dicen sus casillas, respecto a la suya
			var r := Rect2i(int(o.x) + int(c[0]), int(o.y) + int(c[1]), 1, 1); _pon(_solido, r, o); _pon(_toca, r, o)
		if o.has("habla") or o.has("pasa") or o.has("cruza") or o.has("luz") or Objetos.mueble(o):
			var t: Array = o.get("toca", [])
			_pon(_toca, Rect2i(int(t[0]), int(t[1]), int(t[2]), int(t[3])) if t else ocupa, o)
	for l in f.get("luces", []): _trozo(l).luces.append(l)
	for e in f.get("edificios", []):                       # cada casilla de fachada, contada de izquierda a derecha según se mira
		var lado: int = {"norte": 0, "este": 1, "sur": 2, "oeste": 3}[e.get("cara", "sur")]; var paso: Vector2i = [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN][lado]
		for k in int(e.modulos) * 3: var c := Vector2i(int(e.x), int(e.y)) + paso * k; _frente[Vector3i(c.x, c.y, lado)] = [e, k / 3, k % 3]
	rejilla.region = region
	rejilla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	rejilla.update()
	var cerrada := {"#": true, " ": true}
	for l in f.leyenda: if f.leyenda[l].get("solido", false): cerrada[l] = true
	for y in alto:                                         # por tiras: casilla a casilla, un barrio entero tardaría
		var fila := celdas[y]; var x := 0; var n := fila.length()
		while x < n:
			if not cerrada.has(fila[x]): x += 1; continue
			var x0 := x
			while x < n and cerrada.has(fila[x]): x += 1
			rejilla.fill_solid_region(Rect2i(origen.x + x0, origen.y + y, x - x0, 1))
		x = 0
		while x < n:                                       # la gente prefiere las aceras: cruzar la calzada o el césped «cuesta» más
			var peso: float = f.leyenda.get(fila[x], {}).get("peso", 1.0); var x0 := x
			while x < n and fila[x] == fila[x0]: x += 1
			if peso > 1.0: rejilla.fill_weight_scale_region(Rect2i(origen.x + x0, origen.y + y, x - x0, 1), peso)
		if n < ancho: rejilla.fill_solid_region(Rect2i(origen.x + n, origen.y + y, ancho - n, 1))
	for c: Vector2i in _solido:                            # lo que solo está a veces se mira al pedir un camino: aquí puede estar leyendo otro hilo
		if not region.has_point(c): continue
		if _solido[c].has("si"): _a_veces.append(c)
		else: rejilla.set_point_solid(c)

static func trozo_de(x: float, y: float) -> Vector2i: return Vector2i(floori(x / T), floori(y / T))

func _trozo(o: Dictionary) -> Dictionary:
	var q := trozo_de(o.x, o.y)
	if not _por_trozo.has(q): _por_trozo[q] = {"objetos": [], "luces": []}
	return _por_trozo[q]

func en_trozo(q: Vector2i, que: String) -> Array: return _por_trozo[q][que] if _por_trozo.has(q) else []

func trozos(r: Rect2i) -> Array[Vector2i]:
	## Los trozos que tocan un rectángulo de casillas, dentro del mapa.
	var l: Array[Vector2i] = []; var q := r.intersection(region)
	if q.size.x <= 0 or q.size.y <= 0: return l
	var a := trozo_de(q.position.x, q.position.y); var b := trozo_de(q.end.x - 1, q.end.y - 1)
	for y in range(a.y, b.y + 1): for x in range(a.x, b.x + 1): l.append(Vector2i(x, y))
	return l

func frente(c: Vector2i, lado: int) -> Variant: return _frente.get(Vector3i(c.x, c.y, lado))

func bloque(c: Vector2i) -> Dictionary:
	## Cómo es el edificio que ocupa la casilla; vacío si no hay edificio.
	var l: Dictionary = ficha.leyenda.get(letra(c), {}); return l.bloque if l.has("bloque") else {}

func _pon(d: Dictionary, r: Rect2i, o: Dictionary) -> void:
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
		if not d.has(Vector2i(x, y)): d[Vector2i(x, y)] = o

func letra(c: Vector2i) -> String:
	var x := c.x - origen.x; var y := c.y - origen.y
	if y < 0 or y >= alto or x < 0 or x >= celdas[y].length(): return "#"
	return celdas[y][x]

func es_suelo(c: Vector2i) -> bool:
	var l := letra(c)
	return l != "#" and l != " "

func pisable(c: Vector2i) -> bool:
	if not es_suelo(c) or ficha.leyenda[letra(c)].get("solido", false): return false
	var o: Dictionary = _solido.get(c, {})
	return o.is_empty() or (o.has("si") and not Narrativa.cumple(o.si))      # un mueble que ya no está no estorba

func acera(c: Vector2i) -> bool:
	## ¿Se puede estar ahí parado sin que pasen coches?
	return pisable(c) and not ficha.leyenda[letra(c)].has("calzada")

func se_ven(a: Vector2i, b: Vector2i) -> bool:
	## ¿Hay línea recta sin paredes entre dos casillas? Una lámpara colgada en la pared mira hacia la habitación de debajo.
	for _i in 4: if not es_suelo(a): a.y += 1
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in range(1, n):
		if not es_suelo(Vector2i((Vector2(a).lerp(Vector2(b), float(i) / n)).round())): return false
	return true

func objeto_en(c: Vector2i) -> Dictionary:
	return _toca.get(c, {})

func sala(c: Vector2i) -> String:
	for z in zonas:
		if z[0].has_point(c): return z[1]
	if ficha.has("rotulos"):                              # en la calle, el nombre de la calle
		var r: Dictionary = ficha.rotulos; var q := (c - origen) / int(r.lado)
		if q.y >= 0 and q.y < r.filas.size() and q.x >= 0 and q.x < r.filas[q.y].size(): return r.nombres[int(r.filas[q.y][q.x])] if int(r.filas[q.y][q.x]) else ficha.nombre
	return ficha.leyenda.get(letra(c), {}).get("sala", ficha.nombre)

func al_aire(c: Vector2i) -> bool:
	return ficha.get("exterior", false) or ficha.leyenda.get(letra(c), {}).get("aire", false)

func orla(c: Vector2i) -> String:
	## Remate entre dos suelos distintos: bordillo de la acera sobre la calzada u orilla de la piscina.
	var l: Dictionary = ficha.leyenda.get(letra(c), {})
	if not l.has("orla"): return ""
	var m := 0; var i := 1
	for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var v: Dictionary = ficha.leyenda.get(letra(c + d), {})
		if v.has("calzada") if l.orla == "bordillo" else (not v.is_empty() and v.get("orla", "") != l.orla): m |= i
		i *= 2
	return "%s/%d" % [l.orla, m] if m else ""

func casilla(c: Vector2i) -> String:
	## Qué pieza del atlas toca en cada casilla. Los muros se levantan solos a partir del suelo.
	var l := letra(c)
	var azar := absi(hash([c.x, c.y, id]))
	if l == " ": return ""
	if l != "#":
		var s: String = ficha.leyenda[l].suelo
		var n: int = {"parquet": 4, "balcon": 2, "agua": 1}.get(s, 3)
		return "suelo/%s/%d" % [s, (azar % n) if azar % 5 == 0 or n != 3 else 0]
	for k in [1, 2]:
		var b := c + Vector2i(0, k)
		if es_suelo(b):
			var v := 0 if (absi(hash([c.x, c.y + k, id])) % 4) else 1 + absi(hash([c.x, id, c.y + k, 1])) % 2
			return "pared/%s/%s/%d" % [ficha.leyenda[letra(b)].pared, "baja" if k == 1 else "alta", v]
	var mascara := 0
	var i := 1
	for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var v2: Vector2i = c + d
		if letra(v2) != "#" or es_suelo(v2 + Vector2i.DOWN) or es_suelo(v2 + Vector2i(0, 2)): mascara |= i
		i *= 2
	return "remate/%d" % mascara

func camino(a: Vector2i, b: Vector2i, aunque_sea_cerca := false) -> Array[Vector2i]:
	if _a_veces and _mirado != Tiempo.minuto / 60: _mirado = Tiempo.minuto / 60; for c in _a_veces: rejilla.set_point_solid(c, not pisable(c))
	return rejilla.get_id_path(a, b, aunque_sea_cerca)
