class_name Menu
extends Control
## Lista de opciones manejable con mando o teclado. Cada opción:
## {t, [valor: Callable -> String], [cambia: Callable(dir)], [nota], [apagada]}
signal elegido(i: int)
var ops: Array
var i := 0
var cancelable := true
var titulo := ""
var ancho_fijo := 0
var con_marco := true
var centrado := false
var activo := true
var filas := 0                    # cuántas caben a la vista; 0, todas
var _desde := 0
const FILA := 14

static func abrir(padre: Node, opciones: Array, pos: Vector2, cfg := {}) -> Menu:
	var m := Menu.new(); m.ops = opciones; m.position = pos
	for k in cfg: m.set(k, cfg[k])
	m.size = m.medida(); padre.add_child(m)
	if m.ops[m.i].get("apagada", false): m._mueve(1)
	return m

func medida() -> Vector2:
	var w := Tema.ancho(titulo, Tema.gotica(), 21) + 4 if titulo else 0
	for o in ops: w = maxi(w, Tema.ancho(o.t) + (90 if o.has("valor") else 0))
	return Vector2(maxi(w + 28, ancho_fijo), (mini(ops.size(), filas) if filas else ops.size()) * FILA + 14 + (22 if titulo else 0))

func _draw() -> void:
	if con_marco: draw_style_box(Tema.marco(), Rect2(Vector2.ZERO, size))
	var y := 7.0
	if titulo: Tema.escribe(self, titulo, Vector2((size.x - Tema.ancho(titulo, Tema.gotica(), 21)) / 2, 3), Tema.SANGRE, Tema.gotica(), 21); y += 22
	var caben := mini(filas, ops.size()) if filas else ops.size()
	_desde = clampi(_desde, maxi(0, i - caben + (2 if i < ops.size() - 1 else 1)), mini(ops.size() - caben, maxi(0, i - 1)))
	if _desde > 0: _flecha(Vector2(size.x / 2, y - 2), -1)
	if _desde + caben < ops.size(): _flecha(Vector2(size.x / 2, y + caben * FILA), 1)
	for n in range(_desde, _desde + caben):
		var o: Dictionary = ops[n]
		var ap: bool = o.get("apagada", false)
		if n == i and not ap: draw_style_box(Tema.seleccion(), Rect2(7, y - 1, size.x - 14, FILA))
		var col: Color = Color("#54455f") if ap else (Tema.CLARO if n == i else Tema.HUESO)
		var x := (size.x - Tema.ancho(o.t)) / 2 if centrado and not o.has("valor") else 13.0
		Tema.escribe(self, o.t, Vector2(x, y - 1), col)
		if o.has("valor"):
			var v: String = o.valor.call()
			if n == i and o.has("cambia"): v = "< %s >" % v
			Tema.escribe(self, v, Vector2(size.x - 13 - Tema.ancho(v), y - 1), Tema.ORO if n == i else Tema.GRIS)
		y += FILA

func _flecha(p: Vector2, d: int) -> void:      # hay más por arriba o por abajo
	draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 0), p + Vector2(4, 0), p + Vector2(0, 4 * d)]), Tema.ORO)

func _mueve(d: int) -> void:
	for _n in ops.size():
		i = posmod(i + d, ops.size())
		if not ops[i].get("apagada", false): break
	queue_redraw()

func _process(_d: float) -> void:
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if not activo: return
	var eco := e.is_echo()
	if e.is_action_pressed("abajo", true): _mueve(1); Sonido.suena("mover", -14)
	elif e.is_action_pressed("arriba", true): _mueve(-1); Sonido.suena("mover", -14)
	elif e.is_action_pressed("izquierda", true) and ops[i].has("cambia"): ops[i].cambia.call(-1); Sonido.suena("mover", -14)
	elif e.is_action_pressed("derecha", true) and ops[i].has("cambia"): ops[i].cambia.call(1); Sonido.suena("mover", -14)
	elif e.is_action_pressed("actuar") and not eco:
		if ops[i].get("apagada", false): return
		Sonido.suena("aceptar", -12); elegido.emit(i)
	elif e.is_action_pressed("atras") and cancelable and not eco: Sonido.suena("atras", -14); elegido.emit(-1)
	else: return
	if is_inside_tree(): get_viewport().set_input_as_handled()

func esperar() -> int:
	## Espera la elección y se cierra.
	var n: int = await elegido
	activo = false; queue_free()
	return n
