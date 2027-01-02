extends Node
## Vecinos. Su rutina es una función de la hora: nadie gasta proceso mientras no se le mira.
## Solo lo que se sale de la rutina (muerte, mudanza, encierro) se guarda en mundo.personas.
var _barrios := {}       # mapas de los que ya está apuntada su gente
var _por_lugar := {}     # lugar -> para cada hora del día, los ids que pueden estar en él: así no se pregunta a toda la ciudad
var _horario := {}       # id -> por cada bloque de su rutina, CAMPOS números: desde, hasta, qué días (un bit por día; -1, hay que mirar la ficha) y el rectángulo por el que se mueve
const CAMPOS := 7
var _listos := {}        # lo que se ha ido preparando en segundo plano: mapa -> [por lugar, horarios]
var _cerrojo := Mutex.new()

func _ready() -> void:
	indexar(Catalogo.todas("persona")); Avisos.minuto_cambiado.connect(func(antes: int, ahora: int) -> void: if Partida.en_juego and antes / 1440 != ahora / 1440: limpia())

func limpia() -> void:
	## Una vez al día: fuera de la partida las ausencias que ya pasaron y las heridas que ya curaron. Así solo queda lo que sigue importando.
	for id: String in Partida.mundo.personas.keys():
		var p: Dictionary = Partida.mundo.personas[id]
		if p.has("excepcion") and Tiempo.minuto - Vida.atraso() >= int(p.excepcion.hasta): p.erase("excepcion")
		if p.has("salud") and not p.has("caido"): var f := Cuerpos.ficha(id); Salud.al_dia(f, Tiempo.minuto); if not f.has("salud"): p.erase("salud")
		if p.is_empty(): Partida.mundo.personas.erase(id)

func indexar(personas: Dictionary) -> void:
	_por_lugar.clear(); _barrios.clear(); _horario.clear(); _apunta(_indice(personas.keys()))

func _indice(ids: Array) -> Array:
	var donde_van := {}; var horarios := {}
	for id in ids:
		var hs: PackedFloat64Array = []
		for b in ficha(id).rutina:
			var dias := 127
			if b.has("dias"): dias = 0; for d in b.dias: dias |= 1 << int(d)
			var c: Array = b.get("casilla", [0, 0]); var x0: float = c[0]; var y0: float = c[1]; var x1 := x0; var y1 := y0; var v: Array = b.get("via", [])
			for k in range(0, v.size(), 2): x0 = minf(x0, v[k]); x1 = maxf(x1, v[k]); y0 = minf(y0, v[k + 1]); y1 = maxf(y1, v[k + 1])
			if b.has("entra") or b.has("sale"): if b.get("de_paso", false) and v.is_empty(): x0 = -1e9; y0 = -1e9; x1 = 1e9; y1 = 1e9      # de una puerta a otra: por cualquier parte
			hs.append_array([b.desde, b.hasta, -1 if b.has("si") else dias, x0, y0, x1, y1])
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
	if not Catalogo.gente_de.has(mapa) or _hecho(mapa): return
	var x := _indice(Catalogo.gente(mapa)); _cerrojo.lock()
	if not _barrios.has(mapa): _listos[mapa] = x       # mientras se leía, puede haberlo hecho falta ya
	_cerrojo.unlock()

func _hecho(mapa: String) -> bool: _cerrojo.lock(); var r := _barrios.has(mapa) or _listos.has(mapa); _cerrojo.unlock(); return r
func a_punto(mapa: String) -> bool: return not Catalogo.gente_de.has(mapa) or _hecho(mapa)

func del_barrio(mapa: String) -> Array:
	## La gente de un barrio, apuntada. El de casa está siempre.
	if not Catalogo.gente_de.has(mapa): return []
	if not _barrios.has(mapa):
		_cerrojo.lock(); _barrios[mapa] = true; var x: Variant = _listos.get(mapa); _listos.erase(mapa); _cerrojo.unlock()
		_apunta(x if x != null else _indice(Catalogo.gente(mapa)))
	return Catalogo.gente(mapa)

func ficha(id: String) -> Dictionary:
	return Catalogo.ficha("persona", id)

