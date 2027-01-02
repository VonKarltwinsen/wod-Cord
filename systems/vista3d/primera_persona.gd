class_name PrimeraPersona
extends Node3D
## Vista en primera persona del mismo mundo. El juego sigue ocurriendo en el mapa de siempre; aquí solo se mira de otra forma.
const OJOS := 1.85              # de alguien de talla 1; cada cual mira desde la altura de sus ojos
const LEJOS := 460.0             # a esta distancia la bruma lo tapa todo
var juego: Juego
var activa := false
var giro := 0.0                  # hacia dónde se mira, en radianes: 0 es el norte del mapa
var alza := 0.0
var camara := Camera3D.new()
var _mundo: Node3D
var _sitios: Array = []          # mapas a la vista: el que se pisa y, si es un sitio alto, el barrio de abajo
var _mats := {}                  # los materiales de muestra; cada mapa usa una copia
var _gente := {}                 # Actor -> malla
var _mio: Persona3D              # tu propio cuerpo, sin cabeza
var _coches := {}                # nodo 2D del coche -> malla
var _mallas_coche := {}
var _vel_giro := 0.0
var con: Actor                   # con quién se está hablando
var _hundido := 0.0
var _aparte := 0.0
var _t := 0.0
var _d := 0.0
var _parpadeo := 0.0
static var _hechas := {}         # mapa pequeño -> [paredes y suelos, ventanas]: no cambian nunca. De los grandes se ocupa Barrio3D
var _entorno := WorldEnvironment.new()
var _cielo := ShaderMaterial.new()
var _lluvia := Control.new()

func _init(j: Juego) -> void:
	juego = j

func _ready() -> void:
	Objetos.cambia.connect(_tira); camara.keep_aspect = Camera3D.KEEP_WIDTH; camara.near = 0.05; camara.far = 1100; add_child(camara)
	_cielo.shader = load("res://systems/vista3d/cielo3d.gdshader")
	for p in [["sierra", "sierra"], ["ciudad", "lejos"], ["ventanas", "lejos_ventanas"]]: _cielo.set_shader_parameter(p[0], load("res://art/ciudad/%s.png" % p[1]))
	var e := Environment.new(); var s := Sky.new(); s.sky_material = _cielo; s.process_mode = Sky.PROCESS_MODE_REALTIME; s.radiance_size = Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_SKY; e.sky = s; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; _entorno.environment = e
	for k in ["mundo3d", "cartel3d", "ventana3d", "lejos3d"]: var m := ShaderMaterial.new(); m.shader = load("res://systems/vista3d/%s.gdshader" % k); _mats[k] = m
	_mat_halo.shader = load("res://systems/vista3d/halo3d.gdshader")
	_mats["objeto3d"] = _mats.mundo3d.duplicate(); _mats.objeto3d.set_shader_parameter("rejilla", false)
	_mats.mundo3d.set_shader_parameter("dibujo", load("res://art/casillas.png")); _mats.ventana3d.set_shader_parameter("dibujo", load("res://art/casillas.png"))
	for k in ["mundo3d", "ventana3d"]: _mats[k].set_shader_parameter("finas", load("res://art/finas.png"))
	for k in ["objeto3d", "cartel3d"]: _mats[k].set_shader_parameter("dibujo", load("res://art/objetos3d.png"))
	var capa := CanvasLayer.new(); capa.layer = 2; add_child(capa)
	_lluvia.set_anchors_preset(Control.PRESET_FULL_RECT); _lluvia.mouse_filter = Control.MOUSE_FILTER_IGNORE; _lluvia.draw.connect(_llueve); capa.add_child(_lluvia)
	visible = false; _lluvia.visible = false
	Avisos.minuto_cambiado.connect(func(_a: int, _b: int) -> void: if activa: refrescar())
	Avisos.hecho_cambiado.connect(func(_k: String) -> void: if activa: refrescar.call_deferred())
	for id in Catalogo.todas("mapa"): if Catalogo.ficha("mapa", id).get("fronteras", false): Barrio3D.adelantar(id)
	_calentar()

func _calentar() -> void:
	## La primera vez que se usa cada pintura la gráfica se para a prepararla: se hace en la portada, sin que se vea.
	var n := Node3D.new(); add_child(n)
	for m in _mats.values():
		var q := MeshInstance3D.new(); var malla := QuadMesh.new(); q.mesh = malla; q.material_override = m; q.position = Vector3(0, 0, -3); n.add_child(q)
	var c := Camera3D.new(); n.add_child(c); c.current = true; add_child(_entorno)
	for _i in 2: juego.pantalla.ojos.render_target_update_mode = SubViewport.UPDATE_ONCE; await get_tree().process_frame; await get_tree().process_frame
	n.queue_free()
	if not activa and _entorno.get_parent(): remove_child(_entorno)

func _exit_tree() -> void:
	Barrio3D.terminar()
	for s in _sitios: if s.tarea >= 0: WorkerThreadPool.wait_for_task_completion(s.tarea)

