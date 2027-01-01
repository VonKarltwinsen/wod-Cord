class_name Oidas
extends Control
## Lo que se oye al pasar: dos vecinos que hablan cerca de ti, o uno solo con el móvil. Se lee abajo, sin parar el juego.
const CERCA := 5                 # casillas a las que se entiende lo que dicen
const ESPERA := [25.0, 60.0]     # segundos entre una cosa oída y la siguiente
var _cola := []                  # [texto, color]
var _t := 0.0
var _falta := 12.0
var _quien: Actor

static var i: Oidas

static func dice(a: Actor, l: Array) -> void:
	## Alguien grita: se calla lo demás.
	if i and Juego.i.jugador and i._lejos(a) <= 14: i._cola.clear(); i._empieza(a, l); i._grito = true
var _grito := false              # a gritos se entiende de más lejos

func _ready() -> void:
	i = self
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE

func _process(d: float) -> void:
	var j := Juego.i
	if j.ocupado or j.vista == null: _cola.clear(); queue_redraw(); return
	if _cola:
		_t -= d
		if _t <= 0.0 or not is_instance_valid(_quien) or _lejos(_quien) > (16 if _grito else CERCA + 3):      # te alejas: te quedas sin el final
			if _t <= 0.0: _cola.pop_front()
			else: _cola.clear()
			if _cola: _t = _dura(_cola[0][0])
		queue_redraw(); return
	_falta -= d
	if _falta > 0.0: return
	_falta = randf_range(ESPERA[0], ESPERA[1]); _buscar()

func _lejos(a: Actor) -> int:
	var c := (a.casilla - Juego.i.jugador.actor.casilla).abs(); return maxi(c.x, c.y)

func _dura(t: String) -> float: return 1.6 + t.length() * 0.055

func _buscar() -> void:
	var cerca := []
	for v in Juego.i.vista.vecinos.values(): if _lejos(v) <= CERCA: cerca.append(v)
	for a in cerca:
		for b in cerca:
			if a == b or maxi(absi(a.casilla.x - b.casilla.x), absi(a.casilla.y - b.casilla.y)) > 3: continue
			_empieza(a, Charla.elegir("oida", a.ficha_id)); return
	if cerca: _empieza(cerca[0], Charla.elegir("al_pasar", cerca[0].ficha_id))

func _empieza(a: Actor, l: Array) -> void:
	_quien = a; _grito = false
	for k in l.size(): _cola.append([Narrativa.texto(l[k]), Tema.HUESO if k % 2 == 0 else Tema.ORO])
	if _cola: _t = _dura(_cola[0][0])

func _draw() -> void:
	if _cola.is_empty(): return
	var l := Tema.lineas(_cola[0][0], 240)
	for n in l.size():
		var w := Tema.ancho(l[n]); var p := Vector2(160 - w / 2.0, 158 - (l.size() - 1 - n) * 13).floor()
		draw_rect(Rect2(p - Vector2(4, 0), Vector2(w + 8, 13)), Color(0.05, 0.035, 0.075, 0.8)); Tema.escribe(self, l[n], p, _cola[0][1])
