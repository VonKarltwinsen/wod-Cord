class_name Barrio3D
extends Node3D
## Un mapa grande en tres dimensiones, por trozos: lo cercano, con todo su detalle y calculado en segundo plano; el resto, en volúmenes sencillos.
## Cada trozo cercano tapa a su versión lejana en cuanto está listo, así que nunca queda un hueco.
const CERCA := 120.0               # casillas: hasta aquí, con detalle
const SOLTAR := 150.0
const VISTA := 500.0              # más allá la bruma lo tapa todo: ni se dibuja ni se calcula
const A_LA_VEZ := 3
const GUARDAR := 230              # trozos que se conservan hechos, por si se vuelve
## Lo calculado de un mapa, que se conserva aunque se salga y se vuelva a entrar.
class Obra:
	var m: MapaDatos
	var hechos := {}                  # trozo -> [paredes y suelos, ventanas, objetos, carteles]
	var lejanos := {}                 # trozo -> malla
	var fondo: ArrayMesh
	var listos := {}                  # lo calculado por otros hilos, a la espera de subir a la gráfica
	var tareas := {}                  # trozo (o «fondo») -> tarea en marcha
	var grupo := -1                   # la tarea repartida de la ciudad lejana
	var plan: Array[Vector2i] = []
	var pedidos := {}                 # los números de «plan» que ya se han mandado calcular a lo lejos
	var cerrojo := Mutex.new()
	var deja := false                 # se va a soltar: lo que quede por calcular ya no hace falta
	func dejar(k: Variant, l: Variant) -> void: cerrojo.lock(); listos[k] = l; cerrojo.unlock()
	func espera_alguno(k: Variant = null) -> bool: cerrojo.lock(); var r := not listos.is_empty() if k == null else listos.has(k); cerrojo.unlock(); return r      # otro hilo puede estar dejando algo: nunca se mira sin cerrojo
	func recoger(k: Variant) -> Variant: cerrojo.lock(); var l: Variant = listos.get(k); listos.erase(k); cerrojo.unlock(); return l
	func esperar(k: Variant) -> void: if tareas.has(k): WorkerThreadPool.wait_for_task_completion(tareas[k]); tareas.erase(k)
	func terminar() -> void:
		deja = true
		if grupo >= 0: WorkerThreadPool.wait_for_group_task_completion(grupo); grupo = -1
		for k in tareas: WorkerThreadPool.wait_for_task_completion(tareas[k])
		tareas.clear()
	func calcula(q: Vector2i) -> void:
		if deja: return
		var o := Constructor3D.new(m, Barrio3D._caja(q).intersection(m.region)); var l := o.obra_fija(); l.append_array(o.objetos(m.en_trozo(q, "objetos"), -1)); dejar(q, l)
	func lejano(k: int) -> void: if not deja: dejar("l%d" % k, Constructor3D.new(m, Barrio3D._caja(plan[k]).intersection(m.region)).lejos())
	func horizonte() -> void: if not deja: dejar("fondo", Constructor3D.new(m).lejania())
static var _obras := {}           # mapa -> Obra
var d: MapaDatos
var obra: Constructor3D
var t: Obra
var mats: Dictionary
var firma := ""                   # qué condiciones se cumplen: farolas, charcos, adornos
var _puestos := {}                # trozo -> {nodo, si, firma}
var _nodos_lejos := {}
var _nodo_fondo: MeshInstance3D
var _mirado := Vector2(1e9, 1e9)
var _mallas_si := {}

func _init(datos: MapaDatos, materiales: Dictionary) -> void:
	d = datos; mats = materiales; obra = Constructor3D.new(d)

static func _caja(q: Vector2i) -> Rect2i: return Rect2i(q * MapaDatos.T, Vector2i(MapaDatos.T, MapaDatos.T))

static func _dist(q: Vector2i, p: Vector2) -> float:
	var r := Rect2(_caja(q)); return p.distance_to(p.clamp(r.position, r.end))

