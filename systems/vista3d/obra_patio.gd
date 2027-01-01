class_name ObraPatio
## Lo de fuera de la mancomunidad en 3D: el pórtico de las verjas, los bancos de hierro, los juegos y los árboles del patio.
## Cada pieza se levanta mirando al sur y se gira según «mira». «x, y» es su casilla de abajo a la izquierda, como en la vista desde arriba.
const HIERRO := Color("#26282f"); const HIERRO2 := Color("#454954"); const ALBERO := Color("#cdb48a"); const MARRON := Color("#4a2f26"); const BLANCO := Color("#e9e6dc")
const LUCES := ["farol_luz", "globo_luz"]      # lo que solo está de noche: el cristal encendido, con luz propia
const PORTICO := 16.9                 # hasta el tejado: cinco plantas y el bajo

static func _p(k: Constructor3D, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, c: Color) -> void: k.prisma(Vector3(x0, y0, z0), Vector3(x1, y1, z1), c)

static func pon(k: Constructor3D, o: Dictionary) -> bool:
	## Devuelve false si no es cosa suya.
	var desde := k._v.size(); var x: float = o.x; var z: float = o.y
	match o.t:
		"verja": _verja(k, x, z + 0.5)
		"pergola":                                     # las vigas del pórtico; las de los extremos, también a media altura
			for h: float in ([3.45, 8.4, 12.6, PORTICO - 0.6] if o.get("extremo", false) else [PORTICO - 0.6]): _p(k, x, h, z + 0.2, x + 9, h + 0.55, z + 0.8, ALBERO.lightened(0.06))
		"pilar":
			_p(k, x + 0.08, 0, z + 0.08, x + 0.92, PORTICO, z + 0.92, ALBERO); _p(k, x + 0.05, 0, z + 0.05, x + 0.95, 0.35, z + 0.95, ALBERO.darkened(0.25))
		"banco_hierro", "banco_hierro_norte", "banco_hierro_lado": _banco(k); _gira(k, desde, o, 2.0)
		"papelera_poste": _p(k, x + 0.46, 0, z + 0.46, x + 0.54, 0.75, z + 0.54, HIERRO); k.tapa(Vector3(x + 0.5, 1.3, z + 0.5), 0.26, 0.62, HIERRO); k.tapa(Vector3(x + 0.5, 1.31, z + 0.5), 0.2, 0.02, Color("#08080a"))
		"farola_antigua": _farola(k, x + 0.5, z + 0.5)
		"globo_pared": _globo(k); _gira(k, desde, o, 1.0)
		"farol_luz": _farol(k, Vector3(x + 0.5, 3.17, z + 0.5), Color(1.0, 0.88, 0.6, 0.0), 1.04)
		"globo_luz": k.bola(Vector3(0.5, 2.75, 0.38), 0.22, Color(1.0, 0.94, 0.76, 0.0), Constructor3D.LISO, 5, 8); _gira(k, desde, o, 1.0)
		"puerta_piscina":                              # en el lado oeste de la valla
			for a: float in [z - 1.92, z + 0.84]: _p(k, x + 0.42, 0, a, x + 0.58, 1.3, a + 0.1, HIERRO)
			for h: float in [0.12, 1.16]: _p(k, x + 0.46, h, z - 1.9, x + 0.54, h + 0.07, z + 0.9, HIERRO2)
			for i in 17: var a := z - 1.75 + i * 0.16; _p(k, x + 0.48, 0.15, a, x + 0.52, 1.2, a + 0.035, HIERRO)
			_p(k, x + 0.4, 0.6, z - 0.75, x + 0.44, 1.0, z - 0.35, BLANCO); _p(k, x + 0.385, 0.72, z - 0.65, x + 0.4, 0.88, z - 0.45, Color("#b8302f"))
		"pergola_curva": _pergola(k, x + 3, z)
		"torre_juegos": _torre(k, x, z)
		"balancin":
			_p(k, x + 0.82, 0, z + 0.4, x + 1.02, 0.45, z + 0.6, Color("#8d9196")); k.viga(Vector3(x + 0.05, 0.62, z + 0.5), Vector3(x + 1.8, 0.5, z + 0.5), 0.07, Color("#d9a83a"), 0.3)
			for a: float in [0.35, 1.45]: _p(k, x + a, 0.6, z + 0.47, x + a + 0.05, 0.95, z + 0.53, Color("#b8302f")); _p(k, x + a - 0.03, 0.9, z + 0.3, x + a + 0.08, 0.95, z + 0.7, Color("#b8302f"))
		"tobogan":
			for a: float in [z + 0.12, z + 0.82]: _p(k, x + 0.2, 0, a, x + 0.28, 2.1, a + 0.07, Color("#2f6fb5")); _p(k, x + 0.85, 0, a, x + 0.93, 2.1, a + 0.07, Color("#2f6fb5")); k.viga(Vector3(x + 0.85, 1.55, a + 0.03), Vector3(x + 2.9, 0.4, a + 0.03), 0.28, Color("#f08a45"))
			for i in 5: _p(k, x + 0.2, 0.28 + i * 0.27, z + 0.15, x + 0.28, 0.34 + i * 0.27, z + 0.86, Color("#6aa0d8"))
			_p(k, x + 0.2, 1.4, z + 0.12, x + 0.92, 1.47, z + 0.89, Color("#2f6fb5")); k.viga(Vector3(x + 0.88, 1.42, z + 0.5), Vector3(x + 2.95, 0.24, z + 0.5), 0.05, Color("#e0702c"), 0.68)
		"podado": _podado(k, Vector3(x + 0.5, 0, z + 0.5))
		"arbol_oscuro":
			var az := absi(hash([x, z])); var p := Vector3(x + 0.5, 0, z + 0.5); _p(k, p.x - 0.13, 0, p.z - 0.13, p.x + 0.13, 2.6, p.z + 0.13, Color("#4a382c"))
			for i in 7: var a := i * TAU / 6 + az % 6; var r := 0.0 if i == 6 else 0.75; k.bola(p + Vector3(cos(a) * r, 3.0 + 0.35 * (i % 3) + (1.0 if i == 6 else 0.0), sin(a) * r), 1.0 - 0.06 * (i % 3), Color("#284a33").lightened(0.03 * (i % 3)), Constructor3D.HOJAS, 5, 9)
		"arbusto_bola": k.bola(Vector3(x + 0.5, 0.95 + o.get("alza", 0.0), z + 0.5), 0.92, Color("#27472f"), Constructor3D.HOJAS, 6, 10)
		"fuente_patio": _fuente(k, Vector3(x + 2, 0, z - 0.5))
		_: return false
	return true

