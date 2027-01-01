class_name NavegaMovil
extends AppMovil
## El navegador. Las páginas las da Webs ya resueltas; aquí se pintan, se sigue un enlace y se busca.
const CASA := "que/inicio"
var _va_a := ""
var _pagina := {}
var _antes: Array = []           # por dónde se ha pasado: [dirección, cuánto se había bajado]

func _init(va := "") -> void: _va_a = va if va else CASA
func _ready() -> void: fondo = PAPEL; cabeza = 36.0; _abre(_va_a)
func ayudas() -> Array:
	if teclado: return [["actuar", "Letra"], ["correr", "Borrar"], ["atras", "Dejarlo"]] if Ajustes.con_mando else [["actuar", "Letra"], ["atras", "Dejarlo"]]
	return [["actuar", "Abrir"], ["correr", "Buscar"], ["vista", "Inicio"], ["atras", "Atrás"]]

func _abre(va: String, guarda := false, bajada := 0.0) -> void:
	if guarda and _pagina: _antes.append([_va_a, _va]); if _antes.size() > 30: _antes.pop_front()
	_va_a = va; _pagina = Webs.ver(va); color = Color(_pagina.color); titulo = _pagina.nombre; var l := []
	if _pagina.sitio == "que" and va == CASA: l.append(_cajon())
	if _pagina.titulo and _pagina.titulo != _pagina.nombre: l.append(_titular(_pagina.titulo, 21.0))
	for b: Dictionary in _pagina.cuerpo: l.append(_bloque(b))
	pon(l); _va = clampf(bajada, 0.0, _tope()); baja = _va

func _cajon() -> Dictionary: return {"h": 24.0, "t": _busca, "p": func(y: float, si: bool) -> void: Movil._redondo(self, Rect2(7, y + 3, ANCHO - 14, 16), 7.0, color if si else Color("#b9ad98")); Movil._redondo(self, Rect2(8, y + 4, ANCHO - 16, 14), 6.0, Color("#fffaf0")); Tema.escribe(self, "Buscar…", Vector2(16, y + 4), Color("#8a7f70"), null, 13, false)}

func _titular(t: String, aire := 8.0) -> Dictionary:
	var l := Tema.lineas(t, 148); return {"h": l.size() * 13 + aire, "p": func(y: float, _si: bool) -> void:
		for k in l.size(): Tema.escribe(self, l[k], Vector2(9, y + 4 + k * 13), color.darkened(0.25), null, 13, false); Tema.escribe(self, l[k], Vector2(10, y + 4 + k * 13), color.darkened(0.25), null, 13, false)
		if aire > 10.0: draw_rect(Rect2(9, y + 8 + l.size() * 13, 40, 1), color)}

func _bloque(b: Dictionary) -> Dictionary:
	if b.has("t"): return _titular(b.t)
	if b.has("a"):
		var l := Tema.lineas(b.a, 140); return {"h": l.size() * 13 + 5, "n": b.a, "t": _sigue.bind(b), "p": func(y: float, si: bool) -> void:
			if si: draw_rect(Rect2(4, y, ANCHO - 8, l.size() * 13 + 3), color)
			var c := Color("#fffaf0") if si else Color("#2456a8"); draw_polyline([Vector2(10, y + 5), Vector2(13, y + 8), Vector2(10, y + 11)], c, 1.0)
			for k in l.size(): Tema.escribe(self, l[k], Vector2(18, y + k * 13), c, null, 13, false); if not si: draw_rect(Rect2(18, y + 13 + k * 13, Tema.ancho(l[k]), 0.5), Color(c, 0.5))}
	if b.has("lista"):
		var r := []; var h := 4.0
		for t: String in b.lista: var l := Tema.lineas(t, 140); r.append([h, l]); h += l.size() * 13 + 2
		return {"h": h + 2, "p": func(y: float, _si: bool) -> void: for x: Array in r: draw_rect(Rect2(10, y + x[0] + 6, 2, 2), color); for k in x[1].size(): Tema.escribe(self, x[1][k], Vector2(18, y + x[0] + k * 13), TINTA, null, 13, false)}
	if b.has("foto"): return _foto(b.foto)
	return parrafo(str(b.get("p", "")), TINTA)

func _foto(t: String) -> Dictionary:
	## Una foto mala, de móvil: manchas que salen siempre iguales para el mismo pie.
	var l := Tema.lineas(t, 146); var n := absi(hash(t)); var c := Color.from_hsv(n % 100 / 100.0, 0.25, 0.42)
	return {"h": 76.0 + l.size() * 13, "p": func(y: float, _si: bool) -> void:
		draw_rect(Rect2(9, y + 2, 150, 66), c.darkened(0.4)); draw_rect(Rect2(9, y + 2, 150, 20 + n % 17), c.lightened(0.18))
		for k in 7: var w: int = 10 + (n >> k) % 26; var a: int = 12 + (n >> (k + 3)) % 34; var x: int = 9 + (n >> (k * 2)) % (149 - w); draw_rect(Rect2(x, y + 68 - a, w, a), c.darkened(0.12 + k % 3 * 0.16)); if k % 2: draw_rect(Rect2(x + 3, y + 73 - a, 3, 4), Color("#e8c878"))
		for k in l.size(): Tema.escribe(self, l[k], Vector2(11, y + 69 + k * 13), Color("#7a6f66"), null, 13, false)}

func _sigue(b: Dictionary) -> void: var v := Webs.pulsa(b); _abre(v if v else _va_a, v != "" and v != _va_a)

func _busca() -> void:
	teclado = TecladoMovil.new(); teclado.listo.connect(_buscado, CONNECT_ONE_SHOT); queue_redraw()
func _buscado(t: String) -> void:
	teclado = null; if t.strip_edges().length() < 3: return
	if _pagina: _antes.append([_va_a, _va])
	_pagina = {"sitio": "que", "nombre": "¿Qué?", "direccion": "que.cdb/" + t.replace(" ", "+"), "color": Catalogo.ficha("web", "que").color, "titulo": t, "cuerpo": []}; color = Color(_pagina.color); titulo = "¿Qué?"; _va_a = CASA; var l := [_cajon(), _titular("«%s»" % t, 21.0)]
	for r: Dictionary in Webs.buscar(t): l.append(_bloque({"a": r.nombre, "va": r.va})); l.append(parrafo(r.direccion, Color("#4f7a4a"), 18.0, 7.0))
	if l.size() == 2: l.append(parrafo("No hay nada sobre eso. O nadie lo ha querido poner.", TINTA))
	pon(l)

func atras() -> bool:
	if teclado: teclado = null; return true
	if _antes: var a: Array = _antes.pop_back(); _abre(a[0], false, a[1]); return true
	return false
func pulsa(a: String) -> void:
	if teclado == null and a == "correr": Sonido.suena("aceptar", -18); _busca()
	elif teclado == null and a == "vista":
		if _va_a != CASA or _antes: _abre(CASA, true)
	else: super(a)
func toca(p: Vector2) -> void:
	if teclado == null and p.y > ALTA + 20 and p.y < ALTA + cabeza: _busca()
	else: super(p)

func _cabecera() -> void:
	super(); Movil._redondo(self, Rect2(6, ALTA + 19, ANCHO - 12, 14), 6.0, color.darkened(0.35)); Tema.escribe(self, Movil._cabe(_pagina.get("direccion", ""), 136), Vector2(14, ALTA + 19), Color(Tema.CLARO, 0.85), null, 13, false)