# --- en segundo plano ---
static func adelantar(id: String, p := Vector2.INF) -> void:
	## La ciudad lejana entera, repartida entre los procesadores, y los alrededores de donde se va a aparecer.
	if _obras.has(id): _alrededor(_obras[id], p); return
	Constructor3D.preparar(); var t := Obra.new(); t.m = MapaDatos.de(id); _obras[id] = t; t.plan = t.m.trozos(t.m.region)
	if p == Vector2.INF: var e: Array = t.m.ficha.entradas.inicio; p = Vector2(e[0], e[1])
	t.plan.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _dist(a, p) < _dist(b, p))      # primero lo de cerca
	_alrededor(t, p); t.tareas.fondo = WorkerThreadPool.add_task(t.horizonte, false, "horizonte")
	var n := 0
	while n < t.plan.size() and _dist(t.plan[n], p) < VISTA + 40.0: t.pedidos[n] = true; n += 1
	if n: t.grupo = WorkerThreadPool.add_group_task(t.lejano, n, -1, false, "barrio lejano")

static func _alrededor(t: Obra, p: Vector2) -> void:
	if p == Vector2.INF: return
	for q in t.plan: if _dist(q, p) < 34.0 and not t.hechos.has(q) and not t.tareas.has(q) and not t.espera_alguno(q): t.tareas[q] = WorkerThreadPool.add_task(t.calcula.bind(q), true, "trozo de barrio")

static func subir(id: String) -> void:
	## Una vez por fotograma mientras te acercas: pasa a la gráfica, poco a poco, lo que ya está calculado. Así al cruzar solo hay que enseñarlo.
	var t: Obra = _obras.get(id)
	if t == null or not t.espera_alguno(): return
	t.cerrojo.lock(); var l := t.listos.keys().slice(0, 4); t.cerrojo.unlock()
	for k in l:
		var x: Variant = t.recoger(k)
		if x == null: continue
		if k is Vector2i: t.hechos[k] = x.map(Constructor3D.subir); t.esperar(k); return
		if k == "fondo": t.fondo = Constructor3D.subir(x)
		else: t.lejanos[t.plan[int(k.substr(1))]] = Constructor3D.subir(x)

static func soltar(menos: Array) -> void:
	for id: String in _obras.keys(): if not id in menos: _obras[id].terminar(); _obras.erase(id)

static func terminar() -> void: soltar([])

static func faltan() -> bool:
	## Para las capturas: ¿queda algo por calcular?
	return _obras.values().any(func(t: Obra) -> bool: return not t.tareas.is_empty())

# --- en pantalla ---
func _ready() -> void:
	adelantar(d.id); t = _obras[d.id]; _lejania(1000)

func _lejania(cuantos: int) -> void:
	## La ciudad lejana, a medida que está lista: nadie espera por ella.
	if t.fondo == null:
		var l: Variant = t.recoger("fondo"); if l != null: t.fondo = Constructor3D.subir(l)
	if t.fondo and _nodo_fondo == null: _nodo_fondo = _pon(t.fondo, "lejos3d", self)
	for k: int in t.pedidos:
		var q := t.plan[k]
		if _nodos_lejos.has(q): continue
		if not t.lejanos.has(q):
			var l: Variant = t.recoger("l%d" % k)
			if l == null: continue
			t.lejanos[q] = Constructor3D.subir(l)
		_nodos_lejos[q] = _pon(t.lejanos[q], "lejos3d", self); _nodos_lejos[q].visibility_range_end = VISTA; _nodos_lejos[q].visible = not _puestos.has(q); cuantos -= 1
		if cuantos <= 0: return

func _pon(malla: Mesh, k: String, padre: Node) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = malla; n.material_override = mats[k]; padre.add_child(n); return n

