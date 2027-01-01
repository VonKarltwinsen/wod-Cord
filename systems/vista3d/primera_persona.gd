class_name PrimeraPersona
extends Node3D
## Vista en primera persona del mismo mundo. El juego sigue ocurriendo en el mapa de siempre; aquí solo se mira de otra forma.
const OJOS := 1.85
const RADIO := {"luz_chica": 1.5, "luz_media": 3.0, "luz_grande": 5.0, "luz_farola": 7.5, "luz_ventana": 3.2}
var juego: Juego
var activa := false
var giro := 0.0                  # hacia dónde se mira, en radianes: 0 es el norte del mapa
var alza := 0.0
var camara := Camera3D.new()
var _mundo: Node3D
var _sitios: Array = []          # mapas a la vista: el que se pisa y, si es un sitio alto, el barrio de abajo
var _mats := {}                  # los materiales de muestra; cada mapa usa una copia
var _gente := {}                 # Actor -> malla
var _coches := {}                # nodo 2D del coche -> malla
var _mallas_coche := {}
var _vel_giro := 0.0
var _t := 0.0
var _tarea := -1
var _parpadeo := 0.0
static var _hechas := {}         # mapa -> [paredes y suelos, ventanas, ciudad lejana]: no cambian nunca
static var _listas := {}         # lo mismo, calculado en segundo plano y a la espera de subir a la gráfica
var _entorno := WorldEnvironment.new()
var _cielo := ShaderMaterial.new()
var _lluvia := Control.new()

func _init(j: Juego) -> void:
	juego = j

func _ready() -> void:
	camara.keep_aspect = Camera3D.KEEP_WIDTH; camara.near = 0.05; camara.far = 1100; add_child(camara)
	_cielo.shader = load("res://systems/vista3d/cielo3d.gdshader")
	for p in [["sierra", "sierra"], ["ciudad", "lejos"], ["ventanas", "lejos_ventanas"]]: _cielo.set_shader_parameter(p[0], load("res://art/ciudad/%s.png" % p[1]))
	var e := Environment.new(); var s := Sky.new(); s.sky_material = _cielo; s.process_mode = Sky.PROCESS_MODE_REALTIME; s.radiance_size = Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_SKY; e.sky = s; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; _entorno.environment = e
	for k in ["mundo3d", "cartel3d", "ventana3d", "lejos3d"]: var m := ShaderMaterial.new(); m.shader = load("res://systems/vista3d/%s.gdshader" % k); _mats[k] = m
	_mats["objeto3d"] = _mats.mundo3d.duplicate(); _mats.objeto3d.set_shader_parameter("rejilla", false)
	_mats.mundo3d.set_shader_parameter("dibujo", load("res://art/casillas.png")); _mats.ventana3d.set_shader_parameter("dibujo", load("res://art/casillas.png"))
	for k in ["objeto3d", "cartel3d"]: _mats[k].set_shader_parameter("dibujo", load("res://art/objetos3d.png"))
	var capa := CanvasLayer.new(); capa.layer = 2; add_child(capa)
	_lluvia.set_anchors_preset(Control.PRESET_FULL_RECT); _lluvia.mouse_filter = Control.MOUSE_FILTER_IGNORE; _lluvia.draw.connect(_llueve); capa.add_child(_lluvia)
	visible = false; _lluvia.visible = false
	Avisos.minuto_cambiado.connect(func(_a: int, _b: int) -> void: if activa: refrescar())
	Avisos.hecho_cambiado.connect(func(_k: String) -> void: if activa: refrescar.call_deferred())
	_tarea = WorkerThreadPool.add_task(_adelantar.bind("manzana"), false, "barrio en 3D"); _calentar()

func _adelantar(id: String) -> void:
	_listas[id] = Constructor3D.new(MapaDatos.de(id)).obra_fija()