func cambio(id: String, k: String, por_defecto: Variant = null) -> Variant:
	return Partida.mundo.personas.get(id, {}).get(k, por_defecto)

func cambiar(id: String, k: String, v: Variant) -> void:
	if k in ["vivo", "caido", "excepcion"]: Vida.ponerse_al_dia()      # lo que pasó hasta ahora pasó con él en pie y en su sitio
	Partida.mundo.personas.get_or_add(id, {})[k] = v
	if k == "vivo" and Vida.n(id) >= 0: Vida.c.t.poner_vivo(Vida.n(id), v, Tiempo.minuto / 1440)

func rutina(id: String, m: int) -> int:
	## Qué bloque de la rutina toca a esa hora, o -1.
	if not _horario.has(id): _horario[id] = _indice([id])[1][id]
	var h := float(m % 1440) / 60.0; var hs: PackedFloat64Array = _horario[id]
	var dia := 1 << int(m / 1440 + 4) % 7                 # 0 = domingo
	for k in range(0, hs.size(), CAMPOS):
		var a := hs[k]; var b := hs[k + 1]
		if not ((h >= a and h < b) if a < b else (h >= a or h < b)): continue
		var dias := int(hs[k + 2])
		if dias >= 0:
			if dias & dia: return k / CAMPOS
			continue
		var q: Dictionary = ficha(id).rutina[k / CAMPOS]
		if (not q.has("dias") or float(int(m / 1440 + 4) % 7) in q.dias) and Narrativa.cumple(q.si, m): return k / CAMPOS
	return -1

func donde(id: String, m: int) -> Dictionary:
	## Bloque de rutina activo (lugar, casilla, qué hace) o vacío si no está localizable.
	if not cambio(id, "vivo", true) or cambio(id, "caido"): return {}
	var ex: Variant = cambio(id, "excepcion")        # un suceso lo saca de su rutina hasta cierta hora
	if ex and m >= int(ex.get("desde", 0)) and m < int(ex.hasta): return ex.bloque
	var k := rutina(id, m); if k < 0: return {}
	var b: Dictionary = ficha(id).rutina[k]; return {} if se_moja(id, b, m) else b

func se_moja(id: String, b: Dictionary, m: int) -> bool:
	## Con lluvia, casi nadie sale a sentarse en la plaza o en una terraza: se queda en casa.
	return b.get("hace", "") in Quehacer.reglas().si_no_llueve and Tiempo.llueve(m) and absi(hash([id, m / 360])) % 100 < 85

func cual(id: String, m: int) -> int:
	## El número del bloque, o -1 si no está cumpliendo su rutina.
	if not cambio(id, "vivo", true) or cambio(id, "caido"): return -1
	var ex: Variant = cambio(id, "excepcion")
	return -1 if ex and m >= int(ex.get("desde", 0)) and m < int(ex.hasta) else rutina(id, m)

func presentes(lugar: String, m: int, zona := Rect2()) -> Dictionary:
	## Con «zona», solo quienes pueden andar por ella: a los demás ni se les mira la ficha.
	var r := {}
	del_barrio(lugar)
	for id in _por_lugar.get(lugar, {}).get(m % 1440 / 60, []):
		if zona.size.x > 0 and not Partida.mundo.personas.has(id):
			var k := rutina(id, m); var hs: PackedFloat64Array = _horario[id]; var i := k * CAMPOS
			if k < 0 or hs[i + 5] < zona.position.x or hs[i + 3] > zona.end.x or hs[i + 6] < zona.position.y or hs[i + 4] > zona.end.y: continue
		var b := donde(id, m)
		if b.get("lugar", "") == lugar: r[id] = b
	for id in Partida.mundo.personas:                  # quien está aquí por excepción
		if not r.has(id) and cambio(id, "excepcion"):
			var b := donde(id, m)
			if b.get("lugar", "") == lugar: r[id] = b
	return r

func desviar(id: String, bloque: Dictionary, hasta: int, desde := -1) -> void:
	## Lo saca de su rutina de una hora a otra. Sin `desde`, a partir de ahora; lo anterior no cambia, aunque aún se esté calculando.
	cambiar(id, "excepcion", {"bloque": bloque, "desde": Tiempo.minuto if desde < 0 else desde, "hasta": hasta})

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
