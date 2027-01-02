class_name Hud
extends Control
## La hora no está: se mira en el reloj o en el móvil. Aquí, nombre de la sala, aviso de interacción y notas breves.
var objetivo := {}
var lid: Lid                      # si hay pelea, lo que se ve es otra cosa
var camara: Camera2D
var primera := false              # en primera persona, el aviso va al centro
var muneca := 0.0                # cuánto ha subido el brazo con el reloj: 0, abajo; 1, delante de los ojos
const SENYAS := preload("res://art/objetos/sintomas.png")
const CHAPA := [Color("#c9b27a"), Color("#d08a3c"), Color("#c2512c"), Color("#a81c2c")]      # de leve a muy grave
var notas := []                  # lo que notas de tu cuerpo: [[id, nivel]…]
var _nuevas := {}                # id -> segundos que le quedan al nombre a la vista
var _mirar := 0.0
var _sala := ""
var _t_sala := 0.0
var _nota := ""
var _t_nota := 0.0

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	Avisos.nota.connect(func(t: String) -> void: _nota = t; _t_nota = 2.6)

func sala(n: String) -> void:
	if n != _sala: _sala = n; _t_sala = 2.2

func _process(d: float) -> void:
	_t_sala -= d; _t_nota -= d; _mirar -= d
	for k in _nuevas.keys(): _nuevas[k] -= d; if _nuevas[k] <= 0.0: _nuevas.erase(k)
	if _mirar <= 0.0 and Partida.en_juego: _mirar = 0.3; siente(Sintomas.de(Partida.personaje))
	queue_redraw()

func siente(l: Array) -> void:
	## Solo se dice con palabras cuando algo empieza o va a peor; después queda la señal.
	if l == notas: return
	for s: Array in l: if not notas.any(func(x: Array) -> bool: return x[0] == s[0] and x[1] >= s[1]): _nuevas[s[0]] = 4.0
	notas = l

func _senyas(p: Vector2) -> void:
	for s: Array in notas:
		var t: float = _nuevas.get(s[0], 0.0); var c: Color = CHAPA[int(s[1]) - 1]; var q := p + (Vector2(roundf(sin(t * 40.0) * (t - 3.5) * 3.0), 0) if t > 3.5 and Ajustes.valores.sacudida else Vector2.ZERO)
		draw_rect(Rect2(q, Vector2(16, 16)), Color(0.05, 0.035, 0.075, 0.9)); draw_rect(Rect2(q + Vector2.ONE, Vector2(14, 14)), Color(c.r, c.g, c.b, 0.28)); draw_rect(Rect2(q + Vector2(1, 14), Vector2(14, 1)), c)
		draw_texture_rect_region(SENYAS, Rect2(q + Vector2(2, 2), Vector2(12, 12)), Rect2(Sintomas.icono(s) * 13, 0, 12, 12), c.lightened(0.35))
		if t > 0.0: var n := Sintomas.nombre(s); var a := clampf(t, 0.0, 1.0); draw_rect(Rect2(q + Vector2(17, 2), Vector2(Tema.ancho(n) + 8, 13)), Color(0.05, 0.035, 0.075, 0.85 * a)); Tema.escribe(self, n, q + Vector2(21, 1), Color(Tema.HUESO, a), null, 13, a >= 1.0)
		p.y += 18

