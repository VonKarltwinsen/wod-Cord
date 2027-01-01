extends Node
## Vecinos. Su rutina es una función de la hora: nadie gasta proceso mientras no se le mira.
## Solo lo que se sale de la rutina (muerte, mudanza, encierro) se guarda en mundo.personas.
var _barrios := {}       # mapas de los que ya está apuntada su gente
var _por_lugar := {}     # lugar -> para cada hora del día, los ids que pueden estar en él: así no se pregunta a toda la ciudad
var _horario := {}       # id -> por cada bloque de su rutina: desde, hasta y qué días (un bit por día; -1, hay que mirar la ficha)
var _listos := {}        # lo que se ha ido preparando en segundo plano: mapa -> [por lugar, horarios]
var _cerrojo := Mutex.new()

func _ready() -> void:
	indexar(Catalogo.todas("persona"))

func indexar(personas: Dictionary) -> void:
	_por_lugar.clear(); _barrios.clear(); _horario.clear(); _apunta(_indice(personas.keys()))

func _indice(ids: Array) -> Array:
	var donde_van := {}; var horarios := {}
	for id in ids:
		var hs: PackedFloat64Array = []
		for b in ficha(id).rutina:
			var dias := 127
			if b.has("dias"): dias = 0; for d in b.dias: dias |= 1 << int(d)
			hs.append_array([b.desde, b.hasta, -1 if b.has("si") else dias])
			var horas: Dictionary = donde_van.get_or_add(b.lugar, {}); var h0 := int(b.desde); var dura := fposmod(float(b.hasta) - float(b.desde), 24.0)
			for k in mini(24, ceili(b.desde - h0 + (dura if dura > 0.0 else 24.0))):
				var l: Array = horas.get_or_add((h0 + k) % 24, [])
				if l.is_empty() or l[-1] != id: l.append(id)
		horarios[id] = hs
	return [donde_van, horarios]

func _apunta(x: Array) -> void:
	_horario.merge(x[1])
	for l in x[0]: for h in x[0][l]: _por_lugar.get_or_add(l, {}).get_or_add(h, []).append_array(x[0][l][h])

func adelantar(mapa: String) -> void:
	## Se puede llamar desde otro hilo: lee la gente de un barrio antes de que haga falta.
	if not Catalogo.gente_de.has(mapa) or _barrios.has(mapa): return
	var x := _indice(Catalogo.gente_de[mapa]); _cerrojo.lock(); _listos[mapa] = x; _cerrojo.unlock()

func a_punto(mapa: String) -> bool: return not Catalogo.gente_de.has(mapa) or _barrios.has(mapa) or _listos.has(mapa)

func del_barrio(mapa: String) -> Array:
	## La gente de un barrio, apuntada. El de casa está siempre.
	if not Catalogo.gente_de.has(mapa): return []
	if not _barrios.has(mapa):
		_barrios[mapa] = true; _cerrojo.lock(); var x: Variant = _listos.get(mapa); _listos.erase(mapa); _cerrojo.unlock()
		_apunta(x if x != null else _indice(Catalogo.gente_de[mapa]))
	return Catalogo.gente_de[mapa]

func ficha(id: String) -> Dictionary:
	return Catalogo.ficha("persona", id)

func cambio(id: String, k: String, por_defecto: Variant = null) -> Variant:
	return Partida.mundo.personas.get(id, {}).get(k, por_defecto)

func cambiar(id: String, k: String, v: Variant) -> void:
	Partida.mundo.personas.get_or_add(id, {})[k] = v
	if k == "vivo" and Vida.n(id) >= 0: Vida.c.t.poner_vivo(Vida.n(id), v, Tiempo.minuto / 1440)

func rutina(id: String, m: int) -> int:
	## Qué bloque de la rutina toca a esa hora, o -1.
	if not _horario.has(id): _horario[id] = _indice([id])[1][id]
	var h := float(m % 1440) / 60.0; var hs: PackedFloat64Array = _horario[id]
	var dia := 1 << int(m / 1440 + 4) % 7                 # 0 = domingo
	for k in range(0, hs.size(), 3):
		var a := hs[k]; var b := hs[k + 1]
		if not ((h >= a and h < b) if a < b else (h >= a or h < b)): continue
		var dias := int(hs[k + 2])
		if dias >= 0:
			if dias & dia: return k / 3
			continue
		var q: Dictionary = ficha(id).rutina[k / 3]
		if (not q.has("dias") or float(int(m / 1440 + 4) % 7) in q.dias) and Narrativa.cumple(q.si): return k / 3
	return -1

func donde(id: String, m: int) -> Dictionary:
	## Bloque de rutina activo (lugar, casilla, qué hace) o vacío si no está localizable.
	if not cambio(id, "vivo", true) or cambio(id, "caido"): return {}
	var ex: Variant = cambio(id, "excepcion")        # un suceso lo saca de su rutina hasta cierta hora
	if ex and m < int(ex.hasta): return ex.bloque
	var k := rutina(id, m); return ficha(id).rutina[k] if k >= 0 else {}

func cual(id: String, m: int) -> int:
	## El número del bloque, o -1 si no está cumpliendo su rutina.
	if not cambio(id, "vivo", true) or cambio(id, "caido"): return -1
	var ex: Variant = cambio(id, "excepcion")
	return -1 if ex and m < int(ex.hasta) else rutina(id, m)

func presentes(lugar: String, m: int) -> Dictionary:
	var r := {}
	del_barrio(lugar)
	for id in _por_lugar.get(lugar, {}).get(m % 1440 / 60, []):
		var b := donde(id, m)
		if b.get("lugar", "") == lugar: r[id] = b
	for id in Partida.mundo.personas:                  # quien está aquí por excepción
		if not r.has(id) and cambio(id, "excepcion"):
			var b := donde(id, m)
			if b.get("lugar", "") == lugar: r[id] = b
	return r

func desviar(id: String, bloque: Dictionary, hasta: int) -> void:
	cambiar(id, "excepcion", {"bloque": bloque, "hasta": hasta})

static func ventanas_encendidas(h: float) -> float:
	## Qué parte de las ventanas del barrio tiene luz a cada hora.
	return 0.06 if h < 6 else (0.06 + (h - 6) * 0.11 if h < 9 else (0.12 if h < 17 else (0.62 if h < 23 else 0.3)))

# --- relaciones: entre dos personas cualesquiera, no solo con el jugador. Las lleva Vida; aquí, lo de uso corriente.
func relacion(de: String, hacia: String, que: String) -> int: return Vida.relacion(de, hacia, que)
func cambiar_relacion(de: String, hacia: String, que: String, n: int) -> void: Vida.cambiar_relacion(de, hacia, que, n)
func conocidos(id: String) -> Array: return Vida.conocidos(id)

static func trato(confianza: int) -> String:
	for p in [[-50, "No te puede ni ver"], [-10, "Te mira mal"], [5, "Os saludáis"], [25, "Te tiene aprecio"], [60, "Confía en ti"]]:
		if confianza < p[0]: return p[1]
	return "Como de la familia" if confianza >= 60 else "Confía en ti"
