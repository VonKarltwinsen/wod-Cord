class_name Barrio3D
extends Node3D
## Un mapa grande en tres dimensiones, por trozos: lo cercano, con todo su detalle y calculado en segundo plano; el resto, en volúmenes sencillos.
## Cada trozo cercano tapa a su versión lejana en cuanto está listo, así que nunca queda un hueco.
const CERCA := 72.0               # casillas: hasta aquí, con detalle
const SOLTAR := 104.0
const A_LA_VEZ := 3
const GUARDAR := 110              # trozos que se conservan hechos, por si se vuelve
static var _hechos := {}          # trozo -> [paredes y suelos, ventanas, objetos, carteles]
static var _lejanos := {}         # trozo -> malla
static var _fondo: ArrayMesh
static var _listos := {}          # lo calculado por otros hilos, a la espera de subir a la gráfica
static var _tareas := {}          # trozo (o «fondo») -> tarea en marcha
static var _grupo := -1           # la tarea repartida de la ciudad lejana
static var _plan: Array[Vector2i] = []
static var _cerrojo := Mutex.new()
var d: MapaDatos
var obra: Constructor3D
var mats: Dictionary
var firma := ""                   # qué condiciones se cumplen: farolas, charcos, adornos
var _puestos := {}                # trozo -> {nodo, si, firma}
var _nodos_lejos := {}
var _nodo_fondo: MeshInstance3D
var _mallas_si := {}

func _init(datos: MapaDatos, materiales: Dictionary) -> void:
	d = datos; mats = materiales; obra = Constructor3D.new(d)

static func _caja(q: Vector2i) -> Rect2i: return Rect2i(q * MapaDatos.T, Vector2i(MapaDatos.T, MapaDatos.T))

static func _dist(q: Vector2i, p: Vector2) -> float:
	var r := Rect2(_caja(q)); return p.distance_to(p.clamp(r.position, r.end))

# --- en segundo plano ---
static func adelantar(id: String) -> void:
	## En la portada: la ciudad lejana entera, repartida entre los procesadores, y los alrededores de casa.
	if _grupo >= 0 or _tareas.has("fondo"): return
	var m := MapaDatos.de(id); _plan = m.trozos(m.region); var e: Array = m.ficha.entradas.inicio; var p := Vector2(e[0], e[1])
	for q in _plan: if _dist(q, p) < 34.0: _tareas[q] = WorkerThreadPool.add_task(_calcula.bind(m, q), false, "trozo de barrio")
	_tareas.fondo = WorkerThreadPool.add_task(func() -> void: _dejar("fondo", Constructor3D.new(m).lejania()), false, "horizonte")
	_grupo = WorkerThreadPool.add_group_task(func(k: int) -> void: _dejar("l%d" % k, Constructor3D.new(m, _caja(_plan[k]).intersection(m.region)).lejos()), _plan.size(), -1, false, "barrio lejano")

static func _dejar(k: Variant, l: Variant) -> void: _cerrojo.lock(); _listos[k] = l; _cerrojo.unlock()

static func _calcula(m: MapaDatos, q: Vector2i) -> void:
	var o := Constructor3D.new(m, _caja(q).intersection(m.region)); var l := o.obra_fija(); l.append_array(o.objetos(m.en_trozo(q, "objetos"), -1))
	_dejar(q, l)

static func terminar() -> void:
	if _grupo >= 0: WorkerThreadPool.wait_for_group_task_completion(_grupo); _grupo = -1
	for k in _tareas: WorkerThreadPool.wait_for_task_completion(_tareas[k])
	_tareas.clear()

static func _recoger(q: Variant) -> Variant:
	_cerrojo.lock(); var l: Variant = _listos.get(q); _listos.erase(q); _cerrojo.unlock(); return l

func _esperar(k: Variant) -> void:
	if _tareas.has(k): WorkerThreadPool.wait_for_task_completion(_tareas[k]); _tareas.erase(k)

# --- en pantalla ---
func _ready() -> void:
	adelantar(d.id); _lejania(1000)

