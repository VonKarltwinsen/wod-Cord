class_name Edificios
extends Node2D
## Levanta fachadas a partir de una ficha corta: ancho, plantas, estilo, semilla y qué hay en cada bajo.
## Cada columna de ventanas se repite en todas las plantas, como en un bloque de verdad.
## Ficha: {x, y, modulos, plantas, estilo, semilla, bajos: [[local, trozo, horario]...], columnas, primera, cara}
## «cara» dice hacia dónde mira: desde arriba solo se ven las del sur; las demás las usa la vista en primera persona.
const COLUMNAS := ["ventana", "balcon", "balcon", "ventana", "ciega"]
const TIPOS := {"v": "ventana", "b": "balcon", "z": "azul", "c": "ciega", "k": "corrida"}
var muros := TileMapLayer.new()
var orla := TileMapLayer.new()
var luces := TileMapLayer.new()
var _idx: Dictionary
var _ventanas: Array = []        # [casilla, clave del módulo, alto, azar, horario]

func _init(t: TileSet, idx: Dictionary) -> void:
	_idx = idx
	for c in [orla, muros, luces]: c.tile_set = t; add_child(c)
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; luces.material = m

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

func levantar(e: Dictionary) -> void:
	if e.get("cara", "sur") != "sur": return
	var x0 := int(e.x); var base := int(e.y); var n := int(e.modulos); var p := int(e.plantas)
	for k in n:
		var x := x0 + k * 3
		for f in p:
			var m := modulo(e, k, f); var az: int = m[2]
			var c := Vector2i(x, base - 4 - f * 2)
			var clave := "%s/%s/%d" % [e.estilo, m[0], m[1]]
			_modulo(c, "fachada/" + clave, 2)
			_ventanas.append([c, "luz/" + clave, 2, az, null])
		for i in 3: _pon(muros, Vector2i(x + i, base - 3 - p * 2), "fachada/%s/cornisa" % e.estilo)
		var b: Array = e.bajos[k] if e.has("bajos") else ["piedra", 0]
		var cb := Vector2i(x, base - 2); var kb := "%s/%d" % [b[0], int(b[1])]
		_modulo(cb, "bajo/" + kb, 3)
		if _idx.keys().any(func(q: String) -> bool: return q.begins_with("luz/bajo/" + kb)): _ventanas.append([cb, "luz/bajo/" + kb, 3, absi(hash([x, base])), b[2] if b.size() > 2 else []])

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