func _calentar() -> void:
	## La primera vez que se usa cada pintura la gráfica se para a prepararla: se hace en la portada, sin que se vea.
	var n := Node3D.new(); add_child(n)
	for m in _mats.values() + [_pintura_gente()]:
		var q := MeshInstance3D.new(); var malla := QuadMesh.new(); q.mesh = malla; q.material_override = m; q.position = Vector3(0, 0, -3); n.add_child(q)
	var c := Camera3D.new(); n.add_child(c); c.current = true; add_child(_entorno)
	for _i in 2: juego.pantalla.ojos.render_target_update_mode = SubViewport.UPDATE_ONCE; await get_tree().process_frame; await get_tree().process_frame
	n.queue_free()
	if not activa and _entorno.get_parent(): remove_child(_entorno)

func _exit_tree() -> void:
	if _tarea >= 0: WorkerThreadPool.wait_for_task_completion(_tarea); _tarea = -1

static func _pintura_gente() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://systems/vista3d/gente3d.gdshader"); return m

func poner(si: bool) -> void:
	activa = si and juego.vista != null
	visible = activa; camara.current = activa; juego.hud.primera = activa; juego.pantalla.ver("ojos" if activa else "mundo", juego.mirador != null)
	if activa:
		if _entorno.get_parent() == null: add_child(_entorno)
		construir()
	else:
		if _entorno.get_parent(): remove_child(_entorno)
		_vaciar(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _lluvia.visible = false

func opciones() -> void: camara.fov = Ajustes.valores.campo

func _vaciar() -> void:
	if _mundo: _mundo.queue_free(); _mundo = null
	_gente.clear(); _coches.clear(); _mallas_coche.clear(); _sitios.clear()

func construir() -> void:
	## Al cambiar de mapa o de vista.
	_vaciar()
	_mundo = Node3D.new(); add_child(_mundo)
	_sitio(juego.vista, Vector3.ZERO, juego.vista.edificios != null)
	if juego.mirador:
		var m: Dictionary = juego.vista.datos.ficha.mirador; _sitio(juego.mirador, -Vector3(m.x, Constructor3D.alto(float(m.altura)) + 0.02, m.y), true)
		var h: Array = m.hueco                                # aquí está lo que se pisa: el barrio no lo atraviesa
		for k in ["mundo3d", "ventana3d"]: _sitios[1].mats[k].set_shader_parameter("hueco_a", Vector3(h[0], h[1], h[2])); _sitios[1].mats[k].set_shader_parameter("hueco_b", Vector3(h[3], h[4], h[5]))
	alza = 0.0
	giro = {"arriba": 0.0, "izquierda": PI / 2, "abajo": PI, "derecha": -PI / 2}[juego.jugador.actor.mira]
	refrescar(); _process(0.0)

func _sitio(v: MapaVista, o: Vector3, aire: bool) -> void:
	var obra := Constructor3D.new(v.datos); var id := v.datos.id; var mats := {}
	for k in _mats: mats[k] = _mats[k].duplicate(); mats[k].set_shader_parameter("origen", o); mats[k].set_shader_parameter("medida", Vector2(v.datos.ancho, v.datos.alto)); mats[k].set_shader_parameter("lejos", 210.0 if aire else 60.0)
	if not _hechas.has(id):
		if _tarea >= 0 and id == "manzana": WorkerThreadPool.wait_for_task_completion(_tarea); _tarea = -1
		_hechas[id] = (_listas[id] if _listas.has(id) else obra.obra_fija()).map(Constructor3D.subir); _listas.erase(id)
	var s := {"v": v, "obra": obra, "mats": mats, "o": o, "aire": aire, "firma": "?", "firma_luz": "", "imagenes": [], "ambiente": Color.WHITE, "niebla": Vector3.ZERO}
	var pon := func(malla: Mesh, k: String) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = malla; n.material_override = mats[k]; n.position = o; _mundo.add_child(n); return n
	for k in 3: if _hechas[id][k]: pon.call(_hechas[id][k], ["mundo3d", "ventana3d", "lejos3d"][k])
	s.cuerpos = pon.call(null, "objeto3d"); s.carteles = pon.call(null, "cartel3d"); _sitios.append(s)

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
		for o in s.obra.d.ficha.objetos: if o.has("si"): hay += "1" if Narrativa.cumple(o.si) else "0"
		if hay != s.firma:
			s.firma = hay; var m: Array = s.obra.objetos(); s.cuerpos.mesh = m[0]; s.carteles.mesh = m[1]
			s.carteles.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(s.obra.d.ancho + 10, 20, s.obra.d.alto + 10))
		s.ambiente = s.v.ambiente.color; var nb := bruma if s.aire else Color(0.03, 0.02, 0.04); s.niebla = Vector3(nb.r, nb.g, nb.b)
		_luces(s, alt)
		for k in s.mats: s.mats[k].set_shader_parameter("ambiente", Vector3(s.ambiente.r, s.ambiente.g, s.ambiente.b)); s.mats[k].set_shader_parameter("niebla", s.niebla)
		s.mats.ventana3d.set_shader_parameter("parte", oc); s.mats.ventana3d.set_shader_parameter("hora", Tiempo.hora() / 24.0); s.mats.ventana3d.set_shader_parameter("noche", 1.0 if Tiempo.es_de_noche() else 0.0)
		s.mats.lejos3d.set_shader_parameter("ocupacion", oc); s.mats.lejos3d.set_shader_parameter("noche", 1.0 if Tiempo.es_de_noche() else 0.0)

