class_name Paso
extends RefCounted
## De un barrio a otro andando. Al acercarse a la raya se prepara el mapa de al lado en segundo plano; al cruzarla se cambia en un parpadeo.
const AVISA := 46.0               # casillas de la raya a las que se empieza a preparar
var _leyendo := {}                # mapa -> tarea que lo lee
var _cada := 0.0
var _antes := ""                  # el barrio de donde se viene: se guarda por si se vuelve sobre los pasos

func atender(d: float) -> Array:
	## Devuelve a dónde hay que pasar, como Ciudad.cambio, o vacío.
	_cada -= d
	var j := Juego.i; var v := j.vista; var z := Ciudad.de_mapa(v.datos.id)
	if z == null: return []
	var p := j.jugador.actor.pies() / 16.0
	if _cada <= 0.0: _cada = 0.5; _preparar(v.datos.id, p)
	var q := Ciudad.cambio(v.datos.id, p)
	if q.is_empty(): return q
	if not MapaDatos.listo(q[0]) or _leyendo.has(q[0]): return []       # casi nunca: se está leyendo. Un poco más adelante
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
	if falta: soltar(aqui, l.map(func(x: Array) -> String: return x[0]))
	for x in falta: _leyendo[x[0]] = WorkerThreadPool.add_task(MapaDatos.de.bind(x[0]), false, "barrio de al lado")
	if Juego.i.ojos.activa: for x in l: if MapaDatos.listo(x[0]) and not _leyendo.has(x[0]): Barrio3D.adelantar(x[0], x[1])

func soltar(aqui: String, hacen_falta := []) -> void:
	## Solo quedan en memoria el barrio en el que se está, el de antes, los que se ven venir y el de casa (se ve desde el piso).
	var n := [aqui, _antes] + hacen_falta + _leyendo.keys()
	Barrio3D.soltar(n); MapaDatos.soltar(n + ["manzana"])

func hecho(de: String, a: String) -> void: _antes = de; soltar(a)

func acabar() -> void: for m in _leyendo: WorkerThreadPool.wait_for_task_completion(_leyendo[m]); _leyendo.clear()