func poner(si: bool) -> void:
	activa = si and juego.vista != null
	visible = activa; camara.current = activa; juego.hud.primera = activa; juego.pantalla.ver("ojos" if activa else "mundo", juego.mirador != null)
	if juego.vista: juego.vista.alcance = 150 if activa else 46; juego.vista.lejos = 110 if activa else 72
	if activa:
		if _entorno.get_parent() == null: add_child(_entorno)
		Retratista.i.duerma(true)
		construir()
	else:
		if _entorno.get_parent(): remove_child(_entorno)
		juego.pantalla.manos.nada(); _vaciar(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _lluvia.visible = false
		var l := []
		for v in [juego.vista, juego.mirador]: if v: l.append_array(v.vecinos.values() + v.rivales.values() + v.tendidos.values() + ([v.jugador] if v.jugador else []))
		Retratista.i.duerma(false, l.filter(func(a: Variant) -> bool: return is_instance_valid(a)))

func falta() -> int:
	## Trozos de calle de alrededor que aún se están haciendo.
	var n := 0
	for s in _sitios: if s.barrio: n += s.barrio.t.tareas.keys().filter(func(k: Variant) -> bool: return k is Vector2i).size()
	return n

func opciones() -> void: camara.fov = Ajustes.valores.campo

func _tira(m: String, c: Vector2i) -> void: if _mundo and not _sitios.is_empty() and m == _sitios[0].v.datos.id: _tirado(c)

func _vaciar() -> void:
	for s in _sitios: if s.tarea >= 0: WorkerThreadPool.wait_for_task_completion(s.tarea)
	if _mundo: _mundo.free(); _mundo = null      # al momento: la gráfica tiene un tope de personas
	_mio = null; _otro = null; _reflejos.clear(); _gente.clear(); _coches.clear(); _mallas_coche.clear(); _tirados.clear(); _sitios.clear()

func construir() -> void:
	## Al cambiar de mapa o de vista.
	_vaciar()
	_mundo = Node3D.new(); add_child(_mundo)
	_sitio(juego.vista, Vector3.ZERO, juego.vista.fuera)
	if not juego.vista.manchado.is_connected(_manchado): juego.vista.manchado.connect(_manchado)
	if juego.mirador:
		var m: Dictionary = juego.vista.datos.ficha.mirador; _sitio(juego.mirador, -Vector3(m.x, Constructor3D.alto(float(m.altura)) + 0.02, m.y), true)
		_hueco("hueco", m.hueco); _asomado = -1               # aquí está lo que se pisa: el barrio no lo atraviesa
	for c in Objetos.del_mapa(juego.vista.datos.id): _tirado(c)
	alza = 0.0
	giro = {"arriba": 0.0, "izquierda": PI / 2, "abajo": PI, "derecha": -PI / 2}[juego.jugador.actor.mira]
	refrescar()
	for s in _sitios: if s.barrio: s.barrio.atender(_yo(s), true)
	_process(0.0)

var _asomado := -1                 # 1 si se está al aire libre, 0 si bajo techo
func _hueco(cual: String, h: Array) -> void:
	for k in ["mundo3d", "ventana3d"]: _sitios[1].mats[k].set_shader_parameter(cual + "_a", Vector3(h[0], h[1], h[2])); _sitios[1].mats[k].set_shader_parameter(cual + "_b", Vector3(h[3], h[4], h[5]))

func _sitio(v: MapaVista, o: Vector3, aire: bool) -> void:
	var id := v.datos.id; var mats := {}
	for k in _mats: mats[k] = _mats[k].duplicate(); mats[k].set_shader_parameter("origen", o); mats[k].set_shader_parameter("lejos", LEJOS if aire else 60.0)
	var s := {"v": v, "obra": null, "mats": mats, "o": o, "aire": aire, "firma": "?", "firma_luz": "", "imagenes": [], "zona": v.datos.region, "pendiente": [], "tarea": -1, "ambiente": Color.WHITE, "niebla": Vector3.ZERO, "barrio": null}
	if v.datos.grande:
		s.barrio = Barrio3D.new(v.datos, mats); s.obra = s.barrio.obra; s.barrio.position = o; _mundo.add_child(s.barrio)
	else:
		s.obra = Constructor3D.new(v.datos)
		if not _hechas.has(id): _hechas[id] = s.obra.obra_fija().map(Constructor3D.subir)
		var pon := func(malla: Mesh, k: String) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = malla; n.material_override = mats[k]; n.position = o; _mundo.add_child(n); return n
		for k in 2: pon.call(_hechas[id][k], ["mundo3d", "ventana3d"][k])
		s.cuerpos = pon.call(null, "objeto3d"); s.carteles = pon.call(null, "cartel3d")
	_sitios.append(s); reflejar()

func reflejar() -> void:
	## Los espejos y el suelo pulido del sitio donde estás. También al quitarlos o ponerlos en las opciones.
	for r in _reflejos: r.queue_free()
	_reflejos.clear(); if _sitios.is_empty() or not Ajustes.valores.reflejos: return
	for f: Dictionary in _sitios[0].v.datos.ficha.get("reflejos", []): var r := Reflejo3D.de(f); r.position += _sitios[0].o; _mundo.add_child(r); _reflejos.append(r)

func _yo(s: Dictionary) -> Vector2:
	## Dónde estoy, en casillas de ese mapa.
	return (juego.jugador.actor._pos + Vector2(8, -5)) / 16.0 - Vector2(s.o.x, s.o.z)

func refrescar() -> void:
	## Una vez por minuto de juego: luz, cielo y lo que haya aparecido o desaparecido.
	if _mundo == null or juego.vista == null: return
	var alt := Tiempo.altura_sol()
	# cielo
	var l := smoothstep(-8.0, 10.0, alt); var llueve := Tiempo.llueve(); var alba := clampf(1.0 - absf(alt + 1.0) / 8.0, 0.0, 1.0) * (0.45 if llueve else 1.0)
	var alto := Color("#0c0b1e").lerp(Color("#5a5f74") if llueve else Color("#5d8fc3"), l); var medio := Color("#1a1733").lerp(Color("#767686") if llueve else Color("#93bcd8"), l).lerp(Color("#7a3a55"), alba * 0.7)
	var bajo := Color("#3b2344").lerp(Color("#8d8a92") if llueve else Color("#d3dcd6"), l).lerp(Color("#e0794a"), alba * 0.8)
	var bruma := bajo.lerp(medio, 0.35); var oc := Poblacion.ventanas_encendidas(Tiempo.hora())
	for p in [["alto", alto], ["medio", medio], ["bajo", bajo], ["suelo", bruma]]: _cielo.set_shader_parameter(p[0], Vector3(p[1].r, p[1].g, p[1].b))
	_cielo.set_shader_parameter("estrellas", 0.0 if llueve else 1.0 - smoothstep(-10.0, -2.0, alt)); _cielo.set_shader_parameter("fase", Tiempo.luna()); _cielo.set_shader_parameter("luz", l); _cielo.set_shader_parameter("ocupacion", oc)
	for s in _sitios:
		var hay := ""
		for c in s.obra.d.condiciones: hay += "1" if Narrativa.cumple(s.obra.d.condiciones[c]) else "0"
		if hay != s.firma:
			s.firma = hay
			if s.barrio: s.barrio.firma = hay
			else:
				var m: Array = s.obra.objetos(s.obra.d.ficha.objetos); s.cuerpos.mesh = Constructor3D.subir(m[0]); s.carteles.mesh = Constructor3D.subir(m[1])
				s.carteles.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(s.obra.d.ancho + 10, 20, s.obra.d.alto + 10))
		s.ambiente = s.v.ambiente.color; var nb := bruma if s.aire else Color(0.03, 0.02, 0.04); s.niebla = Vector3(nb.r, nb.g, nb.b)
		_luces(s, alt); var mo := 1.0 if llueve and s.obra.fuera and Ajustes.valores.noche else 0.0
		for k in ["mundo3d", "objeto3d"]: s.mats[k].set_shader_parameter("mojado", mo)
		_mat_halo.set_shader_parameter("bruma", 0.8 if llueve else 0.0)
		for k in s.mats: s.mats[k].set_shader_parameter("ambiente", Vector3(s.ambiente.r, s.ambiente.g, s.ambiente.b)); s.mats[k].set_shader_parameter("niebla", s.niebla)
		s.mats.ventana3d.set_shader_parameter("parte", oc); s.mats.ventana3d.set_shader_parameter("hora", Tiempo.hora() / 24.0); s.mats.ventana3d.set_shader_parameter("noche", 1.0 if Tiempo.es_de_noche() else 0.0)
		s.mats.lejos3d.set_shader_parameter("ocupacion", oc); s.mats.lejos3d.set_shader_parameter("noche", 1.0 if Tiempo.es_de_noche() else 0.0)

