class_name Reflejo3D
extends Node3D
## Una superficie que devuelve la imagen: el espejo del portal y su suelo pulido.
## La cámara se pone al otro lado, a la misma distancia, y mira a través del marco: lo que queda detrás de la superficie ni se dibuja.
const CAPA := 1 << 18                 # lo que solo se ve reflejado: tu cabeza
const MIA := 1 << 17                  # tu cuerpo sin cabeza, que los espejos no enseñan
const CRISTAL := 1 << 19              # las propias superficies: no se reflejan unas a otras
var tam := Vector2.ONE
var _n := Vector3.UP                 # hacia dónde mira la superficie
var _ojo := Camera3D.new()
var _lienzo := SubViewport.new()
var _cristal := MeshInstance3D.new()
var _puntos: Array[Vector3] = []
var _borde: Shader = preload("res://systems/vista3d/reflejo3d.gdshader")

static func de(f: Dictionary) -> Reflejo3D:
	## Según la ficha del mapa: {"t": "suelo", "r": [x, y, ancho, fondo]} o {"t": hacia dónde mira, "x", "y": casilla de pared, "largo", "alto": [de, a], "borde"}.
	var n := Reflejo3D.new()
	if f.t == "suelo":
		n.tam = Vector2(f.r[2], f.r[3]); n.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(f.r[0] + n.tam.x / 2, 0.004, f.r[1] + n.tam.y / 2))      # así, la imagen de la cámara de abajo cae en su sitio sin darle la vuelta
	else:
		var b: float = f.get("borde", 0.0); var largo: float = f.get("largo", 1); n.tam = Vector2(largo - b * 2, f.alto[1] - f.alto[0]); var t := ObraPortal.base(f.x, f.y, f.t, largo)
		n._n = t.basis.z; n.transform = t * Transform3D(Basis.IDENTITY, Vector3(largo / 2, (f.alto[0] + f.alto[1]) / 2.0, 0.034))
	n._monta(f.t == "suelo"); return n

func _monta(suelo: bool) -> void:
	var q := QuadMesh.new(); q.size = tam; _cristal.mesh = q; _cristal.layers = CRISTAL; var m := ShaderMaterial.new(); m.shader = _borde; m.set_shader_parameter("suelo", 1.0 if suelo else 0.0); m.set_shader_parameter("tinte", Vector3(1, 1, 1) if suelo else Vector3(0.93, 0.97, 0.96)); _cristal.material_override = m; add_child(_cristal)
	_lienzo.size = Vector2i((tam * (56.0 if suelo else 200.0)).round()); _lienzo.render_target_update_mode = SubViewport.UPDATE_DISABLED; _lienzo.positional_shadow_atlas_size = 0; _lienzo.msaa_3d = Viewport.MSAA_DISABLED if suelo else Viewport.MSAA_2X; add_child(_lienzo); _ojo.keep_aspect = Camera3D.KEEP_HEIGHT; _lienzo.add_child(_ojo)
	_ojo.cull_mask = 0xFFFFF & ~CRISTAL & ~MIA; m.set_shader_parameter("vista", _lienzo.get_texture())
	for x: float in [-0.5, -0.17, 0.17, 0.5]: for y: float in [-0.5, -0.17, 0.17, 0.5]: _puntos.append(Vector3(x * tam.x, y * tam.y, 0))

func mira(de_: Camera3D) -> void:
	## En cada imagen. Si no se ve la superficie, no cuesta nada.
	var c := global_position; var d := (de_.global_position - c).dot(_n); var si := d > 0.03
	if si: si = _puntos.any(func(q: Vector3) -> bool: return de_.is_position_in_frustum(global_transform * q))
	_cristal.visible = si; _lienzo.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED
	if not si: return
	var e := de_.global_position - _n * d * 2.0; var y := global_basis.y; var x := y.cross(-_n); var rel := c - e
	_ojo.global_transform = Transform3D(Basis(x, y, -_n), e); _ojo.set_frustum(tam.y, Vector2(rel.dot(x), rel.dot(y)), d + 0.002, 60.0)
