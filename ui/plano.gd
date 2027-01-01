class_name Plano
## Pinta un trozo del plano de la ciudad: lo usan el móvil abierto y el pequeño que se lleva en la mano.
const CLASES := {"casa": ["Tu casa", "#ff5a5c"], "sitio": ["Sitios conocidos", "#f3ead8"], "comida": ["Bares y comida", "#ffb04a"], "super": ["Supermercados", "#8fe06a"], "tienda": ["Tiendas y talleres", "#6fc2ff"],
	"moda": ["Ropa y calzado", "#d79bff"], "salud": ["Salud", "#5fe8c8"], "belleza": ["Deporte y belleza", "#ff8fc4"], "banco": ["Bancos y oficinas", "#c8cfe6"], "bus": ["Paradas de autobús", "#4a90ff"]}
static var _dibujos := {}        # mapa -> [a tamaño real, a la mitad]

static func dibujo(id: String, mitad := false) -> Texture2D:
	if not _dibujos.has(id):
		var t: Texture2D = load("res://art/mapas/%s.png" % id); var im := t.get_image(); im.convert(Image.FORMAT_RGB8); im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_BILINEAR); _dibujos[id] = [t, ImageTexture.create_from_image(im)]
	return _dibujos[id][1 if mitad else 0]

static func fondo(l: CanvasItem, r: Rect2, g: Gps, centro: Vector2, z: float) -> Callable:
	## Calles, edificios y el camino marcado. Devuelve la función que pasa de casillas a píxeles.
	var d := g.datos(); var a_px := func(c: Vector2) -> Vector2: return (r.get_center() + (c - centro) * z).round()
	l.draw_rect(r, Color("#171a28"))
	var k := 0.5 if z < 1.0 else 1.0; var tam := Vector2(d.region.size) * z
	l.draw_texture_rect(dibujo(d.id, k < 1.0), Rect2(a_px.call(Vector2(d.origen)), tam), false)
	var f := g.falta(); var ant := Vector2.INF; var puntos: PackedVector2Array = []
	for i in f.size():
		if i % 3 and i != f.size() - 1: continue
		var p: Vector2 = a_px.call(Vector2(f[i]) + Vector2(0.5, 0.5))
		if p != ant: puntos.append(p); ant = p
	if puntos.size() > 1: l.draw_polyline(puntos, Color("#0d1b3a"), 4.0); l.draw_polyline(puntos, Color("#49a6ff"), 2.0)
	return a_px

static func marca(l: CanvasItem, p: Vector2, col: Color, grande := false) -> void:
	var n := 2.0 if grande else 1.0
	l.draw_rect(Rect2(p - Vector2(n + 1, n + 1), Vector2(n * 2 + 2, n * 2 + 2)), Color("#0b0d16")); l.draw_rect(Rect2(p - Vector2(n, n), Vector2(n * 2, n * 2)), col)

static func chincheta(l: CanvasItem, p: Vector2) -> void:
	l.draw_rect(Rect2(p + Vector2(-1, -3), Vector2(2, 3)), Color("#0b0d16")); l.draw_rect(Rect2(p + Vector2(-4, -11), Vector2(8, 8)), Color("#0b0d16"))
	l.draw_rect(Rect2(p + Vector2(-3, -10), Vector2(6, 6)), Color("#ff5a5c")); l.draw_rect(Rect2(p + Vector2(-1, -8), Vector2(2, 2)), Color("#fff2e4"))

static func flecha(l: CanvasItem, p: Vector2, giro: float) -> void:
	## Tú: una punta que mira hacia donde miras.
	var pts := func(m: float) -> PackedVector2Array:
		var r: PackedVector2Array = []
		for q in [Vector2(0, -5), Vector2(4, 4), Vector2(0, 2), Vector2(-4, 4)]: r.append(p + (q * m).rotated(giro))
		return r
	l.draw_circle(p, 7, Color(0.3, 0.65, 1, 0.25)); l.draw_colored_polygon(pts.call(1.45), Color("#0b1430")); l.draw_colored_polygon(pts.call(1.0), Color("#8fd0ff"))

static func rumbo() -> float:
	var j := Juego.i
	if j.ojos.activa: return -j.ojos.giro
	return {"arriba": 0.0, "derecha": PI / 2, "abajo": PI, "izquierda": -PI / 2}[j.jugador.actor.mira]