var _mat_halo := ShaderMaterial.new()
var _mojado := 0.0
const LADO_LUZ := 6                # trozos de lado que abarca la imagen de luces de un mapa grande
func _luces(s: Dictionary, alt: float) -> void:
	var lista := []; var d: MapaDatos = s.obra.d; var zona: Rect2i = d.region; var f := ""
	if s.barrio:                                          # solo lo que rodea a quien mira
		var q := MapaDatos.trozo_de(_yo(s).x, _yo(s).y) - Vector2i(LADO_LUZ / 2, LADO_LUZ / 2); zona = Rect2i(q * MapaDatos.T, Vector2i(LADO_LUZ + 1, LADO_LUZ + 1) * MapaDatos.T); f = "%s %s %s" % [q, s.firma, snappedf(smoothstep(0, 8, alt), 0.25)]
		if s.tarea >= 0 or f == s.firma_luz: return
	lista = Luces.lamparas(d, zona)
	if not s.barrio: for l in lista: f += "%s,%s,%s;" % [l[0], l[1], l[3]]
	if f == s.firma_luz and not s.imagenes.is_empty(): return
	s.firma_luz = f
	if s.barrio and not s.imagenes.is_empty(): s.tarea = WorkerThreadPool.add_task(_iluminar.bind(s, lista, zona), false, "luces"); return
	_iluminar(s, lista, zona); _encender(s)

static func _iluminar(s: Dictionary, lista: Array, zona: Rect2i) -> void: s.lamparas = lista; s.pendiente = [s.obra.lucernario(lista, zona), zona]

func rehacer_luces() -> void:
	for s in _sitios: if s.has("lamparas"): _halos(s)
	refrescar()