static func _gira(k: Constructor3D, desde: int, o: Dictionary, largo: float) -> void:
	## De «pieza de u 0..largo, mirando al sur desde su borde norte» a su sitio.
	var x: float = o.x; var y: float = o.y; var t := Transform3D(Basis.IDENTITY, Vector3(x, 0, y))
	match str(o.get("mira", "sur")):
		"norte": t = Transform3D(Basis(Vector3.UP, PI), Vector3(x + largo, 0, y + 1))
		"este": t = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 0, y + 1))
		"oeste": t = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(x + 1, 0, y + 1 - largo))
	for i in range(desde, k._v.size()): k._v[i] = t * k._v[i]; k._n[i] = t.basis * k._n[i]

static func _barrotes(k: Constructor3D, x0: float, x1: float, z: float, h: float) -> void:
	for y: float in [0.1, 1.45, h - 0.08]: _p(k, x0, y, z - 0.035, x1, y + 0.08, z + 0.035, MARRON.lightened(0.06))
	var n := roundi((x1 - x0) / 0.19); for i in n: var a := x0 + (i + 0.5) * (x1 - x0) / n; _p(k, a - 0.022, 0.1, z - 0.022, a + 0.022, h, z + 0.022, MARRON)

static func _verja(k: Constructor3D, x: float, z: float) -> void:
	for a: float in [x, x + 4.1, x + 8.35]: _p(k, a, 0, z - 0.32, a + 0.65, PORTICO, z + 0.32, ALBERO); _p(k, a - 0.02, 0, z - 0.34, a + 0.67, 0.4, z + 0.34, MARRON); _p(k, a - 0.02, 1.43, z - 0.34, a + 0.67, 1.56, z + 0.34, MARRON)
	_p(k, x, 3.4, z - 0.34, x + 9, 3.95, z + 0.34, ALBERO.lightened(0.06))
	_barrotes(k, x + 0.65, x + 4.1, z, 3.4); _barrotes(k, x + 4.75, x + 5.75, z, 3.4); _barrotes(k, x + 7.35, x + 8.35, z, 3.4)
	for a: float in [x + 5.75, x + 7.25]: _p(k, a, 0, z - 0.06, a + 0.1, 3.4, z + 0.06, MARRON)
	_barrotes(k, x + 5.85, x + 7.25, z, 2.55); _barrotes(k, x + 5.85, x + 7.25, z, 3.4); _p(k, x + 5.86, 1.1, z - 0.05, x + 6.06, 1.75, z + 0.05, MARRON); _p(k, x + 5.91, 1.35, z - 0.075, x + 6.01, 1.47, z + 0.075, Color("#b9bec1"))

