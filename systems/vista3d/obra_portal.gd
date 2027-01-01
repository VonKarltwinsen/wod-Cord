class_name ObraPortal
## El portal de la mancomunidad en primera persona: mármol en placas, granito, puertas con sus barrotes, buzones, ascensor y escalera.
## Cada pieza se levanta mirando al sur (u a la derecha según se mira, y hacia arriba, f lo que sale de la pared) y luego se gira a su sitio.
## En el mapa: «x, y», la primera casilla de PARED que ocupa; «mira», hacia dónde da su cara; «largo», cuántas casillas.
const SUELO := 0.0
const ZOCALO := 0.27
const BAJO := 1.15                    # franja de granito a un metro
const ALTO := 2.42                    # y a dos metros diez
const GRANITO := Color("#979ba1"); const BLANCO := Color("#e9e6dd"); const CHOCO := Color("#4f3023"); const CHOCO2 := Color("#3a2118"); const LATON := Color("#d2a13c")
const MIEL := Color("#a05a2b"); const MIEL2 := Color("#7c411d"); const TEJA := Color("#bd6234"); const ACERO := Color("#b9bec1"); const HIERRO := Color("#22222a")
const PIEZAS := ["puerta_calle", "puerta_miel", "miel_lado", "tablon_laton", "papelera_negra", "buzones_lado", "armario_lado", "espejo_lado", "concha_lado", "ascensor_norte", "jardinera_arena", "escalera_portal", "planta_alta", "puerta_norte", "extintor_norte", "marco_granito", "ojo_buey", "hueco_escalera", "foco", "escalera_sube", "escalera_baja", "ascensor_limpio", "puerta_a", "puerta_b", "puerta_0", "puerta_1", "puerta_2", "puerta_3", "puerta_sellada"]

static func _tx(k: Constructor3D, n: String) -> Rect2: var r: Array = k.piezas[n]; return Rect2(r[0], r[1], r[2], r[3])
static func _p(k: Constructor3D, u0: float, y0: float, f0: float, u1: float, y1: float, f1: float, c: Color) -> void: k.prisma(Vector3(u0, y0, f0), Vector3(u1, y1, f1), c)
static func _q(k: Constructor3D, u0: float, y0: float, u1: float, y1: float, f: float, px: Rect2, c := Color.WHITE) -> void: k._cuadro(Vector3(u0, y1, f), Vector3(u1, y1, f), Vector3(u1, y0, f), Vector3(u0, y0, f), px, Vector3.BACK, c)
static func _luce(k: Constructor3D, desde: int) -> void: for i in range(desde, k._c.size()): k._c[i].a = 0.0      # con luz propia

static func base(x: float, y: float, mira: String, largo: float) -> Transform3D:
	## De «pieza que mira al sur» a su pared.
	match mira:
		"norte": return Transform3D(Basis(Vector3.UP, PI), Vector3(x + largo, 0, y))
		"este": return Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x + 1, 0, y + largo))
		"oeste": return Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(x, 0, y))
	return Transform3D(Basis.IDENTITY, Vector3(x, 0, y + 1))

static func _gira(k: Constructor3D, desde: int, t: Transform3D, mira: String) -> void:
	var g := 0.9 if mira in ["este", "oeste"] else 1.0
	for i in range(desde, k._v.size()):
		k._v[i] = t * k._v[i]; k._n[i] = t.basis * k._n[i]; var c := k._c[i]
		if c.a > 0.02: k._c[i] = Color(c.r * g, c.g * g, c.b * g, c.a)

static func pon(k: Constructor3D, o: Dictionary) -> bool:
	if not (k.d.ficha.has("obra") and o.t in PIEZAS): return false
	var desde := k._v.size(); var n := float(o.get("largo", 1)); var mira: String = o.get("mira", "sur")
	match o.t:
		"puerta_calle": _puerta(k, n, "calle", o)
		"puerta_norte": _puerta(k, n, "patio", o)
		"puerta_miel", "miel_lado": _madera(k, n)
		"tablon_laton": _tablon(k, n)
		"papelera_negra": _p(k, 0.55, 0, 0.05, 0.95, 0.86, 0.42, Color("#17171c")); _p(k, 0.52, 0.86, 0.02, 0.98, 0.9, 0.45, Color("#2b2c34")); _p(k, 0.6, 0.9, 0.1, 0.9, 0.905, 0.37, Color("#050507"))
		"buzones_lado": _buzones(k, n)
		"armario_lado": _armarios(k, n)
		"espejo_lado":
			for q in [[0.0, 0.1], [n - 0.1, n]]: _p(k, q[0], BAJO, 0.0, q[1], ALTO, 0.045, GRANITO)
			_q(k, 0.1, BAJO + 0.05, n - 0.1, ALTO - 0.05, 0.03, Constructor3D.LISO, Color("#8fa3a8"))
		"concha_lado": _concha(k, n, Luces.encendida(str(o.get("da", "bloque:escalera"))))
		"ascensor_norte", "ascensor_limpio": _ascensor(k, n)
		"puerta_a", "puerta_b", "puerta_0", "puerta_1", "puerta_2", "puerta_3", "puerta_sellada": _de_piso(k, o, 2.0)
		"jardinera_arena": _jardinera(k, n)
		"planta_alta": _planta(k)
		"extintor_norte": _extintor(k)
		"ojo_buey": _ojo(k)
		"escalera_portal": _escalera(k, o); return true
		"escalera_sube", "escalera_baja": _rellano(k, o); return true
		"hueco_escalera": _hueco(k, o); return true
		"marco_granito":
			var a := Vector2(o.x, o.y + 1 - int(o.fondo)); var b := Vector2(o.x + n, o.y + 1); var px := _tx(k, "tx_granito")
			for r in [[a.x + 0.25, a.y + 0.25, b.x - 0.25, a.y + 0.4], [a.x + 0.25, b.y - 0.4, b.x - 0.25, b.y - 0.25], [a.x + 0.25, a.y + 0.4, a.x + 0.4, b.y - 0.4], [b.x - 0.4, a.y + 0.4, b.x - 0.25, b.y - 0.4]]: _piso(k, r[0], r[1], r[2], r[3], 0.006, px)
			return true
		"foco": _foco(k, o); return true
	var en := Vector2(o.x, o.y)
	if o.get("pega", false): en -= Vector2(Constructor3D.DIRS[["norte", "este", "sur", "oeste"].find(mira)])      # de pie delante de la pared: «x, y» es su propia casilla
	_gira(k, desde, base(en.x, en.y, mira, n), mira); return true