func _halos(s: Dictionary) -> void:
	## Resplandor y haz de cada farola encendida de alrededor. Un solo dibujo repetido: cuesta lo mismo una que quinientas.
	if not s.has("halos"):
		var n := MultiMeshInstance3D.new(); n.multimesh = MultiMesh.new(); n.multimesh.transform_format = MultiMesh.TRANSFORM_3D; n.multimesh.use_colors = true; n.multimesh.use_custom_data = true; n.multimesh.mesh = QuadMesh.new(); n.material_override = _mat_halo; n.position = s.o; n.sorting_offset = 50.0; _mundo.add_child(n); s.halos = n
	var l: Array = s.lamparas.filter(func(q: Array) -> bool: return q[6].has("alto")) if s.obra.fuera and Ajustes.valores.noche else []; var mm: MultiMesh = s.halos.multimesh; mm.instance_count = l.size() * 2
	for i in l.size():
		var q: Array = l[i]; var h: float = q[6].alto; var c: Color = Color(q[6].get("color", "#ffffff")); var z: float = q[1] + (0.95 if h > 4.0 else 1.35)
		for k in 2: mm.set_instance_transform(i * 2 + k, Transform3D(Basis.IDENTITY, Vector3(q[0], h, z))); mm.set_instance_color(i * 2 + k, c * minf(1.0, q[3].get_luminance() * 1.4)); mm.set_instance_custom_data(i * 2 + k, Color(k, 1.0 if q[4] else 0.0, 1.3 if k == 0 else 2.6, h))
	if l: s.halos.custom_aabb = AABB(Vector3(s.zona.position.x, -1, s.zona.position.y), Vector3(s.zona.size.x, 12, s.zona.size.y))

func _encender(s: Dictionary) -> void:
	s.imagenes = s.pendiente[0]; s.zona = s.pendiente[1]; s.pendiente = []; var l := ImageTexture.create_from_image(s.imagenes[0]); var v := ImageTexture.create_from_image(s.imagenes[1])
	_halos(s)
	for k in s.mats: s.mats[k].set_shader_parameter("luces", l); s.mats[k].set_shader_parameter("luces_vivas", v); s.mats[k].set_shader_parameter("esquina", Vector2(s.zona.position)); s.mats[k].set_shader_parameter("medida", Vector2(s.zona.size))

func _luz_en(s: Dictionary, p: Vector2) -> Color:
	var q := (p - Vector2(s.zona.position)) * 2; var c := Vector2i(clampi(int(q.x), 0, s.imagenes[0].get_width() - 1), clampi(int(q.y), 0, s.imagenes[0].get_height() - 1))
	var a: Color = s.ambiente + s.imagenes[0].get_pixelv(c) + s.imagenes[1].get_pixelv(c); a.a = 1.0
	return Color(minf(a.r, 1.2), minf(a.g, 1.2), minf(a.b, 1.2))

# --- moverse y mirar ---
func rumbo() -> Vector2: return Vector2(-sin(giro), -cos(giro))

func cardinal() -> String:
	var r := rumbo()
	return ("derecha" if r.x > 0 else "izquierda") if absf(r.x) > absf(r.y) else ("abajo" if r.y > 0 else "arriba")

func empuje() -> Vector2:
	## Adelante y atrás, y pasos de lado, convertidos a direcciones del mapa.
	var v := Input.get_vector("lado_izq", "lado_der", "arriba", "abajo", 0.25)
	return v.rotated(-giro)