static func _banco(k: Constructor3D) -> void:
	for i in 5: _p(k, 0.1, 0.52, 0.3 + i * 0.11, 1.75, 0.56, 0.38 + i * 0.11, HIERRO2)
	for i in 4: _p(k, 0.1, 0.68 + i * 0.12, 0.2 - i * 0.02, 1.75, 0.76 + i * 0.12, 0.24 - i * 0.02, HIERRO2)
	for a: float in [0.1, 1.68]:
		k.viga(Vector3(a + 0.03, 0.5, 0.28), Vector3(a + 0.03, 1.2, 0.14), 0.06, HIERRO); k.viga(Vector3(a + 0.03, 0, 0.2), Vector3(a + 0.03, 0.52, 0.36), 0.06, HIERRO); k.viga(Vector3(a + 0.03, 0, 0.88), Vector3(a + 0.03, 0.52, 0.72), 0.06, HIERRO)
		k.viga(Vector3(a + 0.03, 0.84, 0.2), Vector3(a + 0.03, 0.82, 0.82), 0.05, HIERRO); k.viga(Vector3(a + 0.03, 0.82, 0.82), Vector3(a + 0.03, 0.54, 0.76), 0.05, HIERRO)
	k.viga(Vector3(0.13, 0.25, 0.54), Vector3(1.71, 0.25, 0.54), 0.04, HIERRO)

static func _farola(k: Constructor3D, x: float, z: float) -> void:
	k.tapa(Vector3(x, 0.55, z), 0.2, 0.55, HIERRO); k.tapa(Vector3(x, 0.62, z), 0.13, 0.07, HIERRO2); k.tapa(Vector3(x, 3.1, z), 0.06, 2.5, HIERRO); k.tapa(Vector3(x, 1.5, z), 0.1, 0.08, HIERRO2); k.tapa(Vector3(x, 3.16, z), 0.15, 0.06, HIERRO)
	_farol(k, Vector3(x, 3.16, z), Color("#aeb9bd"), 1.0); k.tapa(Vector3(x, 4.03, z), 0.05, 0.16, HIERRO)

static func _farol(k: Constructor3D, q: Vector3, c: Color, g: float) -> void:
	## Cuatro cristales, más ancho por arriba, y su sombrerete.
	var s := Vector3(0, 0.52, 0)
	for i in 4:
		var a := i * PI / 2 + PI / 4; var e := a + PI / 2; var u := Vector3(cos(a), 0, sin(a)); var v := Vector3(cos(e), 0, sin(e))
		k._cuadro(q + s + u * 0.3 * g, q + s + v * 0.3 * g, q + v * 0.17 * g, q + u * 0.17 * g, Constructor3D.LISO, (u + v).normalized(), c)
		if c.a < 0.5: continue
		k.viga(q + u * 0.17, q + s + u * 0.3, 0.035, HIERRO)
		k._cuadro(q + s * 1.4, q + s * 1.4, q + s + v * 0.36, q + s + u * 0.36, Constructor3D.LISO, Vector3.UP, HIERRO2)