func _luces(s: Dictionary, alt: float) -> void:
	var lista := []; var f := ""; var fuera: bool = s.obra.fuera
	for l in s.obra.d.ficha.get("luces", []):
		if l.has("si") and not Narrativa.cumple(l.si): continue
		var col := Color(l.get("color", "#ffffff")); var en: float = l.get("energia", 1.0); var an: String = l.get("anim", "fija")
		if an == "sol": en *= snappedf(smoothstep(-5, 10, alt), 0.1); col = Color("#ff9a6b").lerp(Color("#dfe2ea"), snappedf(smoothstep(0, 14, alt), 0.1))
		elif fuera: en *= 1.0 - 0.9 * snappedf(smoothstep(0, 8, alt), 0.25)      # a pleno sol, una farola no se nota
		if en < 0.02: continue
		f += "%s,%s,%s;" % [l.x, l.y, en]
		lista.append([l.x, l.y, RADIO.get(l.t, 4.0), col * en, an in ["neon", "vela", "tele"], not fuera])
	if f == s.firma_luz and not s.imagenes.is_empty(): return
	s.firma_luz = f; s.imagenes = s.obra.lucernario(lista)
	for k in s.mats: s.mats[k].set_shader_parameter("luces", ImageTexture.create_from_image(s.imagenes[0])); s.mats[k].set_shader_parameter("luces_vivas", ImageTexture.create_from_image(s.imagenes[1]))