func raton(e: InputEvent) -> void:
	## Lo llama Juego: esta vista vive en su propio lienzo y ahí no llegan el ratón ni las teclas.
	if activa and juego.lid == null and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:      # el clic también vale para actuar
		var ac := InputEventAction.new(); ac.action = "actuar"; ac.pressed = e.pressed; Input.parse_input_event(ac); return
	if not activa or (juego.ocupado and not juego.apunta) or not e is InputEventMouseMotion or (Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless"): return
	var s: float = 0.0005 * Ajustes.valores.raton
	giro -= e.screen_relative.x * s; alza = clampf(alza - e.screen_relative.y * s, -1.42, 0.75)

func _process(d: float) -> void:
	if not activa or _mundo == null or juego.jugador == null: return
	_t += d; _d = d
	var quiere := Input.MOUSE_MODE_VISIBLE if (juego.ocupado and not juego.apunta) or not get_window().has_focus() else Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != quiere: Input.mouse_mode = quiere
	var a := juego.jugador.actor
	if not juego.ocupado or juego.apunta:
		_vel_giro = move_toward(_vel_giro, Input.get_axis("giro_der", "giro_izq") * 0.42 * Ajustes.valores.giro, d * 14.0); giro += _vel_giro * d      # arranca y para con suavidad
		alza = clampf(alza + Input.get_axis("baja_vista", "alza_vista") * 1.4 * d, -1.42, 0.75)
	elif con and is_instance_valid(con):
		# la cara de quien habla, a la izquierda y por encima del texto: se gira hacia ella sin prisa
		var h := con.pies() - a.pies(); var k := 1.0 - exp(-d * 6.0); giro = lerp_angle(giro, atan2(-h.x, -h.y) - 0.50, k); alza = lerpf(alza, atan2(1.78 * float(con.aspecto.get("talla", 1.0)) - _ojos(a), maxf(h.length() / 16.0, 0.8)) - 0.10, k)
	giro = wrapf(giro, -PI, PI)
	var p: Vector2 = (a.sitio() + Vector2(8, -5)) / 16.0; var baja := _acomoda(a, d)
	var asoma := 0.17 * sin(-minf(alza, 0.0))      # al bajar la cabeza, los ojos se adelantan al pecho
	camara.position = Vector3(p.x - sin(giro) * asoma, _ojos(a) - asoma * 0.35 + _altura(a, d) - baja.y, p.y - cos(giro) * asoma); camara.rotation = Vector3(alza, giro, 0); camara.position += Vector3(baja.x, 0, baja.z)
	if juego.lid: _en_pelea(p, d)
	else:
		_al_suelo(1.0 if a.caido else 0.0, d * 1.5, a.caido != "")
		if camara.fov != float(Ajustes.valores.campo): opciones()
	if _sitios.size() > 1:
		var al_aire := int(juego.vista.datos.al_aire(Vector2i(p.floor())))
		if al_aire != _asomado: _asomado = al_aire; _hueco("dentro", [0, 0, 0, 0, 0, 0] if al_aire else juego.vista.datos.ficha.mirador.get("dentro", [0, 0, 0, 0, 0, 0]))
	_aparte = move_toward(_aparte, clampf(1.75 - con.pies().distance_to(a.pies()) / 16.0, 0.0, 0.5) if con and is_instance_valid(con) else 0.0, d * 1.6)      # de muy cerca, medio paso atrás para verle la cara entera
	if _aparte > 0.0:
		var at := Vector2(sin(giro), cos(giro)) * _aparte
		while at.length() > 0.05 and not juego.vista.datos.pisable(Vector2i((p + at * 1.5).floor())): at *= 0.7
		camara.position += Vector3(at.x, 0, at.y)
	_mio_visible(_aparte < 0.02 and _suelo < 0.05 and juego.movil == null)
	var k := fmod(_t, 7.0)
	var luz := 0.7 if (k > 6.1 and k < 6.25) or (k > 6.4 and k < 6.75) else 1.0
	if luz != _parpadeo:
		_parpadeo = luz
		for s in _sitios: for m in s.mats.values(): m.set_shader_parameter("parpadeo", luz)
		_mat_halo.set_shader_parameter("parpadeo", luz)
	for s in _sitios:
		if s.barrio == null: continue
		s.barrio.atender(_yo(s))
		if s.tarea >= 0 and WorkerThreadPool.is_task_completed(s.tarea): WorkerThreadPool.wait_for_task_completion(s.tarea); s.tarea = -1; _encender(s)
		elif s.tarea < 0 and Engine.get_process_frames() % 20 == 0: _luces(s, Tiempo.altura_sol())
	var vivos := {}
	_faros = []; for s in _sitios: _mover_gente(s, vivos); _mover_coches(s, vivos)
	_faros.sort_custom(func(q: Vector4, w: Vector4) -> bool: return Vector2(q.x, q.y).distance_squared_to(p) < Vector2(w.x, w.y).distance_squared_to(p))
	for i in 4: RenderingServer.global_shader_parameter_set("faro%d" % i, _faros[i] if i < _faros.size() else Vector4.ZERO)
	for lista in [_gente, _coches]: for v in lista.keys(): if not vivos.has(v): lista[v].queue_free(); lista.erase(v)
	_cuerpo(a, p); _delante(a, p); for r in _reflejos: r.mira(camara)
	_lluvia.visible = Tiempo.llueve() and juego.vista.datos.al_aire(a.casilla)
	if _lluvia.visible: _lluvia.queue_redraw()

static func _ojos(a: Actor) -> float: return OJOS * clampf(float(a.aspecto.get("talla", 1.0)), 0.85, 1.15)

func _acomoda(a: Actor, d: float) -> Vector3:
	## Lo que baja la vista al agacharse, sentarse o tumbarse. Despacio y sin balanceos.
	var ac := a.accion; if ac == null: return Vector3.ZERO
	var k := ac.k()
	if ac.f.has("ojos"):
		var h := Vector2(Actor.DIR[ac.hacia]) if ac.hacia else rumbo(); var q := 1.0 - exp(-d * 4.0); if ac.hacia and not ac.volviendo(): giro = lerp_angle(giro, atan2(-h.x, -h.y), q); alza = lerpf(alza, 0.35 if ac.f.pose == "tumbado" else -0.05, q)
		var atras := h * (-0.85 if ac.f.pose == "tumbado" else -0.05) * k; return Vector3(atras.x, (OJOS - float(ac.f.ojos)) * k * _ojos(a) / OJOS, atras.y)
	return Vector3(0, 0.42 * k * smoothstep(0.95, 0.2, ac.alto), 0) if ac.f.pose in ["alcanza", "manos"] else Vector3.ZERO

var _suelo := 0.0
func _en_pelea(p: Vector2, d: float) -> void:
	## El golpe se nota en la cabeza, y al caer se ve el mundo desde el suelo.
	camara.rotation += Vector3(juego.lid.sacude.y, juego.lid.sacude.x, juego.lid.sacude.x * 0.6)
	camara.fov = float(Ajustes.valores.campo) - juego.lid.tiron; var yo := juego.lid.yo
	if not juego.lid.salpica.is_connected(_salpica): juego.lid.salpica.connect(_salpica)
	var tumba := yo != null and yo.estado == "derribado" and yo.t_estado < yo.dura * 0.55
	_al_suelo(1.0 if yo and (yo.estado == "caido" or tumba) else 0.0, d * (2.6 if tumba else 1.5), yo != null and yo.estado == "caido")

func _al_suelo(meta: float, d: float, del_todo: bool) -> void:
	_suelo = move_toward(_suelo, meta, d)
	if _suelo > 0.0:
		var k := _suelo * _suelo * (3.0 - 2.0 * _suelo); var atras := rumbo() * -0.5 * k
		camara.position = Vector3(camara.position.x + atras.x, lerpf(camara.position.y, 0.3, k), camara.position.z + atras.y)
		camara.rotation.z += (1.1 if del_todo else 0.45) * k; camara.rotation.x = lerpf(camara.rotation.x, 0.12 if del_todo else 0.5, k)

func _salpica(en: Vector2, hacia: Vector2, clase: String, cuanto: float) -> void:
	## Gotas de sangre o polvo de la ropa que saltan con un golpe y caen. Duran menos de un segundo.
	if _mundo == null or not activa: return
	var c := CPUParticles3D.new(); var b := BoxMesh.new(); var s := 0.016 if clase == "sangre" else 0.010; b.size = Vector3(s, s, s); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var l := _luz_en(_sitios[0], en); m.albedo_color = (Color("#8a1420") if clase == "sangre" else Color("#b8ab98")) * Color(l.r, l.g, l.b); b.material = m; c.mesh = b
	c.one_shot = true; c.explosiveness = 0.95; c.amount = maxi(3, int((34 if clase == "sangre" else 22) * cuanto)); c.lifetime = 0.75; c.direction = Vector3(hacia.x, 0.7, hacia.y); c.spread = 38.0; c.initial_velocity_min = 0.8; c.initial_velocity_max = 3.4 if clase == "sangre" else 1.8
	c.gravity = Vector3(0, -9.0 if clase == "sangre" else -2.5, 0); c.scale_amount_min = 0.5; c.scale_amount_max = 1.5; c.position = Vector3(en.x, 1.45 if hacia else 1.0, en.y); _mundo.add_child(c); c.emitting = true; c.finished.connect(c.queue_free)

var _gotas: MeshInstance3D
func _manchado(l: Array) -> void:
	if _mundo == null or _sitios.is_empty(): return
	if _gotas == null or not is_instance_valid(_gotas): _gotas = MeshInstance3D.new(); _gotas.mesh = ImmediateMesh.new(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color("#3a0910"); m.cull_mode = BaseMaterial3D.CULL_DISABLED; _gotas.material_override = m; _mundo.add_child(_gotas)
	var im: ImmediateMesh = _gotas.mesh; im.clear_surfaces(); if l.is_empty(): return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in l.size():
		var c := Vector3(l[k][0].x, 0.014 + 0.0003 * k, l[k][0].y); var r: float = l[k][1]
		for i in 7: var a := i * TAU / 7 + k; var b := a + TAU / 7; im.surface_add_vertex(c); im.surface_add_vertex(c + Vector3(cos(a), 0, sin(a)) * r * (0.75 + 0.25 * sin(i * 2.3 + k))); im.surface_add_vertex(c + Vector3(cos(b), 0, sin(b)) * r * (0.75 + 0.25 * sin((i + 1) % 7 * 2.3 + k)))
	im.surface_end()

func _mio_visible(si: bool) -> void: if _mio and _mio.visible != si: _mio.visible = si

func _altura(a: Actor, d: float) -> float:
	## Lo que suben los ojos al saltar y lo poco que se hunden al caer. Nunca de golpe: marea.
	var e := a.esfuerzo; if e == null: return 0.0
	_hundido = lerpf(_hundido, 0.10 * minf(e.golpe / 4.0, 1.3) * sin(PI * clampf(e.aterriza / 0.22, 0.0, 1.0)), minf(1.0, d * 22.0)); return e.alto - _hundido

func _mover_gente(sitio: Dictionary, vivos: Dictionary) -> void:
	for v: Actor in sitio.v.vecinos.values() + sitio.v.tendidos.values() + sitio.v.rivales.values():
		vivos[v] = true
		var s: Persona3D = _gente.get(v)
		if s and not is_same(s.viste, v.aspecto): s.queue_free(); s = null
		if s == null and _gente.size() > 200: continue      # el tope de la gráfica son 256, contando lo que llevan en la mano
		if s == null: s = Persona3D.de(v.aspecto); _mundo.add_child(s); _gente[v] = s; s.rotation.y = atan2(Actor.DIR[v.mira].x, Actor.DIR[v.mira].y)
		var en := (v.sitio() + Vector2(8, -5)) / 16.0; s.position = sitio.o + Vector3(en.x, 0, en.y); var l := _luz_en(sitio, en); s.set_instance_shader_parameter("alumbra", Vector3(l.r, l.g, l.b))
		if not s.has_meta("libre"): s.sigue(v, _d)

var _reflejos: Array[Reflejo3D] = []
var _otro: Persona3D              # tú, entero, tal como te ven los espejos
var _punyos := 0.0
const SUBE_PUNOS := {"bloquea": 0.06, "prepara": 0.16, "pega": 0.06, "recupera": 0.10}      # al pegar, el brazo sale de abajo y no cruza la cara
const SUBE_ARMA := {"libre": 0.13, "bloquea": -0.06, "prepara": 0.18, "pega": 0.10, "recupera": 0.16}
var _sube := 0.20               # cuánto se acercan a los ojos: en guardia, que se vean; al cubrirte, que no tapen al otro
func _cuerpo(a: Actor, p: Vector2) -> void:
	## Lo que ves de ti al mirar abajo. Va un poco por detrás de los ojos para que el cuello no tape la vista.
	if _mio and not is_same(_mio.viste, a.aspecto): _mio.queue_free(); _mio = null
	if _mio == null: _mio = Persona3D.de(a.aspecto); _mio.sin_cabeza = true; _mio.grosor = minf(_mio.grosor, 0.012); _mundo.add_child(_mio); _mio.rotation.y = giro + PI
	var r := rumbo(); var gira := angle_difference(_mio.rotation.y, giro + PI)
	if a.moviendo or absf(gira) > 0.9 or alza < -0.5: _mio.rotation.y = lerp_angle(_mio.rotation.y, giro + PI, minf(1.0, _d * 10.0))      # la cabeza gira antes que los pies
	_mio.position = Vector3(p.x - r.x * 0.12, a.esfuerzo.alto if a.esfuerzo else 0.0, p.y - r.y * 0.12); var l := _luz_en(_sitios[0], p); _mio.set_instance_shader_parameter("alumbra", Vector3(l.r, l.g, l.b))
	_sube = lerpf(_sube, (SUBE_PUNOS if a.lucha.arma == "punos" else SUBE_ARMA).get(a.lucha.estado, 0.20) if a.lucha else 0.20, minf(1.0, _d * 12.0))
	if a.lucha:                                          # en guardia, los punyos tienen que entrar en la vista
		_punyos = move_toward(_punyos, clampf(1.0 + (alza + 0.35) * 3.0, 0.0, 1.0), _d * 4.0); _mio.position += Vector3(r.x * 0.14, _sube, r.y * 0.14) * _punyos * _mio.talla; _mio.rotation.y = giro + PI
	var ac := a.accion; _mio.apunta = -1.0
	if ac:
		if ac.f.has("ojos"): _mio.rotation.y = lerp_angle(_mio.rotation.y, giro + PI, minf(1.0, _d * 8.0))
		elif ac.f.pose in ["alcanza", "manos"]:          # la mano se ve encima de la cosa, no donde caería vista de lado
			var q := ac.punto / 16.0 - p if ac.punto.x < 1e6 else r; var lejos := clampf(q.length() - 0.35, 0.65, 1.6); var ojo := camara.position.y
			_mio.rotation.y = giro + PI + clampf(angle_difference(giro, atan2(-q.x, -q.y)), -0.5, 0.5); _mio.apunta = clampf(lerpf(ojo + (ac.alto - ojo) * 0.68 / lejos, ojo + tan(clampf(alza, -1.0, 0.5) - 0.1) * 0.68, 0.6), 0.9, 1.95)      # y cerca de donde miras
		else: _mio.rotation.y = giro + PI; _mio.position += Vector3(r.x * 0.16, 0.16 if ac.f.pose == "luz" else 0.10, r.y * 0.16) * ac.k() * clampf(1.0 + (alza + 0.45) * 3.0, 0.0, 1.0)
	var g := _mio.rotation.y; _mio.sigue(a, _d); _mio.rotation.y = g
	if _reflejos.is_empty(): return
	if _otro and not is_same(_otro.viste, a.aspecto): _otro.queue_free(); _otro = null
	if _otro == null: _otro = Persona3D.de(a.aspecto); _mundo.add_child(_otro); camara.cull_mask = 0xFFFFF & ~Reflejo3D.CAPA
	_capa(_otro, Reflejo3D.CAPA); _capa(_mio, Reflejo3D.MIA)      # y lo que lleven en la mano
	_otro.position = Vector3(p.x, a.esfuerzo.alto if a.esfuerzo else 0.0, p.y); _otro.set_instance_shader_parameter("alumbra", Vector3(l.r, l.g, l.b)); _otro.sigue(a, _d); _otro.rotation.y = g

func _capa(n: Node, c: int) -> void:
	if n is VisualInstance3D: n.layers = c
	for h in n.get_children(): _capa(h, c)

func _delante(a: Actor, p: Vector2) -> void:
	## La muñeca con el reloj o la mano con el móvil, en su propio lienzo.
	var m := juego.pantalla.manos; var l := _luz_en(_sitios[0], p); var k: float = juego.hud.muneca
	_llevo = move_toward(_llevo, 1.0 if not juego.gps.destino().is_empty() and not juego.ocupado and juego.lid == null and a.caido == "" else 0.0, _d * 3.0); m.camara.fov = camara.fov
	if juego.movil: m.movil(a, juego.movil, l)
	elif k > 0.0: m.hora(a, k, l, a._trecho, _d)
	elif _guardando and is_instance_valid(_guardando): m.movil(a, _guardando, l)
	elif _llevo > 0.0: m.guia(a, juego.gps, _llevo, l, a._trecho, _d)
	else: m.nada()
	if juego.movil: _guardando = juego.movil      # al guardarlo aún baja un momento
	juego.pantalla.delante(m.hay()); _mio.solo = 3 if k > 0.0 and not juego.movil else 0
var _guardando: Movil
var _llevo := 0.0                # cuánto ha subido el móvil que se lleva en la mano al seguir un camino

var _tirados := {}                # «mapa:casilla» -> lo que hay en el suelo
func _tirado(c: Vector2i) -> void:
	var s: Dictionary = _sitios[0]; if _tirados.has(c): _tirados[c].queue_free(); _tirados.erase(c)
	var l: Array = Objetos.suelo(s.v.datos.id, c).lista; if l.is_empty(): return
	var n := Node3D.new(); n.position = s.o + Vector3(c.x + 0.5, 0.012, c.y + 0.5); _mundo.add_child(n); _tirados[c] = n
	for k in range(maxi(0, l.size() - 6), l.size()):
		var m := MeshInstance3D.new(); m.mesh = Cosa3D.malla(l[k]); m.material_override = s.mats.objeto3d; var a := float(hash(str(l[k].o, k, c)) % 628) / 100.0
		m.position = Vector3(cos(a), 0, sin(a)) * (0.0 if l.size() == 1 else 0.26); m.position.y = 0.004 * k; m.rotation.y = a * 1.7; n.add_child(m)

func _semaforos(s: Dictionary) -> void:
	var tr: Trafico = s.v.trafico; var firma := tr.color(true) * 3 + tr.color(false)
	if s.get("firma_sem", -1) == firma: return
	s.firma_sem = firma; var l := Trafico.semaforos(s.v.datos)
	if not s.has("sem"):
		var n := MultiMeshInstance3D.new(); n.multimesh = MultiMesh.new(); n.multimesh.transform_format = MultiMesh.TRANSFORM_3D; n.multimesh.use_colors = true; n.multimesh.use_custom_data = true; n.multimesh.mesh = QuadMesh.new(); n.multimesh.instance_count = l.size()
		n.material_override = _mat_halo; n.position = s.o; var r: Rect2i = s.v.datos.region; n.custom_aabb = AABB(Vector3(r.position.x, -1, r.position.y), Vector3(r.size.x, 12, r.size.y)); _mundo.add_child(n); s.sem = n
	for i in l.size():
		var c := tr.color(l[i][1]); var p: Vector2 = l[i][0] / 16.0
		s.sem.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x - 0.09, [2.84, 3.18, 3.52][c], p.y + 0.05))); s.sem.multimesh.set_instance_color(i, Trafico.LUZ[c]); s.sem.multimesh.set_instance_custom_data(i, Color(0, 0, 0.55, 0))

