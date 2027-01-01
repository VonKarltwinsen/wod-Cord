class_name Fotos
## Las fotos del móvil. Van dentro de la partida, pequeñas y como mucho TOPE: al hacer otra, se va la más vieja.
## mundo.fotos = [{m: minuto, s: sitio, j: JPEG en base64}]
const TOPE := 20
const TAM := Vector2i(160, 213)

static func libro() -> Array: return Partida.mundo.get_or_add("fotos", [])

static func guarda(im: Image) -> void:
	im.convert(Image.FORMAT_RGB8); im.resize(TAM.x, TAM.y, Image.INTERPOLATE_TRILINEAR if im.get_width() > TAM.x * 2 else Image.INTERPOLATE_BILINEAR)
	var l := libro(); var s := ""; if Juego.i and Juego.i.vista: s = Juego.i.vista.datos.sala(Juego.i.jugador.actor.casilla); if s == "": s = str(Juego.i.vista.datos.ficha.get("nombre", ""))
	l.append({"m": Tiempo.minuto, "s": s, "j": Marshalls.raw_to_base64(im.save_jpg_to_buffer(0.82))}); while l.size() > TOPE: l.pop_front()

static func dibujo(f: Dictionary) -> Texture2D:
	var im := Image.new(); return ImageTexture.create_from_image(im) if im.load_jpg_from_buffer(Marshalls.base64_to_raw(str(f.get("j", "")))) == OK else null

static var _ult: Texture2D
static var _de := {}
static func ultima() -> Texture2D:
	var l := libro(); if l.is_empty(): _ult = null; _de = {}; return null
	if not is_same(_de, l[-1]): _de = l[-1]; _ult = dibujo(_de)
	return _ult

static func revisar() -> PackedStringArray:
	## Al cargar: fuera las que no son fotos.
	var r: PackedStringArray = []; var l: Variant = Partida.mundo.get("fotos", [])
	if not l is Array: Partida.mundo.fotos = []; r.append("fotos ilegibles: ninguna"); return r
	for k in range(l.size() - 1, -1, -1):
		var f: Variant = l[k]; if not f is Dictionary or not Repaso.num(f.get("m")) or not f.get("s") is String or not f.get("j") is String or f.j.length() > 200000 or not f.j.begins_with("/9j/"): l.remove_at(k); r.append("una foto que no se entiende, fuera")
	while l.size() > TOPE: l.pop_front(); r.append("demasiadas fotos: fuera la más vieja")
	return r
