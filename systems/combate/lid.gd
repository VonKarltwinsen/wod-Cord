class_name Lid
extends Node
## Una pelea dentro de un mapa: une las reglas (rules/pelea.gd) con los cuerpos que se ven, el mando y la cámara. No decide nada de las heridas.
## Sirve para los duelos y servirá para la calle: quien la empieza dice quién entra y escucha «acaba».
signal acaba(bando: String)
signal cambia(saca: bool)         # en la calle el arma es una cosa de verdad: de moverla se encarga Pendencia
signal pierde(c: Combatiente)
const ANDAR := 3.6               # casillas por segundo con la guardia puesta
const CORRER := 6.6
var reglas := Pelea.new()
var yo: Combatiente
var cuerpos := {}                # Combatiente -> Actor
var cerebros: Array[Cerebro] = []
var lento := false               # el menú rápido está abierto: todo va despacio, pero va
var en_la_calle := false         # en la partida de verdad, no en un duelo
var parada := false              # en pausa
var sangre: Array = []           # manchas: [sitio, tamaño, cuándo]
var aviso := ""                  # una palabra en pantalla: «Parado», «Esquivado»…
var t_aviso := 0.0
var sacude := Vector2.ZERO       # lo que se mueve la cámara con un golpe, en radianes
var rojo := 0.0                  # el borde de la pantalla al recibir
var _freno := 0.0
var _remate := 0.0               # el golpe que acaba la pelea se ve despacio
var tiron := 0.0                 # lo que se cierra el campo de visión al dar de lleno, en grados
signal salpica(sitio: Vector2, hacia: Vector2, clase: String, cuanto: float)      # sangre o polvo por el aire; lo pinta cada vista
var _mantiene := -1.0            # segundos con el botón de pegar apretado
var _raton := 9.0                # segundos desde que se movió el ratón
var _fin := 0.0
var _bando := ""
var _vista: MapaVista

func _init(v: MapaVista) -> void: _vista = v; name = "Lid"; sangre = v.manchas().duplicate(); reglas.suceso.connect(_suceso); salpica.connect(v.salpica)

func entra(a: Actor, ficha: Dictionary, arma: String, bando: String, manda := false) -> Combatiente:
	var c := reglas.entra(Combatiente.new(ficha, arma, bando)); cuerpos[c] = a; a.lucha = c; c.pos = _sitio(a); c.rumbo = Vector2(Actor.DIR[a.mira])
	if manda: yo = c
	else: cerebros.append(Cerebro.new(c, hash(ficha.id) + Time.get_ticks_usec())); _vista.rivales[ficha.id] = a
	return c

func suelta() -> void:
	## Deja de mandar sobre todos; los cuerpos se quedan donde están.
	for c in cuerpos: if is_instance_valid(cuerpos[c]): cuerpos[c].lucha = null
	_vista.rivales.clear(); cuerpos.clear(); _tropieza.clear(); cerebros.clear(); yo = null

static func _sitio(a: Actor) -> Vector2: return (a._pos + Vector2(8, -5)) / 16.0
func rival() -> Combatiente: return reglas.rival(yo) if yo else null