static func _piso(k: Constructor3D, x0: float, z0: float, x1: float, z1: float, y: float, px: Rect2) -> void:
	## Suelo con el dibujo a 32 puntos por casilla, repetido sin que se note la junta.
	var l := px.size.x / 32.0; var x := x0
	while x < x1 - 0.001:
		var xs := minf((floorf(x / l + 0.0001) + 1.0) * l, x1); var z := z0
		while z < z1 - 0.001:
			var zs := minf((floorf(z / l + 0.0001) + 1.0) * l, z1); var r := Rect2(px.position + Vector2(fposmod(x, l), fposmod(z, l)) * 32.0, Vector2(xs - x, zs - z) * 32.0)
			k._cuadro(Vector3(x, y, z), Vector3(xs, y, z), Vector3(xs, y, zs), Vector3(x, y, zs), r, Vector3.UP); z = zs
		x = xs

static func obra(k: Constructor3D) -> void:
	## Suelo, paredes y techo de todo el mapa.
	var d := k.d; var te: float = k.techo; var suelo := _tx(k, "tx_suelo"); var gra := _tx(k, "tx_granito"); var liso: bool = d.ficha.obra == "escalera"
	for y in range(d.region.position.y, d.region.end.y): for x in range(d.region.position.x, d.region.end.x):
		var c := Vector2i(x, y)
		if not d.es_suelo(c): continue
		var l: Dictionary = d.ficha.leyenda[d.letra(c)]
		if not l.get("hueco", false): _piso(k, x, y, x + 1, y + 1, 0.0, suelo)
		if not l.get("sin_techo", false): k._cuadro(Vector3(x, te, y), Vector3(x + 1, te, y), Vector3(x + 1, te, y + 1), Vector3(x, te, y + 1), Constructor3D.PINTURA, Vector3.DOWN, BLANCO * 0.97)
		for i in 4:
			if d.es_suelo(c + Constructor3D.DIRS[i]): continue
			var mira: String = ["sur", "oeste", "norte", "este"][i]; var w: Vector2i = c + Constructor3D.DIRS[i]; var desde := k._v.size();
			var hondo := -float(l.get("hondo", 0.0)); var alto := te + float(l.get("sube", 0.0))
			if liso:
				_q(k, 0, hondo, 1, alto, 0.0, Constructor3D.PINTURA, BLANCO); if hondo == 0.0: _q(k, 0, 0, 1, 0.16, 0.02, Rect2(gra.position, Vector2(32, 5))); _p(k, 0, 0.16, 0, 1, 0.18, 0.02, GRANITO)
			else:
				var t := c.x if i % 2 == 0 else c.y; var media := Vector2(posmod(t if i in [0, 1] else -t - 1, 2) * 32, 0); var v2 := absi(hash([floori(t / 2.0), i, c.y if i % 2 == 0 else c.x])) % 3      # placas de dos casillas
				_q(k, 0, 0.2, 1, BAJO, 0.02, Rect2(_tx(k, "tx_marmol_bajo%d" % v2).position + media, Vector2(32, 40))); _q(k, 0, BAJO, 1, ALTO, 0.02, Rect2(_tx(k, "tx_marmol_alto%d" % ((v2 + 1) % 3)).position + media, Vector2(32, 40))); _q(k, 0, ALTO, 1, alto, 0.0, Constructor3D.PINTURA, BLANCO)
				for h: Array in [[0.0, ZOCALO, 0.035], [BAJO - 0.05, BAJO + 0.05, 0.03], [ALTO - 0.05, ALTO + 0.05, 0.03]]:
					_q(k, 0, h[0], 1, h[1], h[2], Rect2(gra.position + Vector2(0, h[1] * 4), Vector2(32, 4))); k._cuadro(Vector3(0, h[1], 0), Vector3(1, h[1], 0), Vector3(1, h[1], h[2]), Vector3(0, h[1], h[2]), Constructor3D.LISO, Vector3.UP, GRANITO * 1.1)
			_gira(k, desde, base(w.x, w.y, mira, 1), mira)
			if not liso: _esquinas(k, d, c, i)