func _draw() -> void:
	if not visible: return
	if lid: _pelea(); return
	if not Juego.i.ocupado: _senyas(Vector2(6, 28))
	if muneca > 0.0 and not primera: _reloj(Vector2(0, roundf((1.0 - muneca) * 62.0)))
	if Ajustes.valores.fps: var f := "%d" % Engine.get_frames_per_second(); Tema.escribe(self, f, Vector2(6, 164), Tema.ORO)
	if _t_sala > 0:
		var c := Tema.HUESO; c.a = clampf(_t_sala, 0, 1); Tema.escribe(self, _sala, Vector2(7, 2), c, Tema.gotica(), 21, c.a >= 1)
	if _t_nota > 0:
		var c := Tema.ORO; c.a = clampf(_t_nota * 2, 0, 1); draw_rect(Rect2(310 - Tema.ancho(_nota), 25, Tema.ancho(_nota) + 10, 13), Color(0.05, 0.035, 0.075, 0.85 * c.a))
		Tema.escribe(self, _nota, Vector2(315 - Tema.ancho(_nota), 24), c, null, 13, c.a >= 1)
	if not primera and not Juego.i.ocupado and Juego.i.gps.destino(): _guia(Juego.i.gps)
	if Juego.i.jugador and not Juego.i.ocupado: _aire(Juego.i.jugador.esfuerzo)
	if primera and not Juego.i.ocupado: draw_rect(Rect2(159, 89, 2, 2), Color(0.9, 0.86, 0.8, 0.75 if objetivo else 0.3))
	if objetivo and camara:
		var p: Vector2 = Juego.i.pantalla.a_interfaz(objetivo.pos, camara.get_screen_center_position()).round()
		if primera: p = Vector2(160, 136)
		p.y += -1 if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5 else 0
		var y_abre := "   %s  " % Ajustes.tecla("inventario") if objetivo.get("abre", false) and objetivo.get("habla", "") + str(objetivo.get("suelo", "")) != "" else ""
		var txt := "%s  %s%s" % [Ajustes.tecla("actuar"), objetivo.nombre, y_abre + "Mirar dentro" if y_abre and not objetivo.has("suelo") else y_abre + "Ver todo" if y_abre else ""]
		var an := Tema.ancho(txt)
		p = Vector2(clampf(p.x - an / 2.0, 6, 314 - an), clampf(p.y - 22, 26, 160)).floor()
		draw_rect(Rect2(p - Vector2(5, 0), Vector2(an + 10, 13)), Color(0.05, 0.035, 0.075, 0.92))
		draw_rect(Rect2(p - Vector2(5, 0), Vector2(1, 13)), Tema.SANGRE)
		Tema.escribe(self, Ajustes.tecla("actuar"), p, Tema.SANGRE)
		Tema.escribe(self, objetivo.nombre, p + Vector2(Tema.ancho(Ajustes.tecla("actuar") + "  "), 0), Tema.CLARO)
		if y_abre: var x0 := Tema.ancho(Ajustes.tecla("actuar") + "  " + objetivo.nombre); Tema.escribe(self, y_abre, p + Vector2(x0, 0), Tema.SANGRE); Tema.escribe(self, "Ver todo" if objetivo.has("suelo") else "Mirar dentro", p + Vector2(x0 + Tema.ancho(y_abre), 0), Tema.CLARO)

func _pelea() -> void:
	var yo := lid.yo; if yo == null: return
	if lid.rojo > 0.01: for k in 6: draw_rect(Rect2(Vector2(-90, -60) + Vector2(k, k) * 14, Vector2(500, 300) - Vector2(k, k) * 28), Color(0.55, 0.03, 0.06, lid.rojo * 0.34 * (1.0 - k / 6.0)), false, 14.0)
	if lid.en_la_calle: _senyas(Vector2(6, 28)); _aire(Juego.i.jugador.esfuerzo); _aviso_lid(); return      # en la calle nadie lleva barras encima: al otro se le nota en la cara
	_cuerpo(Vector2(8, 160), yo, "", 9); var r := lid.rival()
	if r == null: for c in lid.cuerpos: if c != yo: r = c
	if r: _cuerpo(Vector2(160 - 31, 8), r, r.ficha.nombre, 9)
	_aviso_lid()

func _aviso_lid() -> void:
	if primera and not Juego.i.ocupado: draw_rect(Rect2(159, 89, 2, 2), Color(0.9, 0.86, 0.8, 0.5))
	if lid.t_aviso > 0.0 and lid.aviso: var c := Tema.ORO; c.a = clampf(lid.t_aviso * 3.0, 0, 1); Tema.escribe(self, lid.aviso, Vector2(160 - Tema.ancho(lid.aviso) / 2.0, 116), c, null, 13, c.a >= 1)
	if Ajustes.valores.fps: Tema.escribe(self, "%d" % Engine.get_frames_per_second(), Vector2(292, 164), Tema.ORO)

