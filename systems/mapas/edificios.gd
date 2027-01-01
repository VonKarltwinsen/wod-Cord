class_name Edificios
extends Node2D
## Levanta fachadas a partir de una ficha corta: ancho, plantas, estilo, semilla y qué hay en cada bajo.
## Cada columna de ventanas se repite en todas las plantas, como en un bloque de verdad.
## Ficha: {x, y, modulos, plantas, estilo, semilla, bajos: [[local, trozo, horario]...], columnas, primera, cara}
## «cara» dice hacia dónde mira: desde arriba solo se ven las del sur; las demás las usa la vista en primera persona.
const COLUMNAS := ["ventana", "balcon", "balcon", "ventana", "ciega"]
const TIPOS := {"v": "ventana", "b": "balcon", "z": "azul", "c": "ciega", "k": "corrida"}
static var _con_luz := {}        # bajos que se encienden
var muros := TileMapLayer.new()
var orla := TileMapLayer.new()
var luces := TileMapLayer.new()
var _idx: Dictionary
var _ventanas: Array = []        # [casilla, clave del módulo, alto, azar, horario]

func _init(t: TileSet, idx: Dictionary) -> void:
	_idx = idx
	for c in [orla, muros, luces]: c.tile_set = t; add_child(c)
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; luces.material = m
	if _con_luz.is_empty():
		for n: String in idx: if n.begins_with("luz/bajo/"): _con_luz["%s/%s" % [n.get_slice("/", 2), n.get_slice("/", 3)]] = true

func _pon(capa: TileMapLayer, c: Vector2i, n: String) -> void:
	if _idx.has(n): capa.set_cell(c, 0, Vector2i(_idx[n][0], _idx[n][1]))

func _modulo(c: Vector2i, n: String, alto: int) -> void:
	for y in alto: for x in 3: _pon(muros, c + Vector2i(x, y), "%s/%d/%d" % [n, x, y])

static func modulo(e: Dictionary, k: int, f: int) -> Array:
	## [tipo, variante, azar] del hueco de la columna k en la planta f
	var t: String = COLUMNAS[posmod(k + int(e.semilla), COLUMNAS.size())]
	if e.has("columnas"):
		t = e.columnas[posmod(k, e.columnas.length())]
		if f == 0 and e.has("primera") and e.primera[posmod(k, e.primera.length())] != ".": t = e.primera[posmod(k, e.primera.length())]
		t = TIPOS[t]
		if t in ["corrida", "azul"] and e.estilo != "albero": t = "balcon"
	var az := absi(hash([int(e.semilla), k, f]))
	return [t, posmod(k + int(e.semilla), 3) if t == "ciega" else az % 3, az]

static func liso(q: Dictionary) -> Dictionary:
	## Retales de pared que no llegan a un módulo: sin huecos.
	return {"estilo": q.estilo, "plantas": q.plantas, "semilla": 0, "columnas": "c"}

func levantar(d: MapaDatos, b: Vector2i) -> void:
	## Fachada sur que arranca en la casilla b. El edificio no puede taparse la calle de detrás: si es poco profundo, se dibuja más bajo.
	var q := d.bloque(b)
	if q.is_empty() or q.has("muro") or not d.bloque(b + Vector2i.DOWN).is_empty() or d.letra(b + Vector2i.DOWN) == "#": return
	var f: Variant = d.frente(b, 2)
	if f and f[2] != 0: return
	var prof := 1
	while prof < 30 and not d.bloque(b + Vector2i.UP * prof).is_empty(): prof += 1
	if f == null:
		if not q.get("liso", false): return
		var e := liso(q); var p := clampi((prof - 4) / 2, 0, int(e.plantas))
		for i in p: for y in 2: _pon(muros, b + Vector2i(0, y - 4 - i * 2), "fachada/%s/ciega/0/0/%d" % [e.estilo, y])
		_pon(muros, b + Vector2i(0, -3 - p * 2), "fachada/%s/cornisa" % e.estilo)
		for y in 3: _pon(muros, b + Vector2i(0, y - 2), "bajo/%s/0/0/%d" % [q.bajos[-1], y])
		return
	var e: Dictionary = f[0]; var k: int = f[1]; var p := clampi((prof - 4) / 2, 0, int(e.plantas)); var x := b.x; var base := b.y
	for i in p:
		var m := modulo(e, k, i); var c := Vector2i(x, base - 4 - i * 2); var clave := "%s/%s/%d" % [e.estilo, m[0], m[1]]
		_modulo(c, "fachada/" + clave, 2); _ventanas.append([c, "luz/" + clave, 2, m[2], null])
	for i in 3: _pon(muros, Vector2i(x + i, base - 3 - p * 2), "fachada/%s/cornisa" % e.estilo)
	var g: Array = e.bajos[k]; var cb := Vector2i(x, base - 2); var kb := "%s/%d" % [g[0], int(g[1])]
	_modulo(cb, "bajo/" + kb, 3)
	if _con_luz.has(kb): _ventanas.append([cb, "luz/bajo/" + kb, 3, absi(hash([x, base])), g[2] if g.size() > 2 else []])

func ajustar(hora: float, dia: int, noche: bool) -> void:
	## Los vecinos encienden y apagan. Una ventana no cambia más de una vez cada media hora.
	var parte := Poblacion.ventanas_encendidas(hora); var tramo := int(hora * 2)
	luces.modulate.a = 1.0 if noche else 0.3                              # de día la luz de dentro casi no se nota
	for w in _ventanas:
		var on := false; var color := "calida"
		if w[4] == null:
			on = float(w[3] / 7 % 1000) / 1000.0 < parte and (noche or hora < 9) and absi(hash([w[3], dia, tramo])) % 9 > 0
			color = ["calida", "calida", "blanca", "tele"][w[3] / 11 % 4]
		elif w[4].is_empty(): on = noche                                         # portales: luz toda la noche
		else: on = (hora >= w[4][0] and hora < w[4][1]) if w[4][0] < w[4][1] else (hora >= w[4][0] or hora < w[4][1])
		if w.size() < 6: w.append("")
		var quiere: String = color if on else ""
		if w[5] == quiere: continue
		w[5] = quiere
		for y in w[2]: for x in 3:
			var c: Vector2i = w[0] + Vector2i(x, y)
			if on: _pon(luces, c, "%s/%s/%d/%d" % [w[1], color, x, y])
			else: luces.erase_cell(c)
