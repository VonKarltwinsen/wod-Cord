class_name Persona3D
extends MeshInstance3D
## Una persona con volumen: malla y huesos de tools/gente3d.py, colores de su ficha. Mover a alguien es cambiar cuatro números.
static var _hechas := {}          # cuerpo -> {malla, dibujo, huesos, anim}
static var _mats := {}            # cuerpo y colores -> material compartido
const POR_SEGUNDO := {"quieto": 5.0, "hablar": 9.0}      # los demás, captados, van a 30
var gesto := "quieto"
var t := 0.0                      # en fotogramas
var bucle := true
var sin_cabeza := false
var _anim: Dictionary
var _antes := 0.0
var _mezcla := 0.0

static func _cuerpo(id: String) -> Dictionary:
	if _hechas.has(id): return _hechas[id]
	var f: Dictionary = Catalogo.leer_json("res://art/gente3d/%s.json" % id); var a := []; a.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedFloat32Array()
	for i in f.w.size():
		v.append(Vector3(f.v[i * 3], f.v[i * 3 + 1], f.v[i * 3 + 2])); n.append(Vector3(f.n[i * 3], f.n[i * 3 + 1], f.n[i * 3 + 2])); u.append(Vector2(f.uv[i * 2], f.uv[i * 2 + 1])); w.append_array([f.h[i * 2], f.h[i * 2 + 1], f.w[i], 0.0])
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_CUSTOM0] = w; a[Mesh.ARRAY_INDEX] = PackedInt32Array(f.t)
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 2.5, 2.4))
	var b := Image.create_from_data(int(f.huesos) * 3, int(f.filas), false, Image.FORMAT_RGBAF, FileAccess.get_file_as_bytes("res://art/gente3d/%s.bin" % id))
	_hechas[id] = {"malla": m, "dibujo": load("res://art/gente3d/%s.png" % id), "huesos": ImageTexture.create_from_image(b), "anim": f.anim}
	return _hechas[id]

static func de(a: Dictionary) -> Persona3D:
	## De momento hay dos cuerpos; los colores salen de la ficha de cada uno.
	return Persona3D.new("ella" if a.pelo in ["largo", "mono", "coleta"] else "el", [a.piel, a.color_pelo, a.abrigo, a.camisa, a.get("pantalon", "#33384c"), "#221f28", "#cfc7ba"])

func sigue(v: Actor, d: float) -> void:
	## Hace lo que hace esa persona en el mundo: se gira poco a poco y da los pasos al ritmo de lo que avanza.
	var hacia := Vector2(Actor.DIR[v.mira])
	if v.moviendo and v != v.mapa.jugador: hacia = Vector2(v.destino - v.casilla) if v.destino != v.casilla else hacia
	rotation.y = lerp_angle(rotation.y, atan2(hacia.x, hacia.y), minf(1.0, d * 9.0))
	if v.moviendo and Tiempo.corre:
		haz("correr" if v._vel.length() > 95.0 else "andar"); _mezcla = maxf(0.0, _mezcla - d * 8.0)
		t = v._trecho / float(_anim[gesto][2]) * float(_anim[gesto][1]); _pon()
	else: haz("hablar" if v.quieto else "quieto"); avanza(d if Tiempo.corre or v.quieto else 0.0)

func _init(id: String, colores: Array) -> void:
	## colores: piel, pelo, abrigo, camisa, pantalón, zapato, claro.
	var c := _cuerpo(id); mesh = c.malla; _anim = c.anim; var k := id + str(colores)
	if not _mats.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://systems/vista3d/persona3d.gdshader"); var l := PackedVector3Array([Vector3.ONE])
		for q in colores: var h := Color(q); l.append(Vector3(h.r, h.g, h.b))
		m.set_shader_parameter("dibujo", c.dibujo); m.set_shader_parameter("huesos", c.huesos); m.set_shader_parameter("tinte", l); _mats[k] = m
	material_override = _mats[k]; _pon()

func haz(g: String, en_bucle := true) -> void:
	if g == gesto and bucle: return
	_antes = _fila(0); _mezcla = 1.0; gesto = g; t = 0.0; bucle = en_bucle

func _fila(mas: int) -> float:
	var a: Array = _anim[gesto]; var i := int(t) + mas; return float(a[0]) + float(i % int(a[1]) if bucle else mini(i, int(a[1]) - 1))

func avanza(d: float, ritmo := 1.0) -> void:
	t += d * POR_SEGUNDO.get(gesto, 30.0) * ritmo; _mezcla = maxf(0.0, _mezcla - d * 8.0)
	if not bucle and t >= _anim[gesto][1] - 1 and gesto not in ["caida"]: haz("quieto" if gesto in ["levanta", "salto"] else "guardia")
	_pon()

func _pon() -> void:
	set_instance_shader_parameter("cuadro", Vector4(_fila(0), _fila(1), t - floorf(t), _mezcla)); set_instance_shader_parameter("antes", Vector2(_antes, 1.0 if sin_cabeza else 0.0))