static func _esquinas(k: Constructor3D, d: MapaDatos, c: Vector2i, i: int) -> void:
	## Canto vivo de las placas donde la pared dobla hacia fuera.
	for s in [1, 3]:
		var lado: Vector2i = Constructor3D.DIRS[(i + s) % 4]; var w: Vector2i = c + Constructor3D.DIRS[i]
		if not (d.es_suelo(c + lado) and d.es_suelo(w + lado)): continue
		var p := Vector2(c) + Vector2(0.5, 0.5) + (Vector2(Constructor3D.DIRS[i]) + Vector2(lado)) * 0.5
		k.prisma(Vector3(p.x - 0.03, 0, p.y - 0.03), Vector3(p.x + 0.03, ALTO + 0.05, p.y + 0.03), Color("#cbb283"))

# --- puertas ---
static func _puerta(k: Constructor3D, n: float, que: String, _o: Dictionary) -> void:
	## Dos hojas de hierro marrón con cristal y un montante encima. La de la calle, con barrotes en dos alturas; la del patio, con la mitad de abajo translúcida.
	## El latón de los casquillos solo está por fuera.
	var calle := que == "calle"; var w := 2.5 if calle else 1.72; var u := (n - w) / 2; var h := 2.5; var te: float = k.techo - 0.02 if calle else 3.02; var noche := Tiempo.es_de_noche(); var px := _tx(k, "tx_%s%d" % [que, int(noche)]); var m := 0.06
	var de := k._v.size(); _q(k, u, 0.05, u + w, te, 0.045, px, Color(0.95, 0.98, 1.04) if calle else Color(1.05, 1.0, 0.88)); _luce(k, de)
	if not calle: _p(k, u - 0.02, te, 0, u + w + 0.02, te + 0.05, 0.07, CHOCO2)
	for q in [[u - m, u], [u + w, u + w + m]]: _p(k, q[0], 0, 0, q[1], te, 0.1, CHOCO2)
	_p(k, u, 0.0, 0.0, u + w, 0.03, 0.14, GRANITO.darkened(0.1)); _p(k, u, h - 0.05, 0.03, u + w, h + 0.05, 0.1, CHOCO); _p(k, u, te - 0.06, 0.03, u + w, te, 0.1, CHOCO2)
	var corte := 0.5 if calle else 0.62
	for lado in 2:
		var a := u + (w * corte if lado else 0.0); var b := u + (w if lado else w * corte)
		for q in [[a, a + 0.07], [b - 0.07, b]]: _p(k, q[0], 0.03, 0.05, q[1], h - 0.04, 0.09, CHOCO)
		_p(k, a, 0.03, 0.05, b, 0.3, 0.09, CHOCO); _p(k, a, 1.1, 0.05, b, 1.3, 0.1, CHOCO); _p(k, a, h - 0.12, 0.05, b, h - 0.04, 0.09, CHOCO)
		if calle:
			for i in 6:
				var x := a + 0.07 + (i + 0.5) * (b - a - 0.14) / 6
				for t: Array in [[0.3, 1.1], [1.3, h - 0.12]]: _p(k, x - 0.013, t[0], 0.06, x + 0.013, t[1], 0.085, CHOCO2)
		else:
			var d2 := k._v.size(); _q(k, a + 0.07, 0.3, b - 0.07, 1.1, 0.055, Constructor3D.LISO, Color("#1b2536") if noche else Color("#f4f3ea")); _luce(k, d2)
	var c := u + w * corte
	_p(k, c - 0.012, 0.03, 0.05, c + 0.012, h - 0.05, 0.105, CHOCO2); _p(k, c - 0.1, 1.18, 0.1, c + 0.16, 1.21, 0.15, HIERRO); _p(k, c - 0.06, 1.16, 0.09, c - 0.02, 1.23, 0.12, ACERO)
	if calle: _p(k, u + w - 0.55, h + 0.05, 0.08, u + w - 0.1, h + 0.17, 0.2, Color("#a9adb2"))      # el brazo que la cierra sola

