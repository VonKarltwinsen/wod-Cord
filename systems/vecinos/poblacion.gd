extends Node
## Vecinos. Su rutina es una función de la hora: nadie gasta proceso mientras no se le mira.
## Solo lo que se sale de la rutina (muerte, mudanza, encierro) se guarda en mundo.personas.
var _por_lugar := {}     # lugar -> ids que pasan por él en algún momento

func _ready() -> void:
	indexar(Catalogo.todas("persona"))

func indexar(personas: Dictionary) -> void:
	_por_lugar.clear()
	for id in personas:
		for b in personas[id].rutina:
			var l: Array = _por_lugar.get_or_add(b.lugar, [])
			if l.is_empty() or l[-1] != id: l.append(id)

func ficha(id: String) -> Dictionary:
	return Catalogo.ficha("persona", id)

func cambio(id: String, k: String, por_defecto: Variant = null) -> Variant:
	return Partida.mundo.personas.get(id, {}).get(k, por_defecto)

func cambiar(id: String, k: String, v: Variant) -> void:
	Partida.mundo.personas.get_or_add(id, {})[k] = v

func donde(id: String, m: int) -> Dictionary:
	## Bloque de rutina activo (lugar, casilla, qué hace) o vacío si no está localizable.
	if not cambio(id, "vivo", true): return {}
	var h := float(m % 1440) / 60.0
	var dia := int(m / 1440 + 4) % 7                 # 0 = domingo
	for b in ficha(id).rutina:
		if b.has("dias") and not (float(dia) in b.dias): continue
		if (h >= b.desde and h < b.hasta) if b.desde < b.hasta else (h >= b.desde or h < b.hasta): return b
	return {}

func presentes(lugar: String, m: int) -> Dictionary:
	var r := {}
	for id in _por_lugar.get(lugar, []):
		var b := donde(id, m)
		if b.get("lugar", "") == lugar: r[id] = b
	return r
