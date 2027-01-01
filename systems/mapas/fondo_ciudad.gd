class_name FondoCiudad
extends Node2D
## Vistas: «barrio» (portada), «patio» (el bloque de enfrente, desde el balcón) y «azotea» (tejados y campiña).
const ANCHO := 560
const ALTO := 150
var _mats: Array[ShaderMaterial] = []
var _cielo := Sprite2D.new()
var _grad := Gradient.new()
var _luna := Node2D.new()
var _neon: Sprite2D
var _lluvia := 0.0
var _t := 0.0
var _gotas := Node2D.new()
var _fase := 0.0
var tipo := "barrio"
var desplazar := 0.0              # la portada lo usa para la profundidad

func _ready() -> void:
	var g := GradientTexture2D.new(); g.gradient = _grad; g.width = 4; g.height = 200; g.fill_from = Vector2(0, 0); g.fill_to = Vector2(0, 1)
	_cielo.texture = g; _cielo.centered = false; _cielo.scale.x = ANCHO / 4.0 + 20; _cielo.position = Vector2(-20, -50); _cielo.material = _unsh(); add_child(_cielo)
	_luna.material = _unsh(); _luna.draw.connect(_dibuja_luna); _luna.position = Vector2(262, 8); add_child(_luna)
	_neon = Sprite2D.new(); _neon.texture = load("res://art/ciudad/neon.png"); _neon.centered = false; _neon.position = Vector2(305, 44 if tipo == "barrio" else -6); _neon.material = _unsh()
	for n in ["sierra", "lejos", "lejos_ventanas"] + {"barrio": ["cerca", "cerca_ventanas"], "patio": ["enfrente", "enfrente_ventanas"], "azotea": []}[tipo]:
		if n == "enfrente": add_child(_neon)
		var s := Sprite2D.new(); s.texture = load("res://art/ciudad/%s.png" % n); s.centered = false
		var m := ShaderMaterial.new(); m.shader = load("res://systems/mapas/fondo.gdshader"); m.set_shader_parameter("ventanas", n.ends_with("ventanas"))
		s.material = m; _mats.append(m); add_child(s)
	if _neon.get_parent() == null: add_child(_neon)
	_gotas.material = _unsh(); _gotas.draw.connect(_dibuja_lluvia); add_child(_gotas)

func _unsh() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; return m

func ajustar(alt: float, hora: float, llueve: bool, luna: float) -> void:
	var l := smoothstep(-8.0, 10.0, alt)
	var alba := clampf(1.0 - absf(alt + 1.0) / 8.0, 0.0, 1.0) * (0.45 if llueve else 1.0)
	_grad.offsets = PackedFloat32Array([0.0, 0.55, 0.8])
	_grad.colors = PackedColorArray([
		Color("#0c0b1e").lerp(Color("#5a5f74") if llueve else Color("#5d7fa3"), l),
		Color("#1a1733").lerp(Color("#767686") if llueve else Color("#8fb0c4"), l).lerp(Color("#7a3a55"), alba * 0.7),
		Color("#3b2344").lerp(Color("#8d8a92") if llueve else Color("#c9d2cc"), l).lerp(Color("#e0794a"), alba * 0.8)])
	var oc: float = Poblacion.ventanas_encendidas(hora)
	for m in _mats: m.set_shader_parameter("luz", l); m.set_shader_parameter("ocupacion", oc)
	_neon.visible = alt < 2.0
	_lluvia = 1.0 if llueve else 0.0
	_fase = luna; _luna.visible = alt < 0.0 and not llueve; _luna.queue_redraw()

func _dibuja_luna() -> void:
	for y in range(-9, 10): for x in range(-9, 10):
		if x * x + y * y > 84: continue
		var borde := sqrt(84.0 - y * y) * cos(_fase * TAU)
		var on := x > borde if _fase < 0.5 else x < -borde
		_luna.draw_rect(Rect2(x, y, 1, 1), (Color("#e9dfcf") if (x * 3 + y * 5) % 7 else Color("#c9bca9")) if on else Color("#1d1a36"))

func _process(d: float) -> void:
	_t += d
	var k := fmod(_t, 7.0)
	_neon.modulate.a = 0.25 if (k > 6.1 and k < 6.25) or (k > 6.4 and k < 6.75) else 1.0
	if _lluvia > 0: _gotas.queue_redraw()
	_gotas.visible = _lluvia > 0

func _dibuja_lluvia() -> void:
	for i in 150:
		var v := 190.0 + (i * 37 % 90)
		var y := fmod(i * 53.7 + _t * v, 210.0) - 45.0
		var x := fmod(i * 97.3 - y * 0.25 + 1000.0, float(ANCHO))
		_gotas.draw_line(Vector2(x, y).floor(), Vector2(x - 1, y + 4 + i % 3).floor(), Color(0.62, 0.68, 0.85, 0.16 + 0.05 * (i % 4)), 1.0)