func atender(p: Vector2, de_golpe := false) -> void:
	## Una vez por fotograma. p: dónde está quien mira, en casillas de este mapa.
	if p.distance_to(_mirado) > 16.0:                       # en los barrios grandes, lo de lejos se va pidiendo al acercarse
		_mirado = p
		for k in t.plan.size(): if not t.pedidos.has(k) and _dist(t.plan[k], p) < VISTA + 40.0: t.pedidos[k] = true; t.tareas["l%d" % k] = WorkerThreadPool.add_task(t.lejano.bind(k), false, "barrio lejano")
	if _nodos_lejos.size() < t.pedidos.size() or _nodo_fondo == null: _lejania(6)
	var faltan: Array = d.trozos(Rect2i(Vector2i(p), Vector2i.ONE).grow(int(CERCA))).filter(func(q: Vector2i) -> bool: return not _puestos.has(q) and _dist(q, p) < CERCA)
	faltan.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _dist(a, p) < _dist(b, p))
	var subidos := 0
	for q in faltan:
		var urge: bool = de_golpe and _dist(q, p) < 20.0
		if not t.hechos.has(q):
			var l: Variant = t.recoger(q)
			if l == null and urge: t.esperar(q); l = t.recoger(q)
			if l == null and urge: t.calcula(q); l = t.recoger(q)
			if l == null:
				if not t.tareas.has(q) and t.tareas.keys().filter(func(x: Variant) -> bool: return x is Vector2i).size() < A_LA_VEZ: t.tareas[q] = WorkerThreadPool.add_task(t.calcula.bind(q), true, "trozo de barrio")
				continue
			t.hechos[q] = l.map(Constructor3D.subir); subidos += 1
			t.esperar(q)
		_poner(q)
		if subidos > 0 and not de_golpe: break
	for k in t.tareas.keys(): if WorkerThreadPool.is_task_completed(t.tareas[k]): t.esperar(k)
	for q in _puestos.keys():
		if _dist(q, p) > SOLTAR: _puestos[q].nodo.queue_free(); _puestos.erase(q); if _nodos_lejos.has(q): _nodos_lejos[q].visible = true
	t.cerrojo.lock(); for k in t.listos.keys(): if k is Vector2i and not t.tareas.has(k) and _dist(k, p) > SOLTAR: t.listos.erase(k)      # calculado y ya no hace falta
	t.cerrojo.unlock()
	if t.hechos.size() > GUARDAR:
		var l := t.hechos.keys(); l.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _dist(a, p) > _dist(b, p)); if not _puestos.has(l[0]): t.hechos.erase(l[0])
	var hechos := 0
	for q in _puestos:
		if _puestos[q].firma == firma: continue
		_condicionales(q); hechos += 1
		if hechos >= 2 and not de_golpe: break

func _poner(q: Vector2i) -> void:
	var n := Node3D.new(); add_child(n); var m: Array = t.hechos[q]
	for k in 4:
		if m[k].get_surface_count() == 0: continue
		var v := _pon(m[k], ["mundo3d", "ventana3d", "objeto3d", "cartel3d"][k], n)
		if k == 3: v.custom_aabb = _hueco(q)
	_puestos[q] = {"nodo": n, "si": [_pon(null, "objeto3d", n), _pon(null, "cartel3d", n)], "firma": ""}
	_puestos[q].si[1].custom_aabb = _hueco(q); _condicionales(q); if _nodos_lejos.has(q): _nodos_lejos[q].visible = false

func _condicionales(q: Vector2i) -> void:
	var pu: Dictionary = _puestos[q]; pu.firma = firma; var l := obra.objetos(d.en_trozo(q, "objetos"), 1)
	for k in 2: pu.si[k].mesh = Constructor3D.subir(l[k])

func _hueco(q: Vector2i) -> AABB: return AABB(Vector3(q.x * MapaDatos.T - 5, -1, q.y * MapaDatos.T - 5), Vector3(MapaDatos.T + 10, 20, MapaDatos.T + 10))