func _lejania(cuantos: int) -> void:
	## La ciudad lejana, a medida que está lista: nadie espera por ella.
	if _fondo == null:
		var l: Variant = _recoger("fondo"); if l != null: _fondo = Constructor3D.subir(l)
	if _fondo and _nodo_fondo == null: _nodo_fondo = _pon(_fondo, "lejos3d", self)
	for k in _plan.size():
		var q := _plan[k]
		if _nodos_lejos.has(q): continue
		if not _lejanos.has(q):
			var l: Variant = _recoger("l%d" % k)
			if l == null: continue
			_lejanos[q] = Constructor3D.subir(l)
		_nodos_lejos[q] = _pon(_lejanos[q], "lejos3d", self); _nodos_lejos[q].visible = not _puestos.has(q); cuantos -= 1
		if cuantos <= 0: return

func _pon(malla: Mesh, k: String, padre: Node) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = malla; n.material_override = mats[k]; padre.add_child(n); return n

func atender(p: Vector2, de_golpe := false) -> void:
	## Una vez por fotograma. p: dónde está quien mira, en casillas de este mapa.
	if _nodos_lejos.size() < _plan.size() or _nodo_fondo == null: _lejania(6)
	var faltan: Array = d.trozos(Rect2i(Vector2i(p), Vector2i.ONE).grow(int(CERCA))).filter(func(q: Vector2i) -> bool: return not _puestos.has(q) and _dist(q, p) < CERCA)
	faltan.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _dist(a, p) < _dist(b, p))
	var subidos := 0
	for q in faltan:
		var urge: bool = de_golpe and _dist(q, p) < 20.0
		if not _hechos.has(q):
			var l: Variant = _recoger(q)
			if l == null and urge: _esperar(q); l = _recoger(q)
			if l == null and urge: _calcula(d, q); l = _recoger(q)
			if l == null:
				if not _tareas.has(q) and _tareas.size() < A_LA_VEZ: _tareas[q] = WorkerThreadPool.add_task(_calcula.bind(d, q), false, "trozo de barrio")
				continue
			_hechos[q] = l.map(Constructor3D.subir); subidos += 1
			_esperar(q)
		_poner(q)
		if subidos > 0 and not de_golpe: break
	for k in _tareas.keys(): if WorkerThreadPool.is_task_completed(_tareas[k]): _esperar(k)
	for q in _puestos.keys():
		if _dist(q, p) > SOLTAR: _puestos[q].nodo.queue_free(); _puestos.erase(q); if _nodos_lejos.has(q): _nodos_lejos[q].visible = true
	_cerrojo.lock(); for k in _listos.keys(): if k is Vector2i and not _tareas.has(k) and _dist(k, p) > SOLTAR: _listos.erase(k)      # calculado y ya no hace falta
	_cerrojo.unlock()
	if _hechos.size() > GUARDAR:
		var l := _hechos.keys(); l.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _dist(a, p) > _dist(b, p)); if not _puestos.has(l[0]): _hechos.erase(l[0])
	var hechos := 0
	for q in _puestos:
		if _puestos[q].firma == firma: continue
		_condicionales(q); hechos += 1
		if hechos >= 2 and not de_golpe: break

func _poner(q: Vector2i) -> void:
	var n := Node3D.new(); add_child(n); var m: Array = _hechos[q]
	for k in 4:
		if m[k].get_surface_count() == 0: continue
		var v := _pon(m[k], ["mundo3d", "ventana3d", "objeto3d", "cartel3d"][k], n)
		if k == 3: v.custom_aabb = _hueco(q)
	_puestos[q] = {"nodo": n, "si": [_pon(null, "objeto3d", n), _pon(null, "cartel3d", n)], "firma": ""}
	_puestos[q].si[1].custom_aabb = _hueco(q); _condicionales(q); if _nodos_lejos.has(q): _nodos_lejos[q].visible = false

func _condicionales(q: Vector2i) -> void:
	var t: Dictionary = _puestos[q]; t.firma = firma; var l := obra.objetos(d.en_trozo(q, "objetos"), 1)
	for k in 2: t.si[k].mesh = Constructor3D.subir(l[k])

func _hueco(q: Vector2i) -> AABB: return AABB(Vector3(q.x * MapaDatos.T - 5, -1, q.y * MapaDatos.T - 5), Vector3(MapaDatos.T + 10, 20, MapaDatos.T + 10))
