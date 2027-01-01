class_name Estado
extends Control
## Panel de la pausa: quién eres y cómo estás (con palabras, sin números), o el diario.
signal cerrado
const CABEN := 4                 # conocidos a la vez en pantalla
const LINEAS := 9                # y renglones del diario
var diario := false:
	set(v): diario = v; _prepara()
var conocidos := false:
	set(v): conocidos = v; _prepara()
var _gente := []                 # los conocidos, el último con quien has hablado primero
var _desde := 0                  # el primero que se ve; en el diario, cuántos renglones se ha subido
var _retratos := []
func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); _prepara()
func _prepara() -> void:
	## Cada pestaña, con sus retratos: el tuyo, los de quienes conoces o ninguno.
	if not is_inside_tree(): return
	_desde = 0; _gente = Poblacion.conocidos(Partida.personaje.id) if conocidos else []; _gente.sort_custom(func(a: String, b: String) -> bool: return Charla.ultima(a) > Charla.ultima(b) if Charla.ultima(a) != Charla.ultima(b) else a < b); _retrata()
func _retrata() -> void:
	for r: Retrato in _retratos: r.queue_free()
	_retratos.clear()
	if conocidos: for id: String in _gente.slice(_desde, _desde + CABEN): var r := Retrato.pon(self, Objetos.aspecto(id), Rect2(134, 32 + _retratos.size() * 32, 24, 31), 0.85); r.solo_cara(); _retratos.append(r)
	elif not diario: _retratos.append(Retrato.pon(self, Equipo.aspecto(Partida.personaje.aspecto, Partida.personaje.cosas), Rect2(252, 18, 52, 84)))
func _renglones() -> PackedStringArray:
	var todo: PackedStringArray = []
	for n: String in Partida.personaje.diario: var l := Tema.lineas(n, 152); l[0] = "• " + l[0]; todo.append_array(l)
	return todo
func mueve(d: int) -> void:
	## Arriba o abajo cuando no cabe todo.
	var antes := _desde; _desde = clampi(_desde - d * 3, 0, maxi(0, _renglones().size() - LINEAS)) if diario else clampi(_desde + d, 0, maxi(0, _gente.size() - CABEN))
	if _desde != antes: Sonido.suena("mover", -18); if conocidos: _retrata()
func _unhandled_input(e: InputEvent) -> void:
	if (diario or conocidos) and not e.is_echo() and (e.is_action_pressed("actuar") or e.is_action_pressed("atras")):
		get_viewport().set_input_as_handled(); Sonido.suena("atras", -14); cerrado.emit(); return
	for x: Array in [["arriba", -1], ["abajo", 1]]: if (diario or conocidos) and e.is_action_pressed(x[0], true): get_viewport().set_input_as_handled(); mueve(x[1])
func _process(_d: float) -> void: queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(-500, -500, 1320, 1180), Color(0.03, 0.02, 0.05, 0.6))
	draw_style_box(Tema.marco(), Rect2(128, 10, 184, 160))
	var p := Partida.personaje
	var y := 16
	if diario:
		Tema.escribe(self, "Diario", Vector2(138, 11), Tema.SANGRE, Tema.gotica(), 21); y = 36
		var todo := _renglones(); if todo.is_empty(): todo.append_array(Tema.lineas("En blanco. Todavía no ha pasado nada que quieras apuntar.", 152))
		var fin := todo.size() - _desde
		for l in todo.slice(maxi(fin - LINEAS, 0), maxi(fin, 1)): Tema.escribe(self, l, Vector2(138, y)); y += 13
		_flechas(fin > LINEAS, _desde > 0)
		return
	if conocidos:
		Tema.escribe(self, "Conocidos", Vector2(138, 11), Tema.SANGRE, Tema.gotica(), 21); y = 38
		var ids := _gente
		if ids.is_empty(): Tema.escribe(self, "Nadie sabe todavía quién eres.", Vector2(138, y))
		_flechas(_desde > 0, _desde + CABEN < ids.size())
		for id in ids.slice(_desde, _desde + CABEN):
			Tema.escribe(self, Poblacion.ficha(id).nombre, Vector2(160, y), Tema.ORO)
			Tema.escribe(self, Poblacion.trato(Poblacion.relacion(id, p.id, "confianza")), Vector2(160, y + 13)); y += 32
		return
	Tema.escribe(self, p.nombre, Vector2(138, 11), Tema.SANGRE, Tema.gotica(), 21)
	Tema.escribe(self, Catalogo.ficha("arquetipo", p.arquetipo).nombre, Vector2(138, 34), Tema.GRIS)
	y = 56
	var como := Sintomas.de(p); como.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1]); var malo := Sintomas.nombre(como[0]) if como else ""      # lo peor que tienes
	if malo: Tema.escribe(self, Movil._cabe(malo, 110), Vector2(138, y), Tema.SANGRE); y += 13
	for e in Ficha.modulo(p).estados(p, Tiempo.minuto).slice(0, 2 if malo else 3): Tema.escribe(self, e, Vector2(138, y)); y += 13
	y = 98
	for l in [Tiempo.fecha_larga(), "%s, %s" % [Tiempo.hora_texto(), Tiempo.luna_texto()], "Lluvia" if Tiempo.llueve() else "Sin lluvia", Catalogo.ficha("mapa", p.lugar).nombre]:
		Tema.escribe(self, l, Vector2(138, y), Tema.HUESO if y == 98 else Tema.GRIS); y += 13
	Tema.escribe(self, "Jugado: %d min" % int(Partida.mundo.jugado / 60.0), Vector2(138, 153), Tema.GRIS)

func _flechas(arriba: bool, abajo: bool) -> void:
	## Queda más por encima o por debajo.
	for x: Array in [[arriba, 28.0, -1.0], [abajo, 162.0, 1.0]]: if x[0]: draw_colored_polygon([Vector2(298, x[1]), Vector2(306, x[1]), Vector2(302, x[1] + 4.0 * x[2])], Tema.ORO)