static func _globo(k: Constructor3D) -> void:
	var c := Vector3(0.5, 2.75, 0.38)
	_p(k, 0.45, 2.85, 0.0, 0.55, 3.15, 0.05, HIERRO); _p(k, 0.48, 3.08, 0.0, 0.52, 3.12, 0.4, HIERRO); _p(k, 0.48, 2.95, 0.36, 0.52, 3.12, 0.4, HIERRO)
	k.bola(c, 0.21, Color("#e4e2da"), Constructor3D.LISO, 5, 8); k.tapa(c + Vector3(0, 0.24, 0), 0.24, 0.1, Color("#2f6b4a"))

static func _pergola(k: Constructor3D, x: float, z: float) -> void:
	## Medio arco: banco de obra por fuera y costillas de hierro con la trepadora seca del invierno.
	var n := 9; var ant := Vector3.ZERO
	for i in n + 1:
		var a := PI * i / n; var d := Vector3(cos(a), 0, -sin(a)); var c := Vector3(x, 0, z + 0.6); var q := c + d * 2.7; var w := c + d * 1.9
		if i > 0:
			for t in [[0.0, 0.5, ALBERO], [0.5, 0.58, BLANCO]]:
				var b := PI * (i - 1) / n; var e := Vector3(cos(b), 0, -sin(b)); var r0 := 2.25; var r1 := 2.85; var y0 := Vector3(0, t[0], 0); var y1 := Vector3(0, t[1], 0)
				k._cuadro(c + e * r0 + y1, c + d * r0 + y1, c + d * r0 + y0, c + e * r0 + y0, Constructor3D.LISO, -d, (t[2] as Color) * 0.9); k._cuadro(c + d * r1 + y1, c + e * r1 + y1, c + e * r1 + y0, c + d * r1 + y0, Constructor3D.LISO, d, (t[2] as Color) * 0.8); k._cuadro(c + e * r1 + y1, c + d * r1 + y1, c + d * r0 + y1, c + e * r0 + y1, Constructor3D.LISO, Vector3.UP, t[2])
			k.viga(ant + Vector3(0, 2.6, 0), q + Vector3(0, 2.6, 0), 0.06, HIERRO)
		if i % 2 == 0 or i == n: k.viga(q, q + Vector3(0, 2.6, 0), 0.07, HIERRO); k.viga(q + Vector3(0, 2.6, 0), w + Vector3(0, 2.95, 0), 0.06, HIERRO)
		var az := RandomNumberGenerator.new(); az.seed = i * 7 + 3
		for _j in 5: var u := q.lerp(w, az.randf()) + Vector3(az.randf_range(-0.3, 0.3), 2.65 + az.randf() * 0.25, az.randf_range(-0.3, 0.3)); k.viga(u, u + Vector3(az.randf_range(-0.5, 0.5), az.randf_range(-0.35, 0.15), az.randf_range(-0.5, 0.5)), 0.035, Color("#6b5238"))
		ant = q