func _cuerpo(p: Vector2, c: Combatiente, nombre: String, w: int) -> void:
	## Siete casillas, una por nivel de herida, y debajo el aire que le queda.
	if nombre: Tema.escribe(self, nombre, p + Vector2(31.5 - Tema.ancho(nombre) / 2.0, -5), Tema.HUESO); p.y += 9
	var s := Salud.de(c.ficha); var mal := [int(s.agravado) + int(s.letal), Salud.total(c.ficha)]
	for k in 7:
		var q := Rect2(p + Vector2(k * w, 0), Vector2(w - 1, 4)); draw_rect(q.grow(1), Color(0.05, 0.035, 0.075, 0.85)); draw_rect(q, Color("#b9ab8f"))
		for j in 2: var t := clampf((mal[1 - j] - k * 10) / 10.0, 0.0, 1.0); if t > 0.0: draw_rect(Rect2(q.position, Vector2(ceilf((w - 1) * t), 4)), Color("#4b3f52") if j == 0 else Color("#8a1622"))
	var a := clampf(c.aliento / c.aliento_max(), 0, 1); draw_rect(Rect2(p + Vector2(-1, 6), Vector2(7 * w + 1, 3)), Color(0.05, 0.035, 0.075, 0.85)); draw_rect(Rect2(p + Vector2(0, 7), Vector2(roundf((7 * w - 1) * a), 1)), Color("#8a2b3a") if a < 0.2 else Color("#c9b27a"))
	if nombre == "" and Salud.nivel(c.ficha) > 0: Tema.escribe(self, Salud.NOMBRES[Salud.nivel(c.ficha)], p + Vector2(7 * w + 6, -3), Tema.GRIS)

func _aire(e: Esfuerzo) -> void:
	## El aire que te queda: solo se ve cuando falta.
	var k := e.aliento / e.tope(); if k > 0.97: return
	var c := Color("#8a2b3a") if e.ahogado else Color("#c9b27a"); c.a = clampf((0.97 - k) * 12.0, 0.0, 0.9)
	draw_rect(Rect2(139, 173, 42, 3), Color(0.05, 0.035, 0.075, c.a * 0.9)); draw_rect(Rect2(140, 174, roundf(40 * k), 1), c)

const SIETE := [0x77, 0x24, 0x5d, 0x6d, 0x2e, 0x6b, 0x7b, 0x25, 0x7f, 0x6f]      # qué trazos enciende cada cifra
static func _cifra(l: CanvasItem, p: Vector2, n: int, c: Color) -> void:
	## Una cifra de reloj digital, de 9 por 17.
	var q := [Rect2(1, 0, 7, 2), Rect2(0, 1, 2, 7), Rect2(7, 1, 2, 7), Rect2(1, 8, 7, 2), Rect2(0, 9, 2, 7), Rect2(7, 9, 2, 7), Rect2(1, 15, 7, 2)]
	for k in 7: if SIETE[n] >> k & 1: l.draw_rect(Rect2(p + q[k].position, q[k].size), c)

func _reloj(de: Vector2) -> void:
	## La muñeca izquierda: la manga que lleves puesta, la piel y un reloj digital. A oscuras solo se ve la pantalla.
	var p := Partida.personaje; var a := Equipo.aspecto(p.aspecto, p.cosas); var l := 1.0 - 0.72 * Luces.ojos; var luz := func(c: Color, k: float) -> Color: return Color(c.r * k * l, c.g * k * l, c.b * k * l)
	var piel := Color(Persona3D.entero(a).piel); var tela := Color(a.camisa if a.torso in ["camisa", "camiseta"] else a.abrigo); var o := de + Vector2(0, 122)
	if a.torso == "camiseta": tela = piel
	for k in 3: var t: float = [0.72, 1.0, 1.16][k]; var h: Array = [[0, 50], [3, 38], [7, 14]][k]; draw_rect(Rect2(o + Vector2(0, h[0]), Vector2(34, h[1])), luz.call(tela, t)); draw_rect(Rect2(o + Vector2(34, h[0] + 6 - k), Vector2(74, maxf(4, h[1] - 12 + k * 2))), luz.call(piel, t))
	draw_rect(Rect2(o + Vector2(31, 0), Vector2(3, 50)), luz.call(tela, 0.55))      # el puño de la manga
	for k in 3: var m: Rect2 = [Rect2(104, 4, 22, 42), Rect2(104, 5, 25, 36), Rect2(104, 7, 23, 10)][k]; draw_rect(Rect2(o + m.position, m.size), luz.call(piel, [0.78, 0.98, 1.12][k]))      # el dorso de la mano y los nudillos
	for k in 3: draw_rect(Rect2(o + Vector2(117, 14 + k * 9), Vector2(12, 1)), luz.call(piel, 0.66))
	var g := Color("#23252e"); draw_rect(Rect2(o + Vector2(58, -3), Vector2(26, 56)), luz.call(g, 0.9)); draw_rect(Rect2(o + Vector2(61, -3), Vector2(20, 56)), luz.call(g, 1.25))      # la correa
	draw_rect(Rect2(o + Vector2(38, 2), Vector2(66, 46)), luz.call(g, 0.6)); draw_rect(Rect2(o + Vector2(39, 3), Vector2(64, 44)), luz.call(g, 1.5)); draw_rect(Rect2(o + Vector2(42, 6), Vector2(58, 38)), luz.call(g, 0.8))
	esfera(self, o + Vector2(44, 8))

