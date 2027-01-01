class_name Retratista
extends SubViewport
## Las personas vistas desde arriba son las mismas de la primera persona: aquí se retrata a cada una, a su tamaño justo, en una lámina que se
## repinta en cada imagen. Así giran hacia cualquier lado y se mueven igual en las dos vistas, sin dibujar nada dos veces.
const ANCHO := 32; const ALTO := 48; const COLS := 16; const FILAS := 8
const INCLINA := 0.24
static var i: Retratista
var _sitios := {}                 # Actor -> [hueco, Persona3D]
var _libres: Array[int] = []
var duerme := false               # en primera persona nadie mira esta lámina: ni se pinta ni ocupa sitio en la gráfica

func _init() -> void:
	i = self; size = Vector2i(COLS * ANCHO, FILAS * ALTO); transparent_bg = true; own_world_3d = true; render_target_update_mode = SubViewport.UPDATE_ALWAYS; canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	for k in range(COLS * FILAS - 1, -1, -1): _libres.append(k)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = FILAS * ALTO / 16.0; c.position = Vector3(COLS * ANCHO / 32.0, -FILAS * ALTO / 32.0, 20); c.far = 50; add_child(c)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); add_child(e)

func retrata(v: Actor, d: float) -> Rect2:
	## El trozo de lámina donde sale esa persona.
	if not _sitios.has(v):
		if _libres.is_empty(): return Rect2()
		var p := Persona3D.de(v.aspecto); var k: int = _libres.pop_back(); var eje := Node3D.new(); eje.position = Vector3((k % COLS + 0.5) * 2.0, -(k / COLS + 1) * 3.0 + 0.32, 0); eje.rotation.x = INCLINA; add_child(eje); eje.add_child(p); _sitios[v] = [k, p]
		p.rotation.y = atan2(Actor.DIR[v.mira].x, Actor.DIR[v.mira].y); if not v.tree_exited.is_connected(_suelta): v.tree_exited.connect(_suelta.bind(v), CONNECT_ONE_SHOT)
	var s: Array = _sitios[v]
	if not is_same((s[1] as Persona3D).viste, v.aspecto):      # se ha cambiado de ropa
		var n := Persona3D.de(v.aspecto); n.rotation = s[1].rotation; s[1].get_parent().add_child(n); s[1].queue_free(); s[1] = n
	var tumbado := v.accion.k() if v.accion and v.accion.f.pose == "tumbado" else 0.0      # quien se acuesta se ve desde más arriba, a lo largo de la cama
	if tumbado > 0.0 or s[1].position.z != 0.0: s[1].get_parent().rotation.x = INCLINA + 1.05 * tumbado; s[1].position.z = -0.75 * tumbado
	(s[1] as Persona3D).sigue(v, d); return Rect2(s[0] % COLS * ANCHO, s[0] / COLS * ALTO, ANCHO, ALTO)

func duerma(si: bool, gente := []) -> void:
	## Al despertar se retrata de una vez a quien está a la vista, aunque el tiempo esté parado.
	if si == duerme: return
	duerme = si; render_target_update_mode = SubViewport.UPDATE_DISABLED if si else SubViewport.UPDATE_ALWAYS
	if si: for v in _sitios.keys(): _borra(v, true)
	else: for v: Actor in gente: v._foto()

func _borra(v: Variant, ya := false) -> void:
	_libres.append(_sitios[v][0]); var eje: Node = _sitios[v][1].get_parent(); _sitios.erase(v)
	if ya: eje.free()      # al momento: en la gráfica solo caben 256 personas entre las dos vistas
	else: eje.queue_free()

func _suelta(v: Actor) -> void:
	if not _sitios.has(v): return
	_borra(v)
