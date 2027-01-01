class_name Paso
extends RefCounted
## De un barrio a otro andando. Al acercarse a la raya se prepara el mapa de al lado en segundo plano; al cruzarla se cambia en un parpadeo.
const AVISA := 46.0               # casillas de la raya a las que se empieza a preparar
var _leyendo := {}                # mapa -> tarea que lo lee
var _cada := 0.0
var _vienen := []                 # los barrios que se ven venir
var _antes := ""                  # el barrio de donde se viene: se guarda por si se vuelve sobre los pasos

func atender(d: float) -> Array:
	## Devuelve a dónde hay que pasar, como Ciudad.cambio, o vacío.
	_cada -= d
	var j := Juego.i; var v := j.vista; var z := Ciudad.de_mapa(v.datos.id)
	if z == null: return []
	var p := j.jugador.actor.pies() / 16.0
	if _cada <= 0.0: _cada = 0.5; _preparar(v.datos.id, p)
	for m: String in _vienen: if MapaDatos.listo(m) and not _leyendo.has(m): Vida.llega(m, 2500); if j.ojos.activa: Barrio3D.subir(m)
	var q := Ciudad.cambio(v.datos.id, p)
	if q.is_empty(): return q
	if not MapaDatos.listo(q[0]) or _leyendo.has(q[0]):       # casi nunca: aún no está leído. Un poco más adelante
		if not _leyendo.has(q[0]): _leyendo[q[0]] = WorkerThreadPool.add_task(_leer.bind(q[0]), false, "barrio de al lado")
		return []
	var c := suelo(MapaDatos.de(q[0]), Vector2i((q[1] as Vector2).floor()))
	return [q[0], c, q[2], q[1]] if c.x != 99999 else []

static func suelo(m: MapaDatos, c: Vector2i) -> Vector2i:
	## La casilla pisable más cercana, sin alejarse: un árbol o un coche pueden caer media casilla más allá al girar el plano.
	for r in 4:
		for y in range(-r, r + 1): for x in range(-r, r + 1):
			if maxi(absi(x), absi(y)) == r and m.pisable(c + Vector2i(x, y)): return c + Vector2i(x, y)
	return Vector2i(99999, 0)

func _preparar(aqui: String, p: Vector2) -> void:
	for m: String in _leyendo.keys(): if WorkerThreadPool.is_task_completed(_leyendo[m]): WorkerThreadPool.wait_for_task_completion(_leyendo[m]); _leyendo.erase(m)
	var l := Ciudad.cerca(aqui, p, AVISA); var falta := l.filter(func(x: Array) -> bool: return not MapaDatos.listo(x[0]) and not _leyendo.has(x[0]))
	_vienen = l.map(func(x: Array) -> String: return x[0])
	if falta: soltar(aqui, l.map(func(x: Array) -> String: return x[0]))
	for x in falta: _leyendo[x[0]] = WorkerThreadPool.add_task(_leer.bind(x[0]), false, "barrio de al lado")
	if Juego.i.ojos.activa: for x in l: if MapaDatos.listo(x[0]) and not _leyendo.has(x[0]): Barrio3D.adelantar(x[0], x[1])

static func _leer(mapa: String) -> void: Poblacion.adelantar(mapa); MapaDatos.de(mapa)

func soltar(aqui: String, hacen_falta := []) -> void:
	## Solo quedan en memoria el barrio en el que se está, el de antes, los que se ven venir y el de casa (se ve desde el piso).
	var n := [aqui, _antes] + hacen_falta + _leyendo.keys()
	Barrio3D.soltar(n); MapaDatos.soltar(n + ["manzana"])

func hecho(de: String, a: String) -> void: _antes = de; soltar(a)

static func arrastra(mapa: String) -> void:
	## Lo que hay tirado o tendido a los dos lados de la raya se apunta en el plano que se va a ver. Cada cosa recuerda su punto exacto
	## («anclas»), para que no se vaya corriendo de sitio a fuerza de ir y venir.
	var z := Ciudad.de_mapa(mapa); if z == null: return
	var m := Partida.mundo; var anclas: Dictionary = m.get_or_add("anclas", {}); var cosas: Dictionary = m.get_or_add("cosas", {}); var d: MapaDatos = null
	for k: String in anclas.keys(): if not cosas.has(k): anclas.erase(k)
	var mover := []
	for k: String in cosas.keys(): if not "#" in k: var q := k.split(":"); mover.append([q[0], Vector2(int(q[1]) + 0.5, int(q[2]) + 0.5), k, null])
	for id in m.personas: var c: Variant = m.personas[id].get("caido"); if c: mover.append([str(c.lugar), Vector2(int(c.casilla[0]) + 0.5, int(c.casilla[1]) + 0.5), "", c])
	for x in mover:
		var o := Ciudad.de_mapa(x[0]) if x[0] != mapa else null
		if o == null: continue
		var ancla: Variant = anclas.get(x[2]) if x[2] else x[3].get("ancla"); var w: Vector2 = Vector2(ancla[0], ancla[1]) if ancla else o.a_mundo(x[1])
		if z.datos(w) != z.datos(w).clamp(Vector2(-60, -60), z.mide + Vector2(60, 60)): continue
		if d == null: d = MapaDatos.de(mapa)
		var c := suelo(d, Vector2i(z.de_mundo(w).floor())); if c.x == 99999: continue
		if x[3]: x[3].lugar = mapa; x[3].casilla = [c.x, c.y]; x[3].ancla = [w.x, w.y]; continue
		var k := "%s:%d:%d" % [mapa, c.x, c.y]; var v: Dictionary = cosas[x[2]]
		if cosas.has(k):                                     # ya hay algo ahí: se junta, y lo que no quepa, al lado
			for q: Dictionary in v.l:
				var h := Objetos.hueco(mapa, c, q, 8); if h.x == 99999: h = c
				cosas.get_or_add("%s:%d:%d" % [mapa, h.x, h.y], {"l": [], "m": v.m}).l.append(q)
		else: cosas[k] = v; anclas[k] = [w.x, w.y]
		cosas.erase(x[2]); anclas.erase(x[2])

func acabar() -> void:
	for m in _leyendo: WorkerThreadPool.wait_for_task_completion(_leyendo[m])
	_leyendo.clear()
