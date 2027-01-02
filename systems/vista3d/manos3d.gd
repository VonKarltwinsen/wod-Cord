class_name Manos3D
extends SubViewport
## Lo que te pones delante de los ojos en primera persona: la muñeca con el reloj o la mano con el móvil. Es tu brazo de verdad, con tu piel y tu manga,
## pero va en su propio lienzo, encima del mundo: no se mete en las paredes y se lee igual aunque el mundo se vea pixelado. Solo se dibuja mientras hay algo.
const RELOJ := Vector2i(54, 34)          # la esfera, en puntos
const ANCHA := 0.064                     # y en casillas
var camara := Camera3D.new()
var _brazo: Persona3D
var _cosa: Node3D                        # el reloj o el móvil
var _que := ""
var _esfera: SubViewport
var _minuto := -1
var _vaiven := 0.0

func _init() -> void:
	own_world_3d = true; transparent_bg = true; msaa_3d = Viewport.MSAA_4X; positional_shadow_atlas_size = 0; render_target_update_mode = UPDATE_DISABLED
	camara.keep_aspect = Camera3D.KEEP_WIDTH; camara.near = 0.02; camara.far = 6.0; add_child(camara)

func hay() -> bool: return _que != ""

func nada() -> void:
	if _que == "": return
	_que = ""; _minuto = -1; render_target_update_mode = UPDATE_DISABLED
	for n: Node in [_brazo, _cosa, _esfera]: if n: n.queue_free()
	_brazo = null; _cosa = null; _esfera = null

func _prepara(que: String, a: Actor) -> void:
	if _que != que or _brazo == null or not is_same(_brazo.viste, a.aspecto): nada()
	if _que == que: return
	_que = que; render_target_update_mode = UPDATE_ALWAYS; _brazo = Persona3D.de(a.aspecto); _brazo.lleva({}, {}); _brazo.grosor = minf(_brazo.grosor, 0.012); add_child(_brazo)
	_brazo.solo = 1 if que == "hora" else 2; _brazo.punyo = true; _brazo.posa("hora" if que == "hora" else "movil")

func _luz(l: Color, minima: float) -> void: _brazo.set_instance_shader_parameter("alumbra", Vector3(maxf(l.r, minima), maxf(l.g, minima), maxf(l.b, minima)))

static func _sale(k: float) -> float: return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)

# --- el reloj
func hora(a: Actor, k: float, luz: Color, andado: float, d: float) -> void:
	## El brazo sube cruzado desde abajo y gira la muñeca hasta que se lee. k: 0 abajo, 1 delante.
	_prepara("hora", a)
	if _cosa == null: _cosa = _reloj(); add_child(_cosa)
	var ya := Time.get_ticks_msec() / 500      # los dos puntos parpadean
	if _minuto != ya: _minuto = ya; (_esfera.get_child(0) as Control).queue_redraw(); _esfera.render_target_update_mode = UPDATE_ONCE
	_luz(luz, 0.16); (_cosa.get_child(0) as MeshInstance3D).set_instance_shader_parameter("alumbra", Vector3(maxf(luz.r, 0.2), maxf(luz.g, 0.2), maxf(luz.b, 0.2)))
	_vaiven = lerpf(_vaiven, 1.0 if a.moviendo else 0.0, minf(1.0, d * 6.0)); var s := _sale(k); var q := 1.0 - s
	var meta := Transform3D(Basis.from_euler(Vector3(-0.10 - 1.1 * q, 0.16 - 0.5 * q, 0.20 + 0.7 * q)), Vector3(-0.055 - 0.16 * q, -0.072 - 0.24 * q, -0.30) + Vector3(sin(andado * 0.10) * 0.003, absf(cos(andado * 0.10)) * -0.004, 0) * _vaiven)
	_pon(meta, _brazo.munyeca() * MUNYECA)

const MUNYECA := Transform3D(Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0.058, 0.052, -0.004))      # derecha de la esfera, arriba y hacia quien la mira, con el brazo caído
const PALMA := Transform3D(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0.052, -0.085, 0.006))

func _pon(meta: Transform3D, agarre: Transform3D) -> void:
	## Coloca el brazo entero de manera que lo que lleva quede justo ahí.
	_cosa.transform = meta; _brazo.transform = meta * agarre.affine_inverse()

