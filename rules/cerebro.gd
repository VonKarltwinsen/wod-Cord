class_name Cerebro
## Pelea por alguien que no es el jugador. Ve lo mismo que vería una persona, y con retraso: cuanto más listo y más curtido, menos tarda en reaccionar.
## «temple» (1 a 5): lo que aguanta antes de huir o rendirse. «genio» (1 a 5): las ganas que tiene de atacar.
var yo: Combatiente
var azar := RandomNumberGenerator.new()
var temple := 3
var genio := 3
var _visto: Array = []               # [cuándo, estado, golpe] del rival
var _sabe := ["libre", ""]           # lo último de lo que se ha dado cuenta
var _decide := 0.0
var _ronda := 1.0                    # hacia qué lado da vueltas
var _bloquea := 0.0
var _antes := ""

func _init(c: Combatiente, semilla := 1) -> void:
	yo = c; azar.seed = semilla; temple = int(c.ficha.get("temple", 3)); genio = int(c.ficha.get("genio", 3)); _decide = azar.randf_range(0.4, 1.0)

func reaccion() -> float: return clampf(0.46 - 0.045 * int(yo.ficha.atributos.astucia) - 0.03 * yo.hab("pelea") + 0.03 * Salud.torpeza(yo.ficha), 0.16, 0.6)

func piensa(d: float) -> void:
	if not yo.en_pie(): yo.quiere = Vector2.ZERO; return
	var r := yo.pelea.rival(yo)
	if r == null: yo.quiere = Vector2.ZERO; yo.bloquea(false); return
	var ve := r.pos - yo.pos; var lejos := ve.length(); var dir := ve / maxf(lejos, 0.01)
	if yo.estado in ["libre", "bloquea", "prepara"]: yo.rumbo = yo.rumbo.slerp(dir, minf(1.0, d * 9.0)).normalized() if yo.rumbo.dot(dir) > -0.98 else dir
	_mira(r); _decide -= d; _bloquea -= d
	if _bloquea <= 0.0 and yo.estado == "bloquea": yo.bloquea(false)
	if _miedo(r, dir): return
	var mio := yo.alcance(); var suyo := r.alcance(); var flojo := yo.aliento < yo.aliento_max() * 0.28
	# andar: entrar y salir de distancia, siempre un poco de lado
	var ideal := maxf(mio, suyo) + 0.55 if flojo or _decide > 0.25 else mio - 0.25
	var v := dir * clampf((lejos - ideal) * 2.5, -0.8, 1.0) + Vector2(-dir.y, dir.x) * _ronda * 0.35
	yo.quiere = v.limit_length(1.0)
	if _sabe[0] != _antes:
		_antes = _sabe[0]
		if _sabe[0] == "prepara" and lejos < suyo + 0.9: _defiende(r, dir, flojo); return
		if _sabe[0] in ["recupera", "aturdido"] and lejos < mio + 0.5 and not flojo and azar.randf() < 0.45 + 0.08 * yo.hab("pelea"): yo.bloquea(false); yo.pide("fuerte" if _sabe[0] == "aturdido" else "rapido"); _decide = azar.randf_range(0.5, 1.0); return
	if _decide <= 0.0 and lejos < mio - 0.02 and yo.estado == "libre":
		yo.pide("fuerte" if azar.randf() < 0.28 + (0.25 if _sabe[0] == "bloquea" else 0.0) else "rapido"); _descansa()
	elif _decide < -2.5: _descansa()

func _descansa() -> void:
	_decide = azar.randf_range(0.55, 1.7) * (1.5 - 0.16 * genio); var r := yo.pelea.rival(yo)
	if r and r.arma == "punos" and yo.datos_arma().danyo == "letal": _decide *= 0.6      # con la navaja en la mano y el otro sin nada, no hay por qué esperar
	if azar.randf() < 0.35: _ronda = -_ronda

func _mira(r: Combatiente) -> void:
	_visto.append([yo.pelea.t, r.estado, r.golpe]); var tarda := reaccion()
	while _visto.size() > 1 and yo.pelea.t - _visto[0][0] >= tarda: var q: Array = _visto.pop_front(); _sabe = [q[1], q[2]]

func _defiende(_r: Combatiente, dir: Vector2, flojo: bool) -> void:
	if azar.randf() > 0.30 + 0.07 * int(yo.ficha.atributos.astucia) + 0.09 * yo.hab("pelea"): return      # no lo ha visto venir
	if (_sabe[1] == "fuerte" or yo.pelea.rival(yo).datos_arma().danyo == "letal") and not flojo and azar.randf() < 0.3 + 0.1 * yo.hab("atletismo"):
		yo.bloquea(false); yo.pide("esquiva", -dir + Vector2(-dir.y, dir.x) * _ronda * azar.randf_range(0.3, 1.6))
	else: yo.bloquea(true); _bloquea = azar.randf_range(0.45, 0.9)

func cede(ante: Combatiente) -> bool:
	## ¿Lo deja si se lo piden? Quien va perdiendo y tiene poco temple, sí; quien va ganando, no.
	var n := Salud.nivel(yo.ficha); return n >= 1 + temple / 2 and n >= Salud.nivel(ante.ficha) and azar.randf() < 0.35 + 0.12 * (n - temple) + 0.05 * (int(ante.ficha.atributos.manipulacion) - 2)

func _miedo(r: Combatiente, dir: Vector2) -> bool:
	## Casi nadie pelea hasta caer: cuando va perdiendo de largo, se rinde o echa a correr.
	var n := Salud.nivel(yo.ficha); var suyo := Salud.nivel(r.ficha)
	var filo: bool = r.datos_arma().danyo == "letal" and yo.arma == "punos"
	if n < (1 + temple / 2 if filo else 2 + temple) or n <= suyo: return false
	yo.quiere = -dir
	if r.pos.distance_to(yo.pos) > 5.0: yo.deja("fuera")
	elif n >= 5 or _decide < -1.0: yo.deja("rendido")
	return true
