class_name Pantalla
extends CanvasLayer
## Reparte la ventana. El mundo desde arriba se dibuja a su tamaño y se amplía un número entero de veces, para que el píxel quede
## nítido a cualquier distancia; la primera persona usa toda la resolución; los menús miden siempre 320x180 y se amplían aparte.
const BASE := Vector2(320, 180)
const ANCHOS := {"dentro": Vector2(240, 430), "calle": Vector2(240, 660), "alto": Vector2(300, 980)}      # píxeles de mundo que caben a lo ancho: mínimo y máximo
var mundo := SubViewport.new()
var ojos := SubViewport.new()
var manos := Manos3D.new()                # lo que te pones delante de los ojos en primera persona
var abajo := SubViewport.new()            # lo que se ve al fondo desde un balcón o una azotea
var escala := 4.0                         # píxeles de pantalla por píxel de mundo (con decimales solo mientras cambia)
var escala_ui := 4.0
var ventana := Vector2(1280, 720)
var sitio := "calle"
var hondo := 0.75                         # cuánto encoge lo que se ve al fondo
var _fondo := ColorRect.new()
var _ver := {}
var _delante := TextureRect.new()
var _capas: Array = []                    # capas de interfaz que se amplían
var _meta := 4
var _sube: Tween

func _init() -> void:
	layer = -10
	_fondo.color = Color(0.039, 0.027, 0.063); _fondo.set_anchors_preset(Control.PRESET_FULL_RECT); _fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_fondo)
	for p in [["abajo", abajo], ["mundo", mundo], ["ojos", ojos]]:
		var s: SubViewport = p[1]; s.size = Vector2i(320, 180); s.snap_2d_transforms_to_pixel = true; s.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		s.render_target_update_mode = SubViewport.UPDATE_DISABLED; s.disable_3d = p[0] != "ojos"; s.transparent_bg = p[0] == "mundo"; add_child(s)
		var t := TextureRect.new(); t.texture = s.get_texture(); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.stretch_mode = TextureRect.STRETCH_SCALE; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.visible = false
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if p[0] == "ojos" else CanvasItem.TEXTURE_FILTER_NEAREST; add_child(t); _ver[p[0]] = t
	add_child(manos); _delante.texture = manos.get_texture(); _delante.mouse_filter = Control.MOUSE_FILTER_IGNORE; _delante.stretch_mode = TextureRect.STRETCH_SCALE; _delante.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; add_child(_delante)
	_ver.abajo.modulate = Color(0.84, 0.86, 0.94)
	ojos.own_world_3d = true; ojos.msaa_3d = Viewport.MSAA_4X; ojos.positional_shadow_atlas_size = 0

func _ready() -> void:
	get_window().size_changed.connect(ajustar); ajustar()

func delante(si: bool) -> void: if _delante.visible != si: _delante.visible = si      # al dejar de dibujarse, el lienzo se queda con lo último

func interfaz(c: CanvasLayer) -> void: _capas.append(c)

func ver(que: String, fondo := false) -> void:
	## «mundo» (desde arriba) u «ojos» (primera persona). Lo que no se ve no se dibuja, pero sigue vivo.
	for k in _ver:
		var si: bool = k == que or (k == "abajo" and que == "mundo" and fondo); _ver[k].visible = si
		if que != "ojos": _delante.visible = false
		{"mundo": mundo, "ojos": ojos, "abajo": abajo}[k].render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED

func _limites() -> Vector2i:
	## Ampliaciones posibles [mínima, máxima] en esta ventana y este sitio.
	var a: Vector2 = ANCHOS[sitio]; var menor := maxi(1, ceili(ventana.x / a.y)); return Vector2i(menor, maxi(menor, floori(ventana.x / a.x)))

func normal() -> int: return maxi(1, roundi(ventana.x / BASE.x))

func elegida() -> int:
	## La que pide el jugador (Ajustes.zoom pasos desde la normal), algo más abierta en los sitios altos.
	var l := _limites(); var n := normal() + int(Ajustes.valores.zoom)
	if sitio == "alto": n = mini(n - 1, roundi(n * 0.7))
	return clampi(n, l.x, l.y)

func acercar(d: int) -> bool:
	## +1 acerca, -1 aleja. Devuelve false si ya está en el tope.
	var antes := elegida(); var z: int = Ajustes.valores.zoom
	for k in range(1, 6):
		Ajustes.valores.zoom = z + d * k
		if elegida() != antes: Ajustes.poner("zoom", z + d * k); _ir(0.16); return true
	Ajustes.valores.zoom = z; return false

func lugar(s: String, de_golpe := false) -> void:
	if s == sitio and not de_golpe: return
	sitio = s; _ir(0.0 if de_golpe else 0.5)

func _ir(dur: float) -> void:
	_meta = elegida()
	if _sube: _sube.kill()
	if dur <= 0.0: escala = _meta; _colocar(); return
	_sube = create_tween(); _sube.tween_method(func(v: float) -> void: escala = v; _colocar(), escala, float(_meta), dur).set_trans(Tween.TRANS_SINE)

func ajustar() -> void:
	ventana = Vector2(get_window().size).max(Vector2(320, 180))
	escala_ui = maxf(1, floorf(minf(ventana.x / BASE.x, ventana.y / BASE.y)))
	for c in _capas: c.scale = Vector2.ONE * escala_ui; c.offset = ((ventana - BASE * escala_ui) / 2).floor()
	ojos.size = Vector2i((ventana * [1.0, 0.5, 1.0 / normal()][Ajustes.valores.pixelado]).max(Vector2(160, 90)))
	manos.size = Vector2i(ventana); _delante.size = ventana; _ver.ojos.size = ventana; _ver.ojos.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if Ajustes.valores.pixelado == 2 else CanvasItem.TEXTURE_FILTER_LINEAR
	ojos.msaa_3d = Viewport.MSAA_DISABLED if Ajustes.valores.pixelado == 2 else Viewport.MSAA_4X
	_ir(0.0)

func _colocar() -> void:
	# durante el cambio se dibuja lo que hará falta en el punto más abierto; siempre un tamaño par, para centrar sin medios píxeles
	var n := floorf(minf(escala, _meta)); var t := Vector2i((ventana / maxf(n, 1)).ceil()); t += Vector2i(t.x % 2, t.y % 2)
	if mundo.size != t: mundo.size = t
	_ver.mundo.size = Vector2(t) * escala; _ver.mundo.position = ((ventana - _ver.mundo.size) / 2).floor()
	# lo de abajo está más lejos: se ve algo más pequeño, también con un número entero de píxeles
	var eb := escala_abajo(); var tb := Vector2i((ventana / maxf(floorf(eb), 1)).ceil()); tb += Vector2i(tb.x % 2, tb.y % 2)
	if abajo.size != tb: abajo.size = tb
	_ver.abajo.size = Vector2(tb) * eb; _ver.abajo.position = ((ventana - _ver.abajo.size) / 2).floor()

func escala_abajo() -> float: return escala * maxf(1, roundf(_meta * hondo)) / _meta

func vista() -> Vector2:
	## Cuánto mundo se ve ahora, en píxeles de mundo.
	return ventana / escala

func a_interfaz(p: Vector2, centro: Vector2) -> Vector2:
	## Un punto del mundo, en coordenadas de los menús (320x180).
	return (p - centro) * escala / escala_ui + BASE / 2