func _reloj() -> Node3D:
	_esfera = _lienzo(RELOJ, func(c: Control) -> void: Hud.esfera(c, Vector2.ZERO))
	var n := Node3D.new(); var m := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var alto := ANCHA * RELOJ.y / RELOJ.x; var g := Color("#2c2f3a")
	_caja(st, Vector3(0, 0, -0.004), Vector3(ANCHA + 0.014, alto + 0.014, 0.014), 0.007, g); _caja(st, Vector3(0, 0, -0.001), Vector3(ANCHA + 0.008, alto + 0.008, 0.014), 0.004, g.lightened(0.12))
	for y in [-0.25, 0.25]: _caja(st, Vector3(ANCHA * 0.5 + 0.009, alto * y * 1.2, -0.004), Vector3(0.006, 0.007, 0.006), 0.001, g.lightened(0.3))      # los botones
	for k in 10:                                          # la correa, alrededor de la muñeca
		var p := func(a: float, r: float) -> Vector3: return Vector3(0, cos(a) * 0.056 * r, -0.056 + sin(a) * 0.056 * r)
		var a1: float = PI * 0.5 + PI * (0.14 + k * 0.172); var a2: float = a1 + PI * 0.172; var col := g.darkened(0.12 if k % 2 else 0.0)
		_cara(st, [p.call(a1, 1.0) + Vector3(-0.019, 0, 0), p.call(a1, 1.0) + Vector3(0.019, 0, 0), p.call(a2, 1.0) + Vector3(0.019, 0, 0), p.call(a2, 1.0) + Vector3(-0.019, 0, 0)], col)
		for x in [-0.019, 0.019]: _cara(st, [p.call(a1, 1.0) + Vector3(x, 0, 0), p.call(a2, 1.0) + Vector3(x, 0, 0), p.call(a2, 0.88) + Vector3(x, 0, 0), p.call(a1, 0.88) + Vector3(x, 0, 0)], col.darkened(0.3))
	m.mesh = st.commit(); m.material_override = _material(); n.add_child(m); n.add_child(_cristal(Vector2(ANCHA, alto), 0.0066, _esfera.get_texture())); return n

# --- el móvil
func movil(a: Actor, m: Movil, luz: Color) -> void:
	## Sube desde el bolsillo, de canto, y se queda de frente justo donde dice la pantalla de los menús: así el ratón toca donde se ve.
	_prepara("movil", a); var t := Vector2(size); var r := m.donde(); var pix := 0.205 / r.size.y; var lejos := pix * t.x / (2.0 * tan(deg_to_rad(camara.fov) / 2.0))
	if _cosa == null: _cosa = _telefono(r.size * pix, Movil.CRISTAL / (Movil.CRISTAL + Vector2.ONE * Movil.MARCO * 2.0), m.lienzo.get_texture()); add_child(_cosa)
	_alumbra(luz)
	var q := 1.0 - _sale(m.alza()); var c := (r.get_center() - t / 2.0) * pix; var giro := Basis.from_euler(Vector3(-1.0 * q, -0.9 * q, -0.5 * q))
	_pon(Transform3D(giro, Vector3(c.x + 0.05 * q, -c.y - 0.30 * q, -lejos - 0.05 * q)), _brazo.mano(1) * PALMA)

const GUIA := Vector2i(48, 92)
func guia(a: Actor, g: Gps, k: float, luz: Color, andado: float, d: float) -> void:
	## Siguiendo un camino, el móvil va en la mano, abajo a la derecha, y se mira de reojo.
	_prepara("guia", a)
	if _cosa == null:
		_esfera = _lienzo(GUIA, func(c: Control) -> void: if g.destino(): Hud.guia(c, g, Vector2.ZERO, GUIA)); _cosa = _telefono(Vector2(0.107, 0.205), Vector2(0.93, 0.965), _esfera.get_texture()); add_child(_cosa)
	var ya := Time.get_ticks_msec() / 100
	if _minuto != ya: _minuto = ya; (_esfera.get_child(0) as Control).queue_redraw(); _esfera.render_target_update_mode = UPDATE_ONCE
	_alumbra(luz); _vaiven = lerpf(_vaiven, 1.0 if a.moviendo else 0.0, minf(1.0, d * 6.0)); var q := 1.0 - _sale(k); var borde := tan(deg_to_rad(camara.fov) / 2.0) * 0.52; var bajo := borde * size.y / maxf(size.x, 1)
	_pon(Transform3D(Basis.from_euler(Vector3(-0.30 - 0.9 * q, -0.30, -0.10)), Vector3(borde - 0.085, 0.118 - bajo - 0.28 * q, -0.52) + Vector3(sin(andado * 0.10) * 0.004, absf(cos(andado * 0.10)) * -0.006, 0) * _vaiven), _brazo.mano(1) * PALMA)

func _alumbra(luz: Color) -> void:
	## La pantalla alumbra la mano que la sujeta.
	_luz(luz, 0.34); for k: int in [0, 2]: var m: float = [0.4, 0.0, 0.34][k]; (_cosa.get_child(k) as MeshInstance3D).set_instance_shader_parameter("alumbra", Vector3(maxf(luz.r, m), maxf(luz.g, m), maxf(luz.b, m)))

func _lienzo(t: Vector2i, pinta: Callable) -> SubViewport:
	var s := SubViewport.new(); s.size = t; s.disable_3d = true; s.render_target_update_mode = UPDATE_ONCE; s.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST; add_child(s)
	var c := Control.new(); c.size = t; c.clip_contents = true; c.draw.connect(pinta.bind(c)); s.add_child(c); return s