static func _madera(k: Constructor3D, n: float) -> void:
	## Madera barnizada de dos cuarterones, con su placa y su pomo dorados.
	var w := 1.0; var u := (n - w) / 2; var h := 2.42; var px := _tx(k, "tx_miel")
	for q in [[u - 0.1, u], [u + w, u + w + 0.1]]: _p(k, q[0], 0, 0, q[1], h + 0.1, 0.09, MIEL2)
	_p(k, u - 0.1, h, 0, u + w + 0.1, h + 0.1, 0.09, MIEL2); _q(k, u, 0, u + w, h, 0.05, px)
	for t: Array in [[0.18, 1.02], [1.24, 2.26]]:
		_p(k, u + 0.14, t[0], 0.045, u + w - 0.14, t[1], 0.062, MIEL2); _q(k, u + 0.18, t[0] + 0.04, u + w - 0.18, t[1] - 0.04, 0.064, Rect2(px.position + Vector2(4, 8), Vector2(24, 30)), Color(1.1, 1.06, 1.0)); _p(k, u + 0.18, t[0] + 0.03, 0.06, u + w - 0.18, t[0] + 0.05, 0.072, MIEL)
	_p(k, u + w - 0.12, 1.0, 0.05, u + w - 0.05, 1.3, 0.065, LATON); _p(k, u + w - 0.1, 1.15, 0.06, u + w - 0.07, 1.19, 0.13, LATON); _p(k, u + w - 0.22, 1.15, 0.11, u + w - 0.07, 1.19, 0.14, LATON.lightened(0.15)); _p(k, u + w - 0.1, 1.6, 0.05, u + w - 0.06, 1.64, 0.07, LATON)

static func _de_piso(k: Constructor3D, o: Dictionary, n: float) -> void:
	## La puerta de un piso: la misma madera, con mirilla, pomo y su marco. La del piso vacío, con el papel de la inmobiliaria.
	n += o.get("dx", 0) / 8.0 - 0.5; _madera(k, n); var u := n / 2
	k.tapa(Vector3(u, 1.72, 0.08), 0.03, 0.03, LATON); _p(k, u - 0.06, 1.34, 0.06, u + 0.06, 1.42, 0.1, LATON); _p(k, u - 0.2, 2.56, 0.0, u + 0.2, 2.72, 0.03, Color("#efe9dc"))
	if o.t == "puerta_sellada": _p(k, u - 0.2, 1.45, 0.06, u + 0.2, 1.95, 0.074, Color("#efe9dc")); _p(k, u - 0.15, 1.8, 0.07, u + 0.15, 1.88, 0.078, Color("#b4363c"))

static func _tablon(k: Constructor3D, n: float) -> void:
	var a := 0.1; var b := n - 0.1
	_p(k, a, 1.3, 0.02, b, 2.3, 0.08, LATON.darkened(0.1)); _q(k, a + 0.06, 1.36, b - 0.06, 2.24, 0.085, _tx(k, "tx_corcho"))
	for q in [[a, 1.3, b, 1.34], [a, 2.26, b, 2.3], [a, 1.3, a + 0.04, 2.3], [b - 0.04, 1.3, b, 2.3]]: _p(k, q[0], q[1], 0.08, q[2], q[3], 0.1, LATON.lightened(0.12))

static func _buzones(k: Constructor3D, n: float) -> void:
	## Tres filas de cuatro, empotrados, con su ranura corrida. Sin nombres.
	var a := n / 2 - 0.62; var b := n / 2 + 0.62; var y0 := 1.27; var fila := 0.2; var w := (b - a) / 4
	for q in [[a - 0.13, y0 - 0.1, a, y0 + fila * 3 + 0.13], [b, y0 - 0.1, b + 0.13, y0 + fila * 3 + 0.13], [a, y0 + fila * 3, b, y0 + fila * 3 + 0.13], [a, y0 - 0.1, b, y0]]: _p(k, q[0], q[1], 0.0, q[2], q[3], 0.045, GRANITO)
	; _q(k, a, y0, b, y0 + fila * 3, 0.021, Constructor3D.LISO, Color("#2a2d33"))
	for j in 3:
		for i in 4:
			var x := a + i * w; var y := y0 + j * fila; var g := 0.92 + 0.1 * ((i * 7 + j * 5) % 4) / 3.0
			_p(k, x + 0.006, y + 0.006, 0.02, x + w - 0.006, y + fila * 0.72, 0.036, ACERO * g); k._cuadro(Vector3(x + 0.1, y + fila * 0.7, 0.037), Vector3(x + 0.19, y + fila * 0.7, 0.037), Vector3(x + 0.13, y + 0.01, 0.037), Vector3(x + 0.04, y + 0.01, 0.037), Constructor3D.LISO, Vector3.BACK, Color("#e3e7e8"))
			_p(k, x + 0.04, y + 0.045, 0.036, x + 0.14, y + 0.075, 0.04, Color("#f1efe6")); _p(k, x + w - 0.07, y + 0.05, 0.036, x + w - 0.05, y + 0.07, 0.045, Color("#55585e"))
		_p(k, a, y0 + j * fila + fila * 0.74, 0.02, b, y0 + (j + 1) * fila, 0.03, Color("#08090b"))

static func _armarios(k: Constructor3D, n: float) -> void:
	var c := Color("#d6bd90")
	_p(k, 0.04, 0.0, 0.0, n - 0.04, 2.86, 0.05, c.darkened(0.25))
	for i in 4:
		var a := 0.06 + i * (n - 0.12) / 4; var b := a + (n - 0.12) / 4
		for t: Array in [[0.12, 1.9], [1.94, 2.8]]: _p(k, a + 0.01, t[0], 0.04, b - 0.01, t[1], 0.08, c * (1.0 + 0.03 * (i % 2))); _p(k, a + 0.07, t[0] + 0.07, 0.08, b - 0.07, t[1] - 0.07, 0.086, c.lightened(0.1))
		var x := b - 0.06 if i % 2 == 0 else a + 0.03; _p(k, x, 1.2, 0.08, x + 0.03, 1.36, 0.11, LATON)

