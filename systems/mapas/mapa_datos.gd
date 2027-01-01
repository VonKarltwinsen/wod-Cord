class_name MapaDatos
## Un mapa leído de su ficha: suelo, muros, choques y con qué se puede interactuar. No dibuja nada.
const C := 16
var id := ""
var ficha := {}
var ancho := 0
var alto := 0
var celdas: PackedStringArray = []
var zonas: Array = []           # [Rect2i, nombre]: sitios con nombre en mapas de exterior
var _solido := {}              # casillas ocupadas por muebles
var _toca := {}                # casilla -> objeto con el que se habla
var rejilla := AStarGrid2D.new()

static func de(id_mapa: String) -> MapaDatos:
	var m := MapaDatos.new()
	m.leer(Catalogo.ficha("mapa", id_mapa))
	return m

func leer(f: Dictionary) -> void:
	ficha = f; id = f.id
	for fila in f.celdas: celdas.append(fila); ancho = maxi(ancho, fila.length())
	alto = celdas.size()
	for z in f.get("zonas", []): zonas.append([Rect2i(int(z.r[0]), int(z.r[1]), int(z.r[2]), int(z.r[3])), z.nombre])
	for o in f.objetos:
		var s: Array = o.get("solido", [])
		var ocupa := Rect2i(int(o.x), int(o.y) - (int(s[1]) - 1 if s else 0), int(s[0]) if s else 1, int(s[1]) if s else 1)
		if s: _pon(_solido, ocupa, o)
		if o.has("habla") or o.has("pasa") or o.has("cruza"):
			var t: Array = o.get("toca", [])
			_pon(_toca, Rect2i(int(t[0]), int(t[1]), int(t[2]), int(t[3])) if t else ocupa, o)
	rejilla.region = Rect2i(0, 0, ancho, alto)
	rejilla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	rejilla.update()
	for y in alto: for x in ancho:
		if not pisable(Vector2i(x, y)): rejilla.set_point_solid(Vector2i(x, y))

func _pon(d: Dictionary, r: Rect2i, o: Dictionary) -> void:
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x):
		if not d.has(Vector2i(x, y)): d[Vector2i(x, y)] = o

func letra(c: Vector2i) -> String:
	if c.y < 0 or c.y >= alto or c.x < 0 or c.x >= celdas[c.y].length(): return "#"
	return celdas[c.y][c.x]

func es_suelo(c: Vector2i) -> bool:
	var l := letra(c)
	return l != "#" and l != " "

func pisable(c: Vector2i) -> bool:
	if not es_suelo(c) or ficha.leyenda[letra(c)].get("solido", false): return false
	var o: Dictionary = _solido.get(c, {})
	return o.is_empty() or (o.has("si") and not Narrativa.cumple(o.si))      # un mueble que ya no está no estorba

func objeto_en(c: Vector2i) -> Dictionary:
	return _toca.get(c, {})

func sala(c: Vector2i) -> String:
	for z in zonas:
		if z[0].has_point(c): return z[1]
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

func camino(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	return rejilla.get_id_path(a, b)
