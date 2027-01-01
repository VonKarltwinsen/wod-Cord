class_name Retrato
extends TextureRect
## Alguien de cuerpo entero en un menú: la misma persona 3D que se ve por la calle, en su propia ventanita.
const BORDE := preload("res://systems/mapas/contorno.gdshader")
var _v := SubViewport.new()
var _eje := Node3D.new()
var _p: Persona3D
var _puesto := ""
var mira := 0.35                  # hacia dónde mira si no da vueltas
var _ac: Gestos.Accion
var gira := 0.0                   # vueltas por segundo

static func pon(padre: Node, aspecto: Dictionary, sitio: Rect2, alto := 2.15, gesto := "quieto") -> Retrato:
	## alto: metros y pico que caben de arriba abajo, contando desde los pies.
	var r := Retrato.new(); r.position = sitio.position; r.size = sitio.size; r._v.size = Vector2i(sitio.size); r.mouse_filter = MOUSE_FILTER_IGNORE
	r._v.own_world_3d = true; r._v.transparent_bg = true; r._v.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = alto; c.position = Vector3(0, alto / 2.0 - 0.07, 10); c.far = 20.0; r._v.add_child(c)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); r._v.add_child(e)
	r._v.add_child(r._eje); r.add_child(r._v); r.texture = r._v.get_texture(); r.texture_filter = TEXTURE_FILTER_NEAREST; var m := ShaderMaterial.new(); m.shader = BORDE; r.material = m
	padre.add_child(r); r.viste(aspecto, gesto); return r

func solo_cara() -> void:
	(_v.get_child(0) as Camera3D).position.y = 1.72 * _p.talla

func viste(aspecto: Dictionary, gesto := "quieto") -> void:
	var k := str(aspecto)
	if k == _puesto: return
	_puesto = k
	if _p: _p.free()
	_ac = null
	_p = Persona3D.de(aspecto); _p.haz(gesto); _p._mezcla = 0.0; _eje.add_child(_p)

func _process(d: float) -> void:
	if not is_visible_in_tree(): return
	_eje.rotation.y = fposmod(_eje.rotation.y + gira * TAU * d, TAU) if gira else mira
	if _ac: _ac.avanza(d); _p.acciona(null if _ac.acaba else _ac, d); _ac = null if _ac.acaba else _ac
	else: _p.avanza(d)

func hace(id: String, alto := 1.2, cosa := {}) -> void:
	## Un gesto en el retrato: coger, ponerse algo, beber…
	_ac = Gestos.accion(id, {}, alto); if _ac and cosa: _ac.cosa = cosa