static func _concha(k: Constructor3D, n: float, on: bool) -> void:
	## Aplique dorado, media concha: la luz sale por arriba.
	var u := n / 2; var y := 2.78; var r := 0.25; var de := 0
	var pt := func(a: float, t: float) -> Vector3: return Vector3(u - cos(a) * sin(t) * r, y - cos(t) * r * 0.95, 0.01 + sin(a) * sin(t) * r * 0.8)
	for j in 4:
		for i in 8:
			var a0 := i * PI / 8; var a1 := a0 + PI / 8; var t0 := j * PI / 8; var t1 := t0 + PI / 8; var c := LATON * (0.72 + 0.16 * (i % 2) + 0.07 * j); c.a = 1.0
			k._cuadro(pt.call(a0, t1), pt.call(a1, t1), pt.call(a1, t0), pt.call(a0, t0), Constructor3D.PINTURA, Vector3.BACK, c)
	for i in 8: var a0 := i * PI / 8; k._cuadro(pt.call(a0, PI / 2), pt.call(a0 + PI / 8, PI / 2), Vector3(u, y - 0.02, 0.01), Vector3(u, y - 0.02, 0.01), Constructor3D.PINTURA, Vector3.UP, LATON * 0.5 + Color(0, 0, 0, 0.5))
	if not on: return
	de = k._v.size()
	for i in 8: var a0 := i * PI / 8; k._cuadro(pt.call(a0, PI / 2) + Vector3(0, -0.01, 0), pt.call(a0 + PI / 8, PI / 2) + Vector3(0, -0.01, 0), Vector3(u, y - 0.01, 0.01), Vector3(u, y - 0.01, 0.01), Constructor3D.PINTURA, Vector3.UP, Color("#fff1c9"))
	for q: Array in [[1.7, 1.1, Color("#eee6cb")], [1.3, 0.8, Color("#f6eed2")], [0.95, 0.5, Color("#fffae4")]]:      # el abanico de luz en la pintura blanca
		k._cuadro(Vector3(u - r * q[0], y + q[1] * 0.5, 0.008 - 0.004 * q[1]), Vector3(u + r * q[0], y + q[1] * 0.5, 0.008 - 0.004 * q[1]), Vector3(u + r * 0.85, y, 0.008 - 0.004 * q[1]), Vector3(u - r * 0.85, y, 0.008 - 0.004 * q[1]), Constructor3D.PINTURA, Vector3.BACK, q[2])
	_luce(k, de)

static func _ascensor(k: Constructor3D, n: float) -> void:
	## Dos hojas lisas color teja con marco de granito, indicador azul a la izquierda y botonera a la derecha.
	var w := 1.15; var u := (n - w) / 2; var h := 2.5; var gra := _tx(k, "tx_granito")
	for q in [[u - 0.1, 0.0, u, h + 0.1], [u + w, 0.0, u + w + 0.1, h + 0.1], [u - 0.1, h, u + w + 0.1, h + 0.1]]: _p(k, q[0], q[1], 0, q[2], q[3], 0.06, GRANITO.darkened(0.05)); _q(k, q[0], q[1], q[2], q[3], 0.062, Rect2(gra.position, Vector2(minf((q[2] - q[0]) * 32, 32), minf((q[3] - q[1]) * 32, 32))))
	_p(k, u, 0, 0, u + w, h, 0.02, Color("#16130f"))
	for i in 2: var a := u + 0.01 + i * w / 2; _p(k, a, 0.02, 0.01, a + w / 2 - 0.018, h - 0.01, 0.035, TEJA * (1.0 if i else 0.95)); _p(k, a + 0.04, 0.05, 0.035, a + 0.06, h - 0.06, 0.038, TEJA.lightened(0.12))
	_p(k, u, 0.0, 0.0, u + w, 0.02, 0.16, ACERO.darkened(0.2))
	_p(k, u, h - 0.22, 0.03, u + w, h, 0.05, TEJA); var de := k._v.size(); _p(k, u + 0.06, h - 0.16, 0.05, u + 0.2, h - 0.08, 0.054, Color("#5a7fe8")); _luce(k, de)
	_p(k, u + w - 0.06, 1.16, 0.035, u + w + 0.1, 1.42, 0.075, ACERO); _p(k, u + w - 0.02, 1.24, 0.075, u + w + 0.02, 1.28, 0.09, Color("#e9e6dd")); _p(k, u + w + 0.04, 1.24, 0.075, u + w + 0.07, 1.28, 0.08, Color("#58c878"))