func _process(d: float) -> void:
	t_aviso = maxf(0.0, t_aviso - d); sacude = sacude.lerp(Vector2.ZERO, minf(1.0, d * 9.0)); rojo = maxf(0.0, rojo - d * 1.6); tiron = lerpf(tiron, 0.0, minf(1.0, d * 7.0)); _raton += d
	if parada: return
	if _freno > 0.0: _freno -= d; return
	d = minf(d, 0.1) * (float(Pelea.tempo().camara_lenta) if lento else 1.0)
	if _remate > 0.0: _remate -= d; d *= float(Pelea.tempo().remate[0])
	if yo and not lento: _mando(d)
	for c in cerebros: c.piensa(d); _rodea(c.yo, d)
	var n := ceili(d / 0.02); for _i in n: reglas.paso(d / n)
	for c: Combatiente in cuerpos:
		var a: Actor = cuerpos[c]
		if not is_instance_valid(a): continue
		if c.estado == "fuera": c.quiere = c.rumbo
		var v := c.velocidad(CORRER if c == yo and _corre() else ANDAR) * 16.0
		if c.estado == "fuera": v = c.rumbo * CORRER * 16.0
		var va := c.empuje.length(); var choca := a.desliza(v, d); c.pos = _sitio(a)
		if choca and va > 2.6 and c.en_pie(): reglas.estampa(c)
		if choca and c != yo and c.en_pie(): _tropieza[c] = 1.5
		if c.estado == "fuera" and choca: c.rumbo = c.rumbo.rotated(1.1)
		if c.en_pie() or c.estado == "fuera": a.mira = ("derecha" if c.rumbo.x > 0 else "izquierda") if absf(c.rumbo.x) > absf(c.rumbo.y) else ("abajo" if c.rumbo.y > 0 else "arriba")
	if reglas.acabada:
		_fin += d
		if _fin > 1.6 and _fin < 90.0: _fin = 99.0; acaba.emit(_bando)

var _tropieza := {}              # quien ha dado contra algo -> segundos que lleva buscando por dónde rodearlo
func _rodea(c: Combatiente, d: float) -> void:
	## Si entre él y tú hay un seto o un banco, da la vuelta en vez de empujar contra él para siempre.
	if not _tropieza.has(c): return
	_tropieza[c] -= d; var a: Actor = cuerpos.get(c); var r := reglas.rival(c)
	if _tropieza[c] <= 0.0 or not is_instance_valid(a) or r == null or not is_instance_valid(cuerpos.get(r)): _tropieza.erase(c); return
	if c.quiere.dot(r.pos - c.pos) <= 0.0: return           # no quiere acercarse: se aparta
	var ve := r.pos - c.pos; var n := ceili(ve.length() * 4.0); var claro := true
	var lado := ve.orthogonal().normalized() * 0.42          # que quepa el cuerpo, no solo la mirada
	for i in n: for k: float in [-1.0, 1.0]: claro = claro and _vista.datos.pisable(Vector2i((c.pos + lado * k + ve * (float(i) / n)).floor()))
	if claro: return
	var por := _vista.datos.camino(Vector2i(c.pos.floor()), Vector2i(r.pos.floor()), true)
	if por.size() < 3: return
	_tropieza[c] = maxf(_tropieza[c], 0.5); c.quiere = (Vector2(por[1]) + Vector2(0.5, 0.5) - c.pos).normalized()

func _corre() -> bool: return Input.is_action_pressed("correr") and yo.estado == "libre"

func _mando(d: float) -> void:
	if not yo.en_pie(): yo.quiere = Vector2.ZERO; return
	var ojos := Juego.i.ojos; var r := rival(); yo.quiere = ojos.empuje() if ojos.activa else Input.get_vector("izquierda", "derecha", "arriba", "abajo", 0.25)
	if ojos.activa:
		if r and _raton > 0.5 and absf(Input.get_axis("giro_der", "giro_izq")) < 0.2:      # sin tocar la vista, se acompaña al rival
			var q := r.pos - yo.pos; var hacia := atan2(-q.x, -q.y); var falta := angle_difference(ojos.giro, hacia)
			if absf(falta) < 2.2: ojos.giro += falta * minf(1.0, d * 5.0)
			ojos.alza = lerpf(ojos.alza, -0.06, minf(1.0, d * 2.0))
		yo.rumbo = ojos.rumbo()
	elif r and yo.estado in ["libre", "bloquea", "prepara"]: yo.rumbo = (r.pos - yo.pos).normalized() if r.pos.distance_to(yo.pos) > 0.05 else yo.rumbo
	elif yo.quiere and yo.estado == "libre": yo.rumbo = yo.quiere.normalized()
	if _mantiene >= 0.0:
		_mantiene += d
		if _mantiene > 0.20: _mantiene = -1.0; yo.bloquea(false); yo.pide("fuerte")
	yo.bloquea(Input.is_action_pressed("cubrirse"))

