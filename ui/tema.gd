class_name Tema
## Colores, letras y marcos comunes. Todo el texto se dibuja a tamaño exacto de píxel.
const HUESO := Color("#dccfb8")
const CLARO := Color("#f3ead8")
const GRIS := Color("#8d8074")
const SANGRE := Color("#d23c3e")
const ORO := Color("#e08a30")
static var _marco: StyleBoxTexture
static var _sel: StyleBoxTexture

# Se precargan: si una fuente se carga en mitad de un dibujado, Godot pinta bloques en vez de letras.
const LETRA: Font = preload("res://art/fuentes/poniente.fnt")
const GOTICA: Font = preload("res://art/fuentes/Jacquard12-Regular.ttf")      # tamaño exacto: 21
const TITULAR: Font = preload("res://art/fuentes/Jacquard24-Regular.ttf")     # tamaño exacto: 43
static func letra() -> Font: return LETRA
static func gotica() -> Font: return GOTICA
static func titular() -> Font: return TITULAR

static func marco() -> StyleBoxTexture:
	if _marco == null: _marco = _caja("marco", 8)
	return _marco
static func seleccion() -> StyleBoxTexture:
	if _sel == null: _sel = _caja("seleccion", 3)
	return _sel
static func _caja(n: String, m: int) -> StyleBoxTexture:
	var s := StyleBoxTexture.new(); s.texture = load("res://art/interfaz/%s.png" % n); s.set_texture_margin_all(m); return s

static func ancho(t: String, f: Font = null, tam := 13) -> int:
	return int((f if f else letra()).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)

static func escribe(c: CanvasItem, t: String, p: Vector2, col := HUESO, f: Font = null, tam := 13, sombra := true) -> void:
	## p = esquina superior izquierda
	if f == null: f = letra()
	p = p.floor() + Vector2(0, int(f.get_ascent(tam)))
	if sombra: c.draw_string(f, p + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.02, 0.01, 0.04))
	c.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)

static func lineas(t: String, w: int) -> PackedStringArray:
	var r: PackedStringArray = []
	for parrafo in t.split("\n"):
		var l := ""
		for pal in parrafo.split(" "):
			var n := pal if l == "" else l + " " + pal
			if ancho(n) > w and l != "": r.append(l); l = pal
			else: l = n
		r.append(l)
	return r