func _luz_en(s: Dictionary, p: Vector2) -> Color:
	var c := Vector2i(clampi(int(p.x * 2), 0, s.imagenes[0].get_width() - 1), clampi(int(p.y * 2), 0, s.imagenes[0].get_height() - 1))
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
	if activa and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:      # el clic también vale para actuar
		var ac := InputEventAction.new(); ac.action = "actuar"; ac.pressed = e.pressed; Input.parse_input_event(ac); return
	if not activa or juego.ocupado or not e is InputEventMouseMotion or (Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless"): return
	var s: float = 0.0005 * Ajustes.valores.raton
	giro -= e.screen_relative.x * s; alza = clampf(alza - e.screen_relative.y * s, -0.6, 0.75)

func _process(d: float) -> void:
	if not activa or _mundo == null or juego.jugador == null: return
	_t += d
	var quiere := Input.MOUSE_MODE_VISIBLE if juego.ocupado or not get_window().has_focus() else Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != quiere: Input.mouse_mode = quiere
	var a := juego.jugador.actor
	if not juego.ocupado:
		_vel_giro = move_toward(_vel_giro, Input.get_axis("giro_der", "giro_izq") * 0.42 * Ajustes.valores.giro, d * 14.0); giro += _vel_giro * d      # arranca y para con suavidad
		alza = clampf(alza + Input.get_axis("baja_vista", "alza_vista") * 1.4 * d, -0.6, 0.75)
	giro = wrapf(giro, -PI, PI)
	var p: Vector2 = (a._pos + Vector2(8, -5)) / 16.0
	camara.position = Vector3(p.x, OJOS, p.y); camara.rotation = Vector3(alza, giro, 0)
	var k := fmod(_t, 7.0)
	var luz := 0.7 if (k > 6.1 and k < 6.25) or (k > 6.4 and k < 6.75) else 1.0
	if luz != _parpadeo:
		_parpadeo = luz
		for s in _sitios: for m in s.mats.values(): m.set_shader_parameter("parpadeo", luz)
	var vivos := {}
	for s in _sitios: _mover_gente(s, p - Vector2(s.o.x, s.o.z), vivos); _mover_coches(s, vivos)
	for lista in [_gente, _coches]: for v in lista.keys(): if not vivos.has(v): lista[v].queue_free(); lista.erase(v)
	_lluvia.visible = Tiempo.llueve() and juego.vista.datos.al_aire(a.casilla)
	if _lluvia.visible: _lluvia.queue_redraw()

func _mover_gente(sitio: Dictionary, yo: Vector2, vivos: Dictionary) -> void:
	for v: Actor in sitio.v.vecinos.values():
		vivos[v] = true
		var s: MeshInstance3D = _gente.get(v)
		if s == null:
			s = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1, 2); q.center_offset = Vector3(0, 1, 0); q.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 2.2, 2)); s.mesh = q
			var m := _pintura_gente(); m.set_shader_parameter("dibujo", v._s.texture); s.material_override = m; _mundo.add_child(s); _gente[v] = s
		var p := (v.position + Vector2(8, -5)) / 16.0; s.position = sitio.o + Vector3(p.x, 0, p.y)
		# qué cara se le ve: de frente, de espaldas o de perfil según hacia dónde mira y dónde estoy yo
		var mira := Vector2(Actor.DIR[v.mira]); var t := (yo - p).normalized(); var de_cara := mira.dot(t)
		var fila := 0 if de_cara > 0.7 else (1 if de_cara < -0.7 else 2); var col: float = v._s.region_rect.position.x / 64.0
		var al_reves := fila == 2 and mira.cross(t) < 0
		var mat: ShaderMaterial = s.material_override; var c := _luz_en(sitio, p)
		mat.set_shader_parameter("trozo", Vector4(col + (0.25 if al_reves else 0.0), fila / 3.0, -0.25 if al_reves else 0.25, 1 / 3.0))
		mat.set_shader_parameter("luz", Vector3(c.r, c.g, c.b)); mat.set_shader_parameter("niebla", sitio.niebla); mat.set_shader_parameter("lejos", 210.0 if sitio.aire else 60.0)

func _mover_coches(sitio: Dictionary, vivos: Dictionary) -> void:
	if sitio.v.trafico == null: return
	for k in sitio.v.trafico._coches:
		vivos[k.n] = true
		if not _coches.has(k.n):
			if not _mallas_coche.has(k.t): _mallas_coche[k.t] = sitio.obra.coche(k.t)
			var n := MeshInstance3D.new(); n.mesh = _mallas_coche[k.t]; n.material_override = sitio.mats.objeto3d; _mundo.add_child(n); _coches[k.n] = n
			n.rotation.y = -k.dir.angle()
		_coches[k.n].position = sitio.o + Vector3(k.p.x / 16.0, 0, k.p.y / 16.0)
		_coches[k.n].rotation.y = lerp_angle(_coches[k.n].rotation.y, -k.dir.angle(), 0.12)      # en las esquinas gira poco a poco

func _llueve() -> void:
	var t := juego.pantalla.ventana; var e := t.y / 360.0
	for i in 110:
		var v := (520.0 + (i * 37 % 240)) * e; var y := fposmod(i * 53.7 * e * 2 + _t * v, t.y + 40) - 20.0; var x := fposmod(i * 97.3 * e * 2 + giro * 360.0 * e, t.x + 40) - 20.0
		_lluvia.draw_line(Vector2(x, y), Vector2(x, y + (14 + i % 5 * 2) * e), Color(0.72, 0.78, 0.9, 0.12 + 0.04 * (i % 4)), maxf(1.0, e))