static func _hojas(k: Constructor3D, c: Vector3, n: int, largo: float, ancho: float, sem: int, tono: Color) -> void:
	for i in n:
		var a := i * 2.399 + sem; var s := 0.6 + 0.4 * (absi(hash([i, sem])) % 10) / 10.0; var d := Vector3(cos(a), 0, sin(a)); var sube := 0.35 + 0.5 * float((i * 3) % n) / n; var p := c + d * largo * 0.5 * s + Vector3(0, largo * sube, 0); var col := tono * (0.8 + 0.35 * (i % 3) / 2.0); col.a = 1.0
		k.hoja(c, p, ancho * 0.7, col); k.hoja(p, c + d * largo * s + Vector3(0, largo * (sube - 0.12), 0), ancho, col)

static func _jardinera(k: Constructor3D, n: float) -> void:
	_p(k, 0.1, 0, 0.14, n - 0.1, 0.1, 0.5, Color("#b39f78")); _p(k, 0.05, 0.1, 0.1, n - 0.05, 0.44, 0.56, Color("#cdb995")); _p(k, 0.01, 0.4, 0.07, n - 0.01, 0.48, 0.6, Color("#d9c8a6")); _p(k, 0.06, 0.475, 0.12, n - 0.06, 0.485, 0.55, Color("#2c1f17"))
	for i in 2: _hojas(k, Vector3(n * (0.27 + 0.46 * i), 0.48, 0.34), 13, 0.52, 0.22, i * 3 + 1, Color("#3f7040"))

static func _planta(k: Constructor3D) -> void:
	for t: Array in [[0.3, 0.44, 0.06], [0.24, 0.38, 0.14], [0.12, 0.28, 0.12]]: k.tapa(Vector3(0.5, t[0], 0.5), t[1], t[2], Color("#b79a7a"))
	k.tapa(Vector3(0.5, 0.305, 0.5), 0.39, 0.01, Color("#2c1f17"))
	for q: Array in [[0.0, 0.03, 1.5, 15, 0.62], [0.09, -0.05, 1.15, 9, 0.45], [-0.13, 0.08, 0.5, 9, 0.42]]:      # dos troncos finos y un hijuelo
		var b := Vector3(0.5 + q[0], 0.3, 0.5 + q[1]); k.viga(b, b + Vector3(0.02, q[2], 0), 0.045, Color("#a98b62")); var c := b + Vector3(0.02, q[2], 0)
		for i in int(q[3]): var a := i * 2.4; var s: float = q[4] * (0.75 + 0.25 * (i % 3) / 2.0); var m := c + Vector3(cos(a) * s * 0.45, s * (0.55 - 0.04 * (i % 5)), sin(a) * s * 0.45); k.hoja(c, m, 0.09, Color("#3c6a3c")); k.hoja(m, c + Vector3(cos(a) * s, s * (0.3 - 0.11 * (i % 4)), sin(a) * s), 0.1, Color("#4f8048") if i % 2 else Color("#47773f"))

static func _extintor(k: Constructor3D) -> void:
	k.tapa(Vector3(0.5, 1.32, 0.14), 0.09, 0.62, Color("#b8242a")); k.tapa(Vector3(0.5, 1.4, 0.14), 0.04, 0.08, Color("#1b1b20")); _p(k, 0.44, 1.38, 0.1, 0.62, 1.42, 0.18, Color("#1b1b20")); _p(k, 0.45, 0.98, 0.225, 0.55, 1.14, 0.235, Color("#efe9dc"))
	_p(k, 0.34, 1.72, 0.02, 0.66, 2.04, 0.04, Color("#c62f2c")); _p(k, 0.44, 1.78, 0.04, 0.52, 1.95, 0.044, Color("#f4f1ea")); _p(k, 0.52, 1.9, 0.04, 0.58, 1.95, 0.044, Color("#f4f1ea"))

static func _foco(k: Constructor3D, o: Dictionary) -> void:
	var c := Vector3(o.x + 0.5, k.techo - 0.004, o.y + 0.5); var on: bool = o.get("brilla", false)
	for s: Array in [[0.13, 0.0, Color("#b9b6ae")], [0.095, 0.004, Color("#fffbe6") if on else Color("#8b8a86")]]:
		var de := k._v.size()
		for i in 4: var a := i * TAU / 8; k._cuadro(c + Vector3(cos(a) * s[0], -s[1], sin(a) * s[0]), c + Vector3(cos(a + TAU / 8) * s[0], -s[1], sin(a + TAU / 8) * s[0]), c - Vector3(cos(a) * s[0], s[1], sin(a) * s[0]), c - Vector3(cos(a + TAU / 8) * s[0], s[1], sin(a + TAU / 8) * s[0]), Constructor3D.LISO, Vector3.DOWN, s[2])
		if on and s[1] > 0: _luce(k, de)