static func esfera(c: CanvasItem, o: Vector2) -> void:
	## Lo que marca el reloj, de 54x34: aquí o en la muñeca de verdad (systems/vista3d/manos3d.gd).
	var tinta := Color("#1b211c"); c.draw_rect(Rect2(o, Vector2(54, 34)), Color("#a9b596").lerp(Color("#8fe0c0"), Luces.ojos))
	var h := Tiempo.hora_texto(); for k in 4: _cifra(c, o + Vector2([3, 14, 30, 41][k], 14), int(h[k + int(k > 1)]), tinta)
	if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5: c.draw_rect(Rect2(o + Vector2(26, 18), Vector2(2, 2)), tinta); c.draw_rect(Rect2(o + Vector2(26, 25), Vector2(2, 2)), tinta)
	var f := Tiempo.fecha_corta(); Tema.escribe(c, f, Vector2(roundf(o.x + 27 - Tema.ancho(f) / 2.0), o.y - 1), tinta, null, 13, false)

func _guia(g: Gps) -> void:
	## El móvil en la mano mientras sigues un camino. En primera persona se ve el de verdad (systems/vista3d/manos3d.gd).
	var r := Rect2(262, 92, 52, 84); draw_rect(r, Color("#0a0a12")); draw_rect(r.grow(-1), Color("#3a3d52")); draw_rect(r.grow(-2), Color("#14151f")); guia(self, g, Vector2(265, 97), Vector2(46, 77))

static func guia(c: CanvasItem, g: Gps, o: Vector2, t: Vector2) -> void:
	## Lo que te rodea, hacia dónde y cuánto falta.
	var v := Rect2(o, t - Vector2(0, 17)); var yo := Vector2(g.aqui()) + Vector2(0.5, 0.5); var d := g.datos(); var a := (yo - v.size / 2).round(); c.draw_rect(Rect2(o, t), Color("#14151f")); c.draw_rect(v, Color("#171a28")); var ver := Rect2(a, v.size).intersection(Rect2(d.region))
	c.draw_texture_rect_region(Plano.dibujo(d.id), Rect2(v.position + ver.position - a, ver.size), Rect2(ver.position - Vector2(d.origen), ver.size))
	var f := g.falta(); var dentro := v.grow(-1)
	for i in mini(f.size(), 90): var p := v.position + Vector2(f[i]) - a; if dentro.has_point(p): c.draw_rect(Rect2(p, Vector2(2, 2)), Color("#49a6ff"))
	var q := g.meta() - a + v.position
	if v.grow(-5).has_point(q - Vector2(0, 5)): Plano.chincheta(c, q)
	else: Plano.marca(c, q.clamp(v.position + Vector2(4, 4), v.end - Vector2(4, 4)), Color("#ff5a5c"), true)      # hacia dónde cae
	Plano.flecha(c, v.get_center(), Plano.rumbo())
	var m := "%d m" % g.metros(); Tema.escribe(c, m, Vector2(o.x + t.x / 2.0 - Tema.ancho(m) / 2.0, v.end.y + 2), Tema.CLARO)