func atiende(e: InputEvent) -> bool:
	## Pulsaciones durante la pelea. Devuelve true si eran para ella.
	if e is InputEventMouseMotion: _raton = 0.0; return false
	if yo == null or lento or not yo.en_pie(): return false
	if e.is_action_pressed("pegar") and not e.is_echo(): _mantiene = 0.0; return true
	if e.is_action_released("pegar"):
		if _mantiene >= 0.0: _mantiene = -1.0; yo.bloquea(false); yo.pide("rapido")
		return true
	if e.is_action_pressed("saltar") and not e.is_echo(): yo.pide("esquiva", yo.quiere if yo.quiere.length() > 0.3 else -yo.rumbo); return true
	return e.is_action("pegar") or e.is_action("cubrirse")

# --- el menú rápido: lo que no es pegar ---
var guardada := ""               # el arma que tienes y no llevas en la mano
func ideas() -> Array:
	var r := [{"t": "Seguir", "id": ""}]
	if yo.arma != "punos": r.append({"t": "Soltar: " + str(yo.datos_arma().nombre).to_lower(), "id": "guarda"})
	elif guardada: r.append({"t": "Sacar: " + str(Catalogo.ficha("arma", guardada).nombre).to_lower(), "id": "saca"})
	r.append({"t": "Decirle que pare", "id": "para"}); r.append({"t": "Rendirte", "id": "rinde"}); return r

func idea(k: String) -> void:
	if yo == null or not yo.en_pie(): return
	match k:
		"guarda", "saca":
			_tarda(0.45 if k == "guarda" else 0.6)
			if en_la_calle: cambia.emit(k == "saca"); return
			var a := yo.arma; yo.arma = "punos" if k == "guarda" else guardada; guardada = a if k == "guarda" else ""; _viste(yo)
		"rinde": yo.deja("rendido")
		"para":
			var r := rival(); if r == null: return
			var i: int = reglas.gente.find(r); var ce: Cerebro = cerebros.filter(func(c: Cerebro) -> bool: return c.yo == r)[0]; _tarda(0.4)
			if i >= 0 and ce.cede(yo): r.deja("rendido"); di("«Vale. Vale. Ya está.»")
			else: di(["«Ahora pares tú.»", "«Ni hablar.»", "«Haberlo pensado antes.»"][randi() % 3])

func _tarda(s: float) -> void:
	## Cambiar de mano o hablar lleva un momento, y en ese momento te pueden dar.
	yo.golpe = ""; yo.pon("ocupado", s)
func _viste(c: Combatiente) -> void: if cuerpos.has(c) and is_instance_valid(cuerpos[c]): cuerpos[c].aspecto = Duelos.vestido(c.ficha, c.arma)

func di(t: String) -> void: aviso = t; t_aviso = 0.8