func _telefono(t: Vector2, cristal: Vector2, dibujo: Texture2D) -> Node3D:
	var n := Node3D.new(); var c := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var u := t.x / 180.0
	_caja(st, Vector3(0, 0, -0.0062), Vector3(t.x, t.y, 0.012), 11.0 * u, Color("#3c4054")); _caja(st, Vector3(0, 0, -0.0058), Vector3(t.x - 1.6 * u, t.y - 1.6 * u, 0.0116), 10.0 * u, Color("#0a0b11"))
	for y in [0.06, 0.03]: _caja(st, Vector3(t.x / 2.0, t.y * y * 4.0, -0.006), Vector3(0.002, t.y * 0.07, 0.004), 0.0005, Color("#2a2d3c"))
	c.mesh = st.commit(); c.material_override = _material(); n.add_child(c); n.add_child(_cristal(t * cristal, 0.0002, dibujo))
	# las puntas de los dedos por un lado y el pulgar por el otro: lo demás de la mano queda detrás
	var d := MeshInstance3D.new(); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var piel := Color(Persona3D.entero(_brazo.viste).piel)
	for k in 4: _dedo(st, Vector3(-t.x / 2.0 - 0.004, t.y * (-0.02 - 0.085 * k), -0.012), Vector3(-t.x / 2.0 + [0.010, 0.013, 0.012, 0.008][k], t.y * (-0.012 - 0.085 * k), 0.0045), 0.0085, piel)
	_dedo(st, Vector3(t.x / 2.0 + 0.010, t.y * -0.20, -0.014), Vector3(t.x / 2.0 + 0.004, t.y * -0.06, 0.002), 0.0115, piel); _dedo(st, Vector3(t.x / 2.0 + 0.004, t.y * -0.06, 0.002), Vector3(t.x / 2.0 - 0.006, t.y * 0.02, 0.0055), 0.0095, piel)
	d.mesh = st.commit(); d.material_override = _material(); n.add_child(d); return n

static func _dedo(st: SurfaceTool, de: Vector3, a: Vector3, r: float, c: Color) -> void:
	## Una falange: seis caras y las puntas romas.
	var e := (a - de).normalized(); var x := e.cross(Vector3(0.1, 0.2, 1.0)).normalized(); var y := e.cross(x); var aros := [[de, 0.9], [de.lerp(a, 0.5), 1.0], [a, 0.9], [a + e * r * 0.7, 0.5]]
	for k in 3: for i in 6:
		var p := func(q: Array, j: int) -> Vector3: var w := TAU * j / 6.0; return (q[0] as Vector3) + (x * cos(w) + y * sin(w)) * r * float(q[1])
		_cara(st, [p.call(aros[k], i), p.call(aros[k], i + 1), p.call(aros[k + 1], i + 1), p.call(aros[k + 1], i)], c)
	for i in 6: var w := TAU * i / 6.0; var z := TAU * (i + 1) / 6.0; var m: Vector3 = aros[3][0]; _cara(st, [m + (x * cos(w) + y * sin(w)) * r * 0.5, m + (x * cos(z) + y * sin(z)) * r * 0.5, m + e * r * 0.2, m + e * r * 0.2], c)

# --- piezas
static func _material() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://systems/vista3d/aparato3d.gdshader"); return m

static func _cristal(t: Vector2, z: float, dibujo: Texture2D) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = t; n.mesh = q; n.position.z = z; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = dibujo; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; n.material_override = m; return n

static func _cara(st: SurfaceTool, p: Array, c: Color) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	for i in [0, 1, 2, 0, 2, 3]: st.set_color(c); st.set_normal(n); st.add_vertex(p[i])

static func _caja(st: SurfaceTool, en: Vector3, t: Vector3, r: float, c: Color) -> void:
	## Una placa de esquinas romas, mirando a +Z.
	var b := PackedVector2Array()
	for q in 4: for k in 5: var a := PI / 2.0 * (q + k / 4.0); b.append(Vector2((t.x / 2.0 - r) * (1 if q in [0, 3] else -1), (t.y / 2.0 - r) * (1 if q < 2 else -1)) + Vector2.from_angle(a) * r)
	for z: float in [1.0, -1.0]: for i in b.size():
		var p := b[i]; var s := b[(i + 1) % b.size()]
		for v: Vector2 in [Vector2.ZERO, p, s]: st.set_color(c); st.set_normal(Vector3(0, 0, z)); st.add_vertex(en + Vector3(v.x, v.y, z * t.z / 2.0))
	for i in b.size(): var p := b[i]; var s := b[(i + 1) % b.size()]; var z := t.z / 2.0; _cara(st, [en + Vector3(p.x, p.y, -z), en + Vector3(s.x, s.y, -z), en + Vector3(s.x, s.y, z), en + Vector3(p.x, p.y, z)], c.lightened(0.10))