var _faros: Array = []              # dónde y hacia dónde alumbra cada coche cercano
func _mover_coches(sitio: Dictionary, vivos: Dictionary) -> void:
	if sitio.v.trafico == null: return
	_semaforos(sitio)
	for k in sitio.v.trafico._coches:
		vivos[k.n] = true
		if not _coches.has(k.n):
			if not _mallas_coche.has(k.t): _mallas_coche[k.t] = sitio.obra.coche(k.t)
			var n := MeshInstance3D.new(); n.mesh = _mallas_coche[k.t]; n.material_override = sitio.mats.objeto3d; _mundo.add_child(n); _coches[k.n] = n
			n.rotation.y = -k.dir.angle()
		_coches[k.n].position = sitio.o + Vector3(k.p.x / 16.0, 0, k.p.y / 16.0); var q: Vector3 = _coches[k.n].position
		if k.faro.visible and sitio.o.y > -1.0: var u := Vector2.RIGHT.rotated(-_coches[k.n].rotation.y); _faros.append(Vector4(q.x + u.x * k.largo / 32.0, q.z + u.y * k.largo / 32.0, u.x, u.y))
		_coches[k.n].rotation.y = lerp_angle(_coches[k.n].rotation.y, -k.dir.angle(), 0.12)      # en las esquinas gira poco a poco

func _llueve() -> void:
	var t := juego.pantalla.ventana; var e := t.y / 360.0
	for i in 110:
		var v := (520.0 + (i * 37 % 240)) * e; var y := fposmod(i * 53.7 * e * 2 + _t * v, t.y + 40) - 20.0; var x := fposmod(i * 97.3 * e * 2 + giro * 360.0 * e, t.x + 40) - 20.0
		_lluvia.draw_line(Vector2(x, y), Vector2(x, y + (14 + i % 5 * 2) * e), Color(0.72, 0.78, 0.9, 0.12 + 0.04 * (i % 4)), maxf(1.0, e))