func _suceso(que: String, q: Dictionary) -> void:
	var mio: bool = q.get("a") == yo; var de_mi: bool = q.get("de") == yo; var p: Array = Pelea.tempo().pausa_impacto; var p_remate: Array = Pelea.tempo().remate
	if q.get("a") and cuerpos.has(q.a) and is_instance_valid(cuerpos[q.a]): cuerpos[q.a].senyales = Salud.aspecto(q.a.ficha, reglas.minuto); cuerpos[q.a].andares = Salud.andares(q.a.ficha)
	match que:
		"prepara": Sonido.suena("aire", -24 if q.golpe == "rapido" else -18, 1.15 if q.golpe == "rapido" else 0.8)
		"esquivado": if mio: di("Esquivado")
		"parada": Sonido.suena("bloqueo", -6, 1.3); _freno = p[1]; _vibra(0.5, 0.2, 0.1); di("Parado" if mio else "Te lo para" if de_mi else "")
		"bloqueado":
			Sonido.suena("bloqueo", -9); _freno = p[0]
			salpica.emit(q.a.pos, q.a.rumbo, "polvo", 0.3)
			if mio: sacude += _mueve(Vector2(0.012, 0.02)); _vibra(0.3, 0.1, 0.08)
		"guardia_rota": Sonido.suena("bloqueo", -4, 0.7); di("Guardia rota")
		"desarma": Sonido.suena("cadena", -10, 1.4); di("Le quitas el arma" if mio else "Te quita el arma" if de_mi else ""); _tira_arma(q.de)
		"sangra": salpica.emit(q.a.pos, Vector2.ZERO, "sangre", 0.10); _mancha(q.a.pos, 0.05 + 0.08 * randf())
		"golpe", "estampado":
			var fuerte: bool = que == "estampado" or q.golpe == "fuerte"; var corta: bool = que == "golpe" and Catalogo.ficha("arma", q.arma).danyo == "letal"; Sonido.suena("punyalada" if corta else "golpe_gordo" if fuerte else "golpe_seco", -3 if fuerte else -7, randf_range(0.92, 1.08)); _freno = p[1] if fuerte or corta else p[0]; var hacia: Vector2 = -q.a.dolor if que == "golpe" else q.a.rumbo; salpica.emit(q.a.pos, hacia, "sangre" if corta or Salud.nivel(q.a.ficha) >= 3 else "polvo", 1.0 if fuerte or corta else 0.5)
			if corta or Salud.nivel(q.a.ficha) >= 4: _mancha(q.a.pos, 0.10 if not fuerte else 0.2)
			if mio: rojo = minf(1.0, rojo + (0.9 if fuerte or corta else 0.5)); sacude += _mueve(Vector2(randf_range(0.04, 0.07) * (1 if randf() < 0.5 else -1), 0.10) if fuerte else Vector2(randf_range(-0.04, 0.04), 0.045)); _vibra(0.7, 1.0 if fuerte else 0.5, 0.28 if fuerte else 0.15)
			elif de_mi: sacude += _mueve(Vector2(0.01, -0.03) if fuerte else Vector2(0, -0.014)); tiron = (7.0 if fuerte else 3.5) * (1.0 if Ajustes.valores.sacudida else 0.4); _vibra(0.4, 0.6 if fuerte else 0.2, 0.14 if fuerte else 0.08)
			if que == "estampado" and not mio: di("Contra la pared")
			if q.get("derriba", false): get_tree().create_timer(0.5, false).timeout.connect(Sonido.suena.bind("cae_cuerpo", -6, randf_range(0.9, 1.05)))
		"cae", "muere": _remate = float(p_remate[1]) * float(p_remate[0]); Sonido.suena("cae_cuerpo", -3, 0.85); _vibra(0.8, 1.0, 0.4)
		"fin": _bando = q.bando

func _mueve(v: Vector2) -> Vector2: return v if Ajustes.valores.sacudida else v * 0.3      # a quien le maree, casi nada

func _vibra(fino: float, gordo: float, s: float) -> void:
	if Ajustes.valores.vibra: for m in Input.get_connected_joypads(): Input.start_joy_vibration(m, fino, gordo, s)

func _tira_arma(c: Combatiente) -> void:
	## La navaja que le quitan a uno deja de estar en su mano.
	if en_la_calle: pierde.emit(c); return
	c.arma = "punos"; _viste(c); if c == yo: guardada = ""

func _mancha(p: Vector2, r: float) -> void:
	for _i in randi_range(2, 4): sangre.append([p + Vector2(randf_range(-0.45, 0.45), randf_range(-0.4, 0.4)), r * randf_range(0.35, 1.0)])
	if sangre.size() > 60: sangre = sangre.slice(-60)
	_vista.manchar(sangre)
