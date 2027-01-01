class_name Cosa3D
## Las cosas con cuerpo: su dibujo de 12x12 con grueso. Tumbadas en el suelo o empuñadas.
const MIDE := [0.10, 0.17, 0.30, 0.50, 0.85]      # casillas de largo según el tamaño de la ficha, si no trae «mide»
static var _mallas := {}
static var _mat: ShaderMaterial

const EN_PUNYO := Vector3(0, -0.085, 0.02)

static func _forma(f: Dictionary, col: Color) -> ArrayMesh:
	## Lo que se empuña de verdad, hecho a medida: un palo o una hoja con su mango. «largo» y «grueso», en casillas.
	var v := PackedVector3Array(); var n := PackedVector3Array(); var co := PackedColorArray(); var l: float = f.largo; var g: float = f.get("grueso", 0.035)
	var caja := func(a: Vector3, b: Vector3, c: Color, punta: float) -> void:
		var q := [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z)]; var m := (a + b) / 2; var w := q.map(func(p: Vector3) -> Vector3: return Vector3(lerpf(m.x, p.x, punta), lerpf(b.y, p.y, punta), b.z))
		for k in 4: var z := (k + 1) % 4; var no: Vector3 = (q[z] - q[k]).cross(Vector3.BACK).normalized(); v.append_array([q[k], q[z], w[z], q[k], w[z], w[k]]); for _i in 6: n.append(no); co.append(c)
		for cara in [q, w]: v.append_array([cara[0], cara[1], cara[2], cara[0], cara[2], cara[3]]); for _i in 6: n.append(Vector3.BACK); co.append(c)
	if f.forma == "palo": caja.call(Vector3(-g, -g, -0.12), Vector3(g, g, l - 0.12), col, 0.85); caja.call(Vector3(-g * 1.2, -g * 1.2, -0.12), Vector3(g * 1.2, g * 1.2, 0.06), col * 0.7, 1.0)
	else: caja.call(Vector3(-g * 0.8, -g, -0.07), Vector3(g * 0.8, g, 0.09), Color(f.get("mango_col", "#3a2a22")), 1.0); caja.call(Vector3(-g * 0.22, -g, 0.09), Vector3(g * 0.22, g, l), Color("#b9c0ca"), 0.25)
	var t := Transform3D(Basis(Vector3.RIGHT, 1.75 if f.forma == "hoja" else 1.0), EN_PUNYO)
	for i in v.size(): v[i] = t * v[i]; n[i] = (t.basis * n[i]).normalized(); co[i].a = 1.0
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = co; var m2 := ArrayMesh.new(); m2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m2

static func material() -> ShaderMaterial:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.shader = preload("res://systems/objetos/en_mano.gdshader")
	return _mat

static func malla(c: Dictionary, en_mano := false) -> ArrayMesh:
	var k := "%s%s%s" % [c.o, Equipo.color(c), en_mano]
	if not _mallas.has(k):
		if _mallas.size() > 300: _mallas.clear()
		_mallas[k] = _levanta(c, en_mano)
	return _mallas[k]

static func _levanta(c: Dictionary, en_mano: bool) -> ArrayMesh:
	if en_mano and Equipo.clase(c).has("forma"): return _forma(Equipo.clase(c), Color(Equipo.color(c)))
	var f := Equipo.clase(c); var im: Image = Inventario.imagen(c.o); var tinte := Inventario.tinte(c); var v := PackedVector3Array(); var n := PackedVector3Array(); var co := PackedColorArray(); var u := PackedVector2Array()
	var s: float = float(f.get("mide", 0.75 if f.clase == "ropa" and int(f.tam) == 3 else MIDE[int(f.tam)])) / 12.0; var h: float = float(f.get("grueso", clampf(s * 2.0, 0.015, 0.12)))
	var hay := func(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < 12 and y < 12 and im.get_pixel(x, y).a > 0.5
	var cara := func(a: Vector3, b: Vector3, d: Vector3, e: Vector3, no: Vector3, q: Color) -> void: q.a = 1.0; v.append_array([a, b, d, a, d, e]); for _i in 6: n.append(no); co.append(q); u.append(Vector2(-1, -1))
	for y in 12:
		var x := 0
		while x < 12:
			if not hay.call(x, y): x += 1; continue
			var p := im.get_pixel(x, y); var e := x + 1
			while e < 12 and hay.call(e, y) and im.get_pixel(e, y) == p: e += 1
			var q := p * tinte; var a := Vector3((x - 6) * s, h, (y - 6) * s); var b := Vector3((e - 6) * s, h, (y - 5) * s); var bajo := Vector3(0, h, 0)
			cara.call(a, Vector3(b.x, h, a.z), b, Vector3(a.x, h, b.z), Vector3.UP, q)
			if en_mano: cara.call(Vector3(a.x, 0, b.z), b - bajo, Vector3(b.x, 0, a.z), a - bajo, Vector3.DOWN, q * 0.9)
			for k in range(x, e):
				var w := (k - 6) * s
				if not hay.call(k, y + 1): cara.call(Vector3(w, h, b.z), Vector3(w + s, h, b.z), Vector3(w + s, 0, b.z), Vector3(w, 0, b.z), Vector3.BACK, q * 0.8)
				if not hay.call(k, y - 1): cara.call(Vector3(w + s, h, a.z), Vector3(w, h, a.z), Vector3(w, 0, a.z), Vector3(w + s, 0, a.z), Vector3.FORWARD, q * 0.7)
			if not hay.call(x - 1, y): cara.call(a, Vector3(a.x, h, b.z), Vector3(a.x, 0, b.z), a - bajo, Vector3.LEFT, q * 0.75)
			if not hay.call(e, y): cara.call(b, Vector3(b.x, h, a.z), Vector3(b.x, 0, a.z), b - bajo, Vector3.RIGHT, q * 0.75)
			x = e
	if en_mano:
		# el mango, en el puño, y lo demás, hacia delante (z) de la mano
		var g: Array = f.get("mango", [6, 10, 90]); var o := Vector3((float(g[0]) - 5.5) * s, h / 2.0, (float(g[1]) - 5.5) * s); var t := Transform3D(Basis(Vector3.UP, -PI / 2 - deg_to_rad(float(g[2]))), Vector3.ZERO)
		t = Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.BACK, PI / 2), EN_PUNYO) * t
		for i in v.size(): v[i] = t * (v[i] - o); n[i] = t.basis * n[i]
	var l := []; l.resize(Mesh.ARRAY_MAX); l[Mesh.ARRAY_VERTEX] = v; l[Mesh.ARRAY_NORMAL] = n; l[Mesh.ARRAY_COLOR] = co; l[Mesh.ARRAY_TEX_UV] = u
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l); return m