static func _ojo(k: Constructor3D) -> void:
	## Ventana redonda partida por una barra.
	var c := Vector3(0.5, 1.95, 0.0); var noche := Tiempo.es_de_noche(); var de := k._v.size()
	k.disco(c + Vector3(0, 0, 0.012), 0.42, Color("#28324a") if noche else Color("#cfe0ec")); _luce(k, de)
	for i in 16:
		var a := i * TAU / 16; var b := a + TAU / 16; var u := Vector3(cos(a), sin(a), 0); var v := Vector3(cos(b), sin(b), 0); var z := Vector3(0, 0, 0.07)
		k._cuadro(c + u * 0.52 + z, c + v * 0.52 + z, c + v * 0.42 + z, c + u * 0.42 + z, Constructor3D.LISO, Vector3.BACK, CHOCO); k._cuadro(c + u * 0.42 + z, c + v * 0.42 + z, c + v * 0.42, c + u * 0.42, Constructor3D.LISO, Vector3.ZERO, CHOCO2); k._cuadro(c + u * 0.52 + z, c + v * 0.52 + z, c + v * 0.52, c + u * 0.52, Constructor3D.LISO, Vector3.ZERO, CHOCO2)
	_p(k, 0.08, 1.92, 0.01, 0.92, 1.98, 0.06, CHOCO)

# --- escaleras ---
static func _baranda(k: Constructor3D, a: Vector3, b: Vector3, paso := 0.16) -> void:
	## Barrotes negros finos y pasamanos de madera rojiza, de a a b (a ras de los peldaños).
	var n := maxi(1, roundi(Vector2(b.x - a.x, b.z - a.z).length() / paso)); var s := Vector3(0, 1.02, 0)
	for i in n + 1: var p := a.lerp(b, float(i) / n); k.prisma(p + Vector3(-0.012, 0, -0.012), p + Vector3(0.012, 1.0, 0.012), HIERRO)
	k.viga(a + s, b + s, 0.07, MIEL)

static func _tramo(k: Constructor3D, x: float, z: float, n: int, t: float, h: float, y: float, dir: int, px: Rect2, fondo := 0.98, zanca := true) -> void:
	## Peldaños de granito que suben hacia el este (dir 1) o el oeste (-1), con la zanca lisa por debajo.
	for i in n:
		var a := x + dir * i * t; var b := a + dir * t; var x0 := minf(a, b); var x1 := maxf(a, b); var yy := y + (i + 1) * h
		k.prisma(Vector3(x0, yy - h, z), Vector3(x1, yy - 0.05, z + fondo), GRANITO.darkened(0.12)); k.prisma(Vector3(x0 - (0.03 if dir > 0 else 0.0), yy - 0.05, z), Vector3(x1 + (0.0 if dir > 0 else 0.03), yy, z + fondo), GRANITO); _piso(k, x0, z, x1, z + fondo, yy + 0.003, px)
	if not zanca: return
	var b := h + 0.03; var p := Vector3(x, y - b, z); var q := Vector3(x + dir * n * t, y + n * h - b, z); var f := Vector3(0, 0, fondo); var s := Vector3(0, b + 0.06, 0)
	k._cuadro(p, q, q + f, p + f, Constructor3D.PINTURA, Vector3.DOWN, BLANCO * 0.93)
	for e: Vector3 in [Vector3.ZERO, f]: k._cuadro(p + s + e, q + s + e, q + e, p + e, Constructor3D.PINTURA, Vector3.ZERO, BLANCO * 0.98)

static func _escalera(k: Constructor3D, o: Dictionary) -> void:
	## Sube: tramo corto hacia el oeste, descansillo y tramo largo de vuelta pegado al sur. Por arriba se pierde en el hueco del techo.
	var x0 := float(o.x); var z0 := float(o.y) - 1.0; var h := 0.21; var t := 0.25; var px := _tx(k, "tx_granito"); var n := 6; var y1 := n * h; var xe := x0 + 2.95; var xd := xe - n * t
	k.prisma(Vector3(xd, 0, z0 + 0.02), Vector3(xe, 0.02, z0 + 1.0), GRANITO)
	for i in n: k.prisma(Vector3(x0, i * h, z0 + 0.01), Vector3(xe - i * t, (i + 1) * h - 0.05, z0 + 1.0), Color("#dab17c") if i else GRANITO)      # el costado, chapado como la pared y con su rodapié
	_tramo(k, xe, z0, n, t, h, 0.0, -1, px, 1.0, false); k.prisma(Vector3(x0, y1 - 0.3, z0), Vector3(xd, y1, z0 + 2.0), GRANITO); _piso(k, x0, z0, xd, z0 + 2.0, y1 + 0.003, px)
	_tramo(k, xd, z0 + 1.02, 11, t, h, y1, 1, px)
	_baranda(k, Vector3(xe - 0.05, h * 0.5, z0 + 0.05), Vector3(xd, y1, z0 + 0.05)); _baranda(k, Vector3(xe - 0.05, h * 0.5, z0 + 0.97), Vector3(xd + 0.03, y1, z0 + 0.97)); _baranda(k, Vector3(xd, y1 + 0.1, z0 + 1.06), Vector3(xd + 11 * t, y1 + 11 * h, z0 + 1.06)); _baranda(k, Vector3(x0, y1, z0 + 0.05), Vector3(xd, y1, z0 + 0.05))
	for z: float in [z0 + 0.05, z0 + 0.97]: k.prisma(Vector3(xe - 0.09, 0, z - 0.035), Vector3(xe - 0.02, 1.2, z + 0.035), HIERRO); k.prisma(Vector3(xd - 0.035, y1, z - 0.035), Vector3(xd + 0.035, y1 + 1.05, z + 0.035), HIERRO)
	var de := k._v.size(); var te := k.techo + 2.0; k._cuadro(Vector3(x0, te, z0), Vector3(x0 + 4, te, z0), Vector3(x0 + 4, te, z0 + 2), Vector3(x0, te, z0 + 2), Constructor3D.LISO, Vector3.DOWN, Color("#f2f4f2") if Luces.encendida("bloque:escalera") else (Color("#c9d2da") if not Tiempo.es_de_noche() else Color("#14151d"))); _luce(k, de)

