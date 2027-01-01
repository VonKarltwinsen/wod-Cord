class_name Persona3D
extends MeshInstance3D
## Una persona con volumen: malla y huesos de tools/gente3d.py, colores de su ficha. Mover a alguien es cambiar cuatro números.
static var _hechas := {}          # cuerpo -> {piezas sueltas, dibujo, huesos, anim}
static var _mallas := {}          # cuerpo y piezas -> WeakRef a la malla: se borra sola cuando nadie la lleva
static var _mats := {}            # cuerpo y colores -> WeakRef al material
const CARAS := 5                  # las de CARAS en tools/gente3d.py
const POR_SEGUNDO := {"quieto": 10.0, "hablar": 20.0, "discutir": 20.0, "telefono": 15.0, "esperar": 10.0}      # los demás van a 30
var viste := {}                   # el aspecto del que salió: si cambia, hay que hacerla otra vez
var gesto := "quieto"
var t := 0.0                      # en fotogramas
var bucle := true
var sin_cabeza := false
var talla := 1.0
var grosor := 0.0                 # de -0.02 a 0.05: lo que abulta de más el cuerpo
var _anim: Dictionary
var _antes := 0.0
var _mezcla := 0.0

static func _cuerpo(id: String) -> Dictionary:
	if _hechas.has(id): return _hechas[id]
	var f: Dictionary = Catalogo.leer_json("res://art/gente3d/%s.json" % id); var a := []; a.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedFloat32Array()
	for i in f.w.size():
		v.append(Vector3(f.v[i * 3], f.v[i * 3 + 1], f.v[i * 3 + 2])); n.append(Vector3(f.n[i * 3], f.n[i * 3 + 1], f.n[i * 3 + 2])); u.append(Vector2(f.uv[i * 2], f.uv[i * 2 + 1])); w.append_array([f.h[i * 2], f.h[i * 2 + 1], f.w[i], 0.0])
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_CUSTOM0] = w; a[Mesh.ARRAY_INDEX] = PackedInt32Array(f.t)
	var b := Image.create_from_data(int(f.huesos) * 3, int(f.filas), false, Image.FORMAT_RGBAF, FileAccess.get_file_as_bytes("res://art/gente3d/%s.bin" % id))
	_hechas[id] = {"datos": a, "piezas": f.piezas, "dibujo": load("res://art/gente3d/%s.png" % id), "huesos": ImageTexture.create_from_image(b), "anim": f.anim}
	return _hechas[id]

static func entero(a: Dictionary) -> Dictionary:
	## El aspecto de una ficha con todo lo que le falte puesto: las de antes solo traían peinado y colores.
	var r := {"cuerpo": "f" if a.get("pelo", "corto") in ["largo", "media", "mono", "coleta"] else "m", "cara": 0, "pelo": "corto", "torso": "abrigo", "piernas": "pantalon", "pies": "zapatos", "extras": [], "talla": 1.0, "grosor": 0.0,
		"piel": "#dfb096", "color_pelo": "#2b2024", "abrigo": "#3a3444", "camisa": "#8a1c2a", "pantalon": "#33384c", "zapatos": "#221f28", "claro": "#cfc7ba", "otro": "#6a3a3a"}
	r.merge(a, true)
	for k in ["col_gorro", "col_bufanda", "col_mochila", "col_bolso"]: if not r.has(k): r[k] = r.otro
	return r

static func de(aspecto: Dictionary) -> Persona3D:
	var a := entero(aspecto)
	if "gorro" in a.extras: a.pelo = {"cresta": "rapado", "mono": "rapado", "rizado": "corto"}.get(a.pelo, a.pelo)      # lo que no cabe debajo
	if a.torso == "abrigo" and a.piernas == "falda": a.piernas = "medias"                                            # el abrigo la tapa
	var q := PackedStringArray(["cara_%d" % (int(a.cara) % CARAS), "pelo_" + str(a.pelo), "torso_" + str(a.torso), "piernas_" + str(a.piernas), "pies_" + str(a.pies)])
	for x in a.extras: q.append("extra_" + str(x))
	var p := Persona3D.new("ella" if a.cuerpo == "f" else "el", q, [a.piel, a.color_pelo, a.abrigo, a.camisa, a.pantalon, a.zapatos, a.claro, a.col_gorro, a.col_bufanda, a.col_mochila, a.col_bolso]); p.viste = aspecto; p.talla = float(a.talla); p.scale = Vector3.ONE * p.talla; p.grosor = float(a.grosor); p._pon(); return p