static func _torre(k: Constructor3D, x: float, z: float) -> void:
	var m := Color("#3b2420"); var rojo := Color("#a82a2c")
	for a: float in [x + 0.25, x + 1.5]: for b: float in [z - 0.75, z + 0.7]: _p(k, a, 0, b, a + 0.14, 3.1, b + 0.14, m); _p(k, a - 0.01, 0, b - 0.01, a + 0.15, 0.14, b + 0.15, rojo)
	_p(k, x + 0.25, 1.2, z - 0.75, x + 1.64, 1.28, z + 0.84, m.lightened(0.1)); _p(k, x + 0.1, 3.05, z - 0.9, x + 1.8, 3.16, z + 1.0, m); _p(k, x + 0.39, 1.28, z - 0.72, x + 1.5, 2.3, z - 0.66, rojo); _p(k, x + 0.39, 0.3, z + 0.76, x + 1.5, 2.2, z + 0.8, rojo)
	for b: float in [z - 0.75, z + 0.7]: _p(k, x + 3.6, 0, b, x + 3.74, 2.5, b + 0.14, m); _p(k, x + 3.59, 0, b - 0.01, x + 3.75, 0.14, b + 0.15, rojo); _p(k, x + 1.6, 2.4, b + 0.03, x + 3.74, 2.5, b + 0.11, m)
	for i in 6: _p(k, x + 1.9 + i * 0.3, 2.42, z - 0.7, x + 1.95 + i * 0.3, 2.47, z + 0.75, Color("#c9a53a"))
	for i in 7: _p(k, x + 3.64, 0.3 + i * 0.31, z - 0.65, x + 3.7, 0.35 + i * 0.31, z + 0.72, Color("#c9a53a"))
	_p(k, x + 1.6, 1.35, z + 0.0, x + 3.65, 1.41, z + 0.06, Color("#2f66b5")); _p(k, x + 2.58, 0.7, z + 0.01, x + 2.62, 2.45, z + 0.05, Color("#c9b98f")); _p(k, x + 2.53, 0.62, z - 0.04, x + 2.67, 0.72, z + 0.1, rojo)

static func _podado(k: Constructor3D, p: Vector3) -> void:
	var c := Color("#7a6a58"); var az := RandomNumberGenerator.new(); az.seed = hash(p); k.tapa(p + Vector3(0, 1.5, 0), 0.22, 1.5, c)
	for i in 6:
		var a := i * TAU / 6 + az.randf() * 0.5; var q := p + Vector3(cos(a) * 0.75, 2.1 + az.randf() * 0.5, sin(a) * 0.75); k.viga(p + Vector3(0, 1.4, 0), q, 0.17, c); k.bola(q, 0.19, c.darkened(0.15), Constructor3D.LISO, 4, 6)
		for j in 4: var b := az.randf() * TAU; k.viga(q, q + Vector3(cos(b) * 0.25, 0.35 + az.randf() * 0.3, sin(b) * 0.25), 0.03, c.darkened(0.3))

static func _fuente(k: Constructor3D, p: Vector3) -> void:
	## Ochavada, baja y blanca, con su taza en medio.
	var n := 8; var agua := Color("#3f8a92")
	for i in n:
		var a := i * TAU / n + PI / 8; var b := a + TAU / n; var u := Vector3(cos(a), 0, sin(a)); var v := Vector3(cos(b), 0, sin(b)); var h := Vector3(0, 0.62, 0); var s := 0.86 + 0.14 * absf(sin((a + b) / 2))
		k._cuadro(p + u * 1.95 + h, p + v * 1.95 + h, p + v * 1.95, p + u * 1.95, Constructor3D.LISO, (u + v).normalized(), ALBERO * s); k._cuadro(p + u * 1.6 + h, p + v * 1.6 + h, p + v * 2.02 + h, p + u * 2.02 + h, Constructor3D.LISO, Vector3.UP, BLANCO)
		k._cuadro(p + u * 1.6 + h, p + v * 1.6 + h, p + v * 1.6 + h * 0.6, p + u * 1.6 + h * 0.6, Constructor3D.LISO, -(u + v).normalized(), BLANCO * 0.8); k._cuadro(p + h * 0.7, p + h * 0.7, p + v * 1.6 + h * 0.7, p + u * 1.6 + h * 0.7, Constructor3D.LISO, Vector3.UP, agua)
	k.tapa(p + Vector3(0, 1.35, 0), 0.17, 1.35, BLANCO); k.tapa(p + Vector3(0, 1.45, 0), 0.62, 0.13, BLANCO); k.tapa(p + Vector3(0, 1.455, 0), 0.5, 0.01, agua)