static func _rellano(k: Constructor3D, o: Dictionary) -> void:
	## En las plantas: el tramo que sube o que baja, metido en su hueco de tres casillas por dos.
	var x := float(o.x); var z := float(o.y) + 1.0; var sube: bool = o.t == "escalera_sube"; var px := _tx(k, "tx_granito"); var n := 7; var t := 0.25; var h := 0.21; var s := 1.0 if sube else -1.0
	for i in n:
		var y := (i + 1) * h if sube else -i * h; var z1 := z - i * t
		k.prisma(Vector3(x, y - 0.22, z1 - t), Vector3(x + 3, y - 0.05, z1), GRANITO.darkened(0.12)); k.prisma(Vector3(x, y - 0.05, z1 - t), Vector3(x + 3, y, z1 + 0.03), GRANITO); _piso(k, x, z1 - t, x + 3, z1 + 0.03, y + 0.003, px)
	var yf := n * h * s; k.prisma(Vector3(x, yf - 0.2, z - 2.0), Vector3(x + 3, yf, z - n * t), GRANITO); _piso(k, x, z - 2.0, x + 3, z - n * t, yf + 0.003, px)
	var de := k._v.size(); _baranda(k, Vector3(0, 0, 0), Vector3(n * t, yf, 0)); var g := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x + (2.9 if sube else 0.1), 0.0, z))
	for i in range(de, k._v.size()): k._v[i] = g * k._v[i]; k._n[i] = g.basis * k._n[i]

static func _hueco(k: Constructor3D, o: Dictionary) -> void:
	## La de las cocheras: baja en cuadrado alrededor de un hueco. Se pisa el descansillo; lo demás se ve desde la barandilla.
	var x0 := float(o.x); var w := float(o.largo); var f := float(o.fondo); var z0 := float(o.y) + 1.0 - f; var px := _tx(k, "tx_granito"); var h := 0.2; var a := 1.1
	var peld := func(r: Rect2, y: float) -> void: k.prisma(Vector3(r.position.x, y - 0.3, r.position.y), Vector3(r.end.x, y, r.end.y), GRANITO * (1.0 if y > -2.0 else 0.8)); _piso(k, r.position.x, r.position.y, r.end.x, r.end.y, y + 0.003, px)
	var y := 0.0; var vuelta := [[Vector2(x0 + w - a, z0), Vector2(0, 1), f - a], [Vector2(x0 + w - a, z0 + f - a), Vector2(-1, 0), w - a], [Vector2(x0, z0 + f - a), Vector2(0, -1), f - a], [Vector2(x0, z0), Vector2(1, 0), w - a]]
	for j in 4:                                            # hasta el piso de abajo: algo menos de una vuelta
		if y < -3.4: break
		var v: Array = vuelta[j]; var n := maxi(1, int(v[2] / 0.3)); var paso: float = v[2] / n; var p: Vector2 = v[0]; var dir: Vector2 = v[1]; var y_antes := y
		for i in n:
			if y < -3.4: break
			y -= h; var q := p + dir * paso * i; var r := Rect2(q, Vector2(a, paso)) if dir.y > 0 else Rect2(q + Vector2(a - paso, 0), Vector2(paso, a)) if dir.x < 0 else Rect2(q + Vector2(0, a - paso), Vector2(a, paso)); peld.call(r, y)
		var s := Vector3(x0 + a, 0, z0 + a); var e := Vector3(x0 + w - a, 0, z0 + f - a); var esq := [Vector3(e.x, 0, s.z), e, Vector3(s.x, 0, e.z), s]; var d0: Vector3 = esq[j]; var d1: Vector3 = esq[(j + 1) % 4]
		d0.y = y_antes; d1.y = y if j < 2 else y_antes - h * n; _baranda(k, d0, d1 if d1.y > -3.8 else d0.lerp(d1, (d0.y + 3.6) / (d0.y - d1.y)), 0.2)
	_baranda(k, Vector3(x0, 0, z0 - 0.03), Vector3(x0 + w - a, 0, z0 - 0.03)); k.prisma(Vector3(x0, -0.3, z0 - 0.06), Vector3(x0 + w - a, 0.0, z0), GRANITO)
	var de := k._v.size(); _piso(k, x0, z0, x0 + w, z0 + f, -3.62, _tx(k, "tx_suelo")); var on := Luces.encendida("bloque:bajada")
	for i in range(de, k._c.size()): k._c[i] = Color(0.86, 0.6, 0.36, 0.0) if on else Color(0.03, 0.03, 0.05, 0.0)      # abajo, la luz de las cocheras, más cálida