static func _junta(id: String, piezas: PackedStringArray) -> ArrayMesh:
	## Una sola malla con las piezas que lleva puestas. Dos personas con lo mismo la comparten.
	var k := id + ",".join(piezas); var ya: ArrayMesh = (_mallas[k] as WeakRef).get_ref() if _mallas.has(k) else null
	if ya: return ya
	var c := _cuerpo(id); var o: Array = c.datos; var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedFloat32Array(); var t := PackedInt32Array()
	for q in piezas:
		if not c.piezas.has(q): push_warning("Persona sin pieza: " + q); continue
		var z: Array = c.piezas[q]; var i: int = z[0]; var j: int = z[1]; var mas := v.size() - i
		v.append_array(o[Mesh.ARRAY_VERTEX].slice(i, j)); n.append_array(o[Mesh.ARRAY_NORMAL].slice(i, j)); u.append_array(o[Mesh.ARRAY_TEX_UV].slice(i, j)); w.append_array(o[Mesh.ARRAY_CUSTOM0].slice(i * 4, j * 4))
		for x in range(int(z[2]), int(z[3])): t.append(o[Mesh.ARRAY_INDEX][x] + mas)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_CUSTOM0] = w; a[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 2.5, 2.4))
	_guarda(_mallas, k, m); return m

static func _guarda(donde: Dictionary, k: String, r: RefCounted) -> void:
	if donde.size() >= 600:       # solo quedan apuntes de gente que ya no está
		for x in donde.keys(): if (donde[x] as WeakRef).get_ref() == null: donde.erase(x)
	donde[k] = weakref(r)

func sigue(v: Actor, d: float) -> void:
	## Hace lo que hace esa persona en el mundo: se gira poco a poco y da los pasos al ritmo de lo que avanza.
	var hacia := Vector2(Actor.DIR[v.mira])
	if v.caido: haz("caida", false); rotation.y = atan2(hacia.x, hacia.y); t = minf(v.t_caida * 30.0, float(_anim.caida[1]) - 1.0); _mezcla = maxf(0.0, _mezcla - d * 8.0) if v.t_caida < 1.0 else 0.0; _pon(); return
	if v.moviendo and v != v.mapa.jugador: hacia = Vector2(v.destino - v.casilla) if v.destino != v.casilla else hacia
	elif v.quieto and v.mapa.jugador: hacia = v.mapa.jugador.pies() - v.pies()      # a quien le habla, lo mira
	rotation.y = lerp_angle(rotation.y, atan2(hacia.x, hacia.y), minf(1.0, d * 9.0))
	var e := v.esfuerzo
	if e and (e.en_aire or e.aterriza > 0.0):
		if v._vel.length() > 60.0: haz("correr"); t = 4.0                       # en carrera, la zancada se queda abierta en el aire
		else: haz("salto"); t = lerpf(15.0, 27.0, e.por_donde_va()) if e.en_aire else lerpf(41.0, 27.0, e.aterriza / 0.22)
		_mezcla = maxf(0.0, _mezcla - d * 14.0); _pon(); return
	if v.moviendo and Tiempo.corre:
		var r := v._vel.length(); haz("correr" if r > (100.0 if gesto == "correr" else 108.0) else "trote" if r > (74.0 if gesto == "trote" else 80.0) else "andar"); _mezcla = maxf(0.0, _mezcla - d * 8.0)
		t = v._trecho / talla / float(_anim[gesto][2]) * float(_anim[gesto][1]); _pon()
	else: haz("hablar" if v.quieto and fmod(Time.get_ticks_msec() / 1000.0, 7.0) < 3.7 else "quieto"); avanza(d if Tiempo.corre or v.quieto else 0.0)

func _init(id: String, piezas: PackedStringArray, colores: Array) -> void:
	## colores: piel, pelo, abrigo, camisa, pantalón, zapato, claro, gorro, bufanda, mochila, bolso.
	var c := _cuerpo(id); mesh = _junta(id, piezas); _anim = c.anim; var k := id + str(colores); var m: ShaderMaterial = (_mats[k] as WeakRef).get_ref() if _mats.has(k) else null
	if m == null:
		m = ShaderMaterial.new(); m.shader = load("res://systems/vista3d/persona3d.gdshader"); var l := PackedVector3Array([Vector3.ONE])
		for q in colores: var h := Color(q); l.append(Vector3(h.r, h.g, h.b))
		while l.size() < 12: l.append(Vector3(0.4, 0.3, 0.3))
		m.set_shader_parameter("dibujo", c.dibujo); m.set_shader_parameter("huesos", c.huesos); m.set_shader_parameter("tinte", l); _guarda(_mats, k, m)
	material_override = m; _pon()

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
	set_instance_shader_parameter("cuadro", Vector4(_fila(0), _fila(1), t - floorf(t), _mezcla)); set_instance_shader_parameter("antes", Vector3(_antes, 1.0 if sin_cabeza else 0.0, grosor))
