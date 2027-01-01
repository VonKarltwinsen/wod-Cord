class_name Pendencia
extends Node
## Una pelea en la partida de verdad. Empieza cuando quien juega sube la guardia y se acaba sola cuando ya no hay con quién. Lid mueve los cuerpos y
## rules/ decide los golpes; aquí está lo que lo convierte en algo que pasa en una calle: quién planta cara, quién corre, quién mira, quién llama,
## y lo que queda después (heridas, recuerdos, la patrulla).
const ALCANZA := 2.1             # casillas a las que alguien se da por atacado
const SE_ENTERAN := 13           # y a las que lo ve quien pasa
const CALMA := 3.5               # segundos sin nada que hacer hasta bajar las manos
const CORRE := 104.0             # píxeles por segundo de quien huye
const MAX_TESTIGOS := 8
const HECHOS := ["", "amenaza", "empujon", "golpe", "paliza", "muerte"]      # de menos a más
var lid: Lid
var _j: Juego
var _v: MapaVista
var _calma := 0.0
var _caido := 0.0
var _hechos := {}                # id -> lo peor que se le ha hecho, según HECHOS
var _papel := {}                 # id -> {a, que, t, hacia}: los que no pelean y reaccionan; sigue un rato después de la pelea
var _planes := {}                # Combatiente -> [lo que va a hacer, segundos que tarda]
var _alerta := 0                 # 0, nadie se ha enterado; 1, hay pelea; 2, hay un arma o alguien en el suelo
var _llaman := 0
var _habla := 0.0                # para que no griten todos a la vez
var _az := RandomNumberGenerator.new()

func _init(j: Juego) -> void: _j = j; name = "Pendencia"

func activa() -> bool: return lid != null

func empieza() -> void:
	## Subes la guardia. Todavía no ha pasado nada.
	if lid or _j.lid or _j.vista == null or _j.jugador == null or _j.jugador.actor.caido or Partida.suelta: return
	var a := _j.jugador.actor; if a.esfuerzo.en_aire: return
	if a.accion: a.accion.suelta(); a.accion = null
	_v = _j.vista; _calma = 0.0; _caido = 0.0; _alerta = 0; _llaman = 0; _hechos.clear(); _planes.clear(); _az.seed = hash([Partida.mundo.semilla, Tiempo.minuto, a.casilla])
	lid = Lid.new(_v); lid.en_la_calle = true; lid.reglas.sin_fin = true; lid.reglas.minuto = Tiempo.minuto; add_child(lid); var p := Partida.personaje
	lid.entra(a, p, arma_en_mano(p.cosas), "tu", true); lid.guardada = arma_guardada(p.cosas); lid.yo.aliento = minf(lid.yo.aliento_max(), a.esfuerzo.aliento / a.esfuerzo.tope() * lid.yo.aliento_max())
	lid.reglas.suceso.connect(_suceso); lid.cambia.connect(_cambia_arma); lid.pierde.connect(_pierde_arma); _j.lid = lid; _j.hud.lid = lid; Tiempo.a_ritmo_real = true

static func arma_en_mano(cosas: Dictionary) -> String:
	for c: Dictionary in cosas.manos: if Equipo.clase(c).has("arma"): return Equipo.clase(c).arma
	return "punos"

static func arma_guardada(cosas: Dictionary) -> String:
	for s in Equipo.sitios(cosas): if not s.manos: for c: Dictionary in s.lista: if Equipo.clase(c).has("arma"): return Equipo.clase(c).arma
	return ""

func _fila_arma(t: Trasiego, en_mano: bool) -> Dictionary:
	for f: Dictionary in t.mias(): if f.has("c") and Equipo.clase(f.c).has("arma") and f.get("mano", false) == en_mano: return f
	return {}

func _cambia_arma(saca: bool) -> void:
	## Lo del menú rápido, con la cosa de verdad: de la mano al bolsillo o al revés.
	var p := Partida.personaje; var t := Trasiego.new(p.cosas, _v.datos.id, _j.jugador.actor.casilla); var f := _fila_arma(t, not saca)
	if f: var dice := t.a_mano(f) if saca else t.guarda(f); if not _fila_arma(t, not saca).is_empty() and saca: lid.di(dice)
	lid.yo.arma = arma_en_mano(p.cosas); lid.guardada = arma_guardada(p.cosas); _j.jugador.actor.aspecto = Equipo.aspecto(p.aspecto, p.cosas)
	if saca and lid.yo.arma != "punos": _alarma(2 if lid.yo.datos_arma().danyo == "letal" else 1)

func _pierde_arma(c: Combatiente) -> void:
	## Te la quitan de la mano: cae al suelo, a la vista de todos.
	var a: Actor = lid.cuerpos[c]; var t := Trasiego.new(Partida.personaje.cosas if c == lid.yo else Objetos.de(c.id), _v.datos.id, a.casilla); var f := _fila_arma(t, true)
	if f: t.suelta(f) if c == lid.yo else _tira(c.id, t, f, a)
	_viste(c)

func _tira(id: String, t: Trasiego, f: Dictionary, a: Actor) -> String:
	var m := Equipo.manos(t.yo); var c := Equipo.saca(m, f.c); Objetos.lleva(id, t.yo); Objetos.deja(_v.datos.id, a.casilla, c); return ""

func _viste(c: Combatiente) -> void:
	var a: Actor = lid.cuerpos[c]; if is_instance_valid(a): a.aspecto = Equipo.aspecto(Partida.personaje.aspecto, Partida.personaje.cosas) if c == lid.yo else Objetos.aspecto(c.id)

# --- quién entra y cómo se lo toma ---
func se_puede(id: String) -> bool: return Vida.edad(id) >= 18      # a un crío no se le levanta la mano, y a quien no se sabe si lo es, tampoco

func ficha(id: String) -> Dictionary:
	var f := Cuerpos.ficha(id); f.merge(Temperamento.de(f, Voces.conducta(id), Voces.tipo(id)), true); return f

func mete(a: Actor, defiende := false) -> Combatiente:
	## Alguien pasa de estar en la calle a estar en la pelea.
	var id := a.ficha_id; if id == "" or not se_puede(id) or _v.rivales.has(id) or not Cuerpos.estado(id) == "bien": return null
	_papel.erase(id); Quehacer.suelta(a); a.accion = null; a.mandado = false; a.quieto = false; a.moviendo = false; _v.vecinos.erase(id)
	var f := ficha(id); var cosas := Objetos.de(id); var arma := arma_en_mano(cosas); var guarda := arma_guardada(cosas); var c := lid.entra(a, f, arma, "contra"); a.encara(_j.jugador.actor); c.rumbo = (lid.yo.pos - c.pos).normalized()
	var mata: bool = lid.yo.datos_arma().danyo == "letal"; var hace := "pelea" if defiende else Temperamento.ante(f, mata, arma != "punos" or guarda != "", Voces.tipo(id), _az.randf())
	if hace == "pelea" and guarda and arma == "punos" and (mata or int(f.genio) >= 4): _planes[c] = ["saca", 0.9]
	elif hace != "pelea": _planes[c] = [hace, 0.35 + lid.cerebros[-1].reaccion()]
	grita(a, "grito_defiende" if defiende else {"pelea": "grito_pelea", "huye": "grito_huye", "suplica": "grito_suplica"}[hace], true); return c

func _embiste() -> void:
	## Has soltado el brazo: a quien tengas delante le va la cosa contigo.
	var yo := lid.yo; var mejor: Actor = null; var cerca := ALCANZA
	for v: Actor in _v.vecinos.values():
		var r := Lid._sitio(v) - yo.pos; var l := r.length()
		if l < cerca and (l < 0.4 or r.normalized().dot(yo.rumbo) > 0.6) and v.caido == "" and se_puede(v.ficha_id): mejor = v; cerca = l
	if mejor and (lid.rival() == null or lid.rival().pos.distance_to(yo.pos) > cerca): _apunta_hecho(mejor.ficha_id, 1); mete(mejor)

func _apunta_hecho(id: String, n: int) -> void: _hechos[id] = maxi(int(_hechos.get(id, 0)), n)

func _suceso(que: String, q: Dictionary) -> void:
	var mio: bool = q.get("de") == lid.yo; var a: Combatiente = q.get("a")
	match que:
		"prepara": if mio: _embiste(); _alarma(2 if lid.yo.datos_arma().danyo == "letal" and lid.rival() else 1 if lid.rival() else 0)
		"bloqueado", "esquivado": if mio: _apunta_hecho(a.id, 2)
		"golpe":
			if mio: _apunta_hecho(a.id, 4 if Salud.nivel(a.ficha) >= 4 else 3)
			elif a == lid.yo: _j.cuerpo.arma = q.arma
			if mio and a.estado == "rendido" and _az.randf() < 0.6: _planes[a] = ["huye", 0.5]      # se había entregado
		"cae", "muere":
			if a == null or a == lid.yo: return
			if _hechos.has(a.id): _apunta_hecho(a.id, 5 if que == "muere" else 4)
			_alarma(2); _papel_cae()

func _papel_cae() -> void:
	for id: String in _papel: if _papel[id].que in ["mira", "graba", "grita"]: grita(_papel[id].a, "grito_cae"); return

# --- los que están alrededor ---
func _alarma(n: int) -> void:
	if n <= _alerta: return
	_alerta = n; var yo := _j.jugador.actor; var p: String = Partida.personaje.id; var contra := lid.rival(); var defienden := lid.reglas.rivales(lid.yo).size() - 1
	for v: Actor in _v.vecinos.values():
		if v.caido or v.lucha or maxi(absi(v.casilla.x - yo.casilla.x), absi(v.casilla.y - yo.casilla.y)) > SE_ENTERAN: continue
		var id := v.ficha_id; var ya: String = _papel[id].que if _papel.has(id) else ""
		if ya in ["huye", "llama", "para"]: continue
		var lazo := "tuyo" if Poblacion.relacion(id, p, "afecto") >= 30 else "suyo" if contra and Quehacer._se_conocen(id, contra.id) else ""
		var que := Temperamento.testigo(ficha(id), lazo, n >= 2, Voces.tipo(id), _az.randf())
		if que == "defiende" and (defienden >= 2 or not se_puede(id)): que = "grita"
		if que == "defiende": defienden += 1
		if que == "llama":
			if _llaman >= 2: que = "mira"
			else: _llaman += 1
		_da_papel(v, que)

func _da_papel(a: Actor, que: String) -> void:
	Quehacer.suelta(a); a.accion = null; a.moviendo = false; a.mandado = true; a.encara(_j.jugador.actor)
	_papel[a.ficha_id] = {"a": a, "que": que, "t": -_az.randf_range(0.15, 0.9), "hacia": Vector2.ZERO, "hecho": false}

func grita(a: Actor, clase: String, ya := false) -> void:
	if not is_instance_valid(a) or (_habla > 0.0 and not ya): return
	_habla = 2.2; Oidas.dice(a, Charla.elegir(clase, a.ficha_id))

func _mueve_papeles(d: float) -> void:
	var yo := _j.jugador.actor if _j.jugador else null
	for id: String in _papel.keys():
		var x: Dictionary = _papel[id]
		if not is_instance_valid(x.a) or x.a.is_queued_for_deletion() or yo == null or x.a.mapa != _j.vista: _papel.erase(id); continue
		var a: Actor = x.a; x.t += d; if x.t < 0.0: continue
		var r := Lid._sitio(a) - Lid._sitio(yo); var lejos := r.length(); var va := Vector2.ZERO
		match x.que:
			"huye":
				if x.hacia == Vector2.ZERO: x.hacia = r.normalized() if lejos > 0.1 else Vector2.RIGHT; grita(a, "grito_huye")
				va = x.hacia * CORRE
				if x.t > 9.0 or _v._lejos(a.casilla): _devuelve(id, x.t > 9.0 and x.get("marcado", false)); continue
			"para":
				if lejos > 2.2 and x.t < 8.0: va = -r.normalized() * 78.0
				elif not x.hecho: x.hecho = true; grita(a, "grito_amigo", true)
			"defiende":
				if lid == null: _devuelve(id); continue
				if x.t > 0.5: mete(a, true); continue
			"llama":
				if not x.hecho and a.accion == null: a.hace("hablar"); grita(a, "grito_llama")
				if not x.hecho and x.t > 4.5: x.hecho = true; _avisan()
			"graba": if a.accion == null and x.t < 20.0: a.hace("movil")
			"grita": if not x.hecho and x.t > 0.3 + absf(float(hash(id) % 100)) / 40.0: x.hecho = true; grita(a, "grito_testigo")
		if va:
			if a.desliza(va, d): x.hacia = x.hacia.rotated(1.1)
			a.mira = ("derecha" if va.x > 0 else "izquierda") if absf(va.x) > absf(va.y) else ("abajo" if va.y > 0 else "arriba")
		else:
			a.moviendo = false; a._vel = Vector2.ZERO; a.encara(yo)
			if lid and lejos < 2.6 and x.que != "para": x.que = "huye"; x.t = 0.0; x.hacia = r.normalized() if lejos > 0.1 else Vector2.RIGHT      # se le ha venido encima
		if lid == null and x.que != "huye" and x.t > 3.0: x.fuera = x.get("fuera", 0.0) + d; if x.fuera > 5.0: _devuelve(id)

func _devuelve(id: String, a_casa := false) -> void:
	## Sigue con su vida, desde donde esté.
	var a: Actor = _papel[id].a; _papel.erase(id)
	if not is_instance_valid(a): return
	a.suelta_mando(); if a.accion: a.accion.suelta()
	if a_casa: Poblacion.desviar(id, {"lugar": "casa", "hace": "reponerse", "casilla": [0, 0]}, Tiempo.minuto + 180)

func _avisan() -> void:
	## La llamada está hecha. Tienes lo que tarden.
	if not _v.fuera or Partida.mundo.has("patrulla"): return
	var c := _j.jugador.actor.casilla; Partida.mundo.patrulla = {"cuando": Tiempo.minuto + _az.randi_range(8, 18), "lugar": _v.datos.id, "casilla": [c.x, c.y], "grave": _alerta >= 2}

# --- segundo a segundo ---
func _process(d: float) -> void:
	_habla = maxf(0.0, _habla - d)
	if _j.ocupado or _j.vista == null: return
	d = minf(d, 0.1); _mueve_papeles(d)
	if lid == null: return
	if not is_instance_valid(_v) or _v != _j.vista: _suelta(); return
	lid.reglas.minuto = Tiempo.minuto; var yo := lid.yo
	for c: Combatiente in _planes.keys():
		_planes[c][1] -= d; if _planes[c][1] > 0.0: continue
		var que: String = _planes[c][0]; _planes.erase(c); var a: Actor = lid.cuerpos.get(c); if not is_instance_valid(a) or c.estado in ["caido", "fuera"]: continue
		match que:
			"huye": c.estado = "libre"; c.rumbo = (c.pos - yo.pos).normalized() if c.pos.distance_to(yo.pos) > 0.05 else Vector2.RIGHT; c.deja("fuera")
			"suplica": c.deja("rendido")
			"saca": _saca_el_otro(c)
	for c: Combatiente in lid.cuerpos.keys():
		if c == yo: continue
		if c.estado == "fuera" and _v._lejos(lid.cuerpos[c].casilla): _sale(c)
		elif c.estado == "rendido" and c.t_estado > 4.0 and c.pos.distance_to(yo.pos) > 2.5 and not _planes.has(c): _planes[c] = ["huye", 0.1]
	var hay := lid.reglas.rivales(yo).any(func(c: Combatiente) -> bool: return c.pos.distance_to(yo.pos) < 16.0)
	_calma = 0.0 if hay or yo.estado != "libre" or Input.is_action_pressed("cubrirse") else _calma + d
	_caido = _caido + d if not yo.en_pie() else 0.0
	if _calma > CALMA or _caido > 1.8: acaba()

func _saca_el_otro(c: Combatiente) -> void:
	var cosas := Objetos.de(c.id).duplicate(true); var t := Trasiego.new(cosas, _v.datos.id, lid.cuerpos[c].casilla); var f := _fila_arma(t, false); if f.is_empty() or not c.en_pie(): return
	t.a_mano(f); Objetos.lleva(c.id, cosas); c.arma = arma_en_mano(cosas); if c.arma != "punos": c.golpe = ""; c.pon("ocupado", 0.5); _viste(c); Sonido.suena("cadena", -14, 1.6); _alarma(2)

# --- lo que queda ---
func acaba() -> void:
	## Bajas las manos, o te las han bajado.
	if lid == null: return
	for c: Combatiente in lid.cuerpos.keys(): if c != lid.yo: _sale(c)
	_suelta()

func _testigos(menos: String) -> Array:
	var r := []; for id: String in _papel: if id != menos and _papel[id].que != "huye" and r.size() < MAX_TESTIGOS: r.append(id)
	return r

func _sale(c: Combatiente) -> void:
	## Deja de estar en la pelea: se apunta cómo queda, lo que se le ha hecho y quién lo ha visto.
	var a: Actor = lid.cuerpos[c]; var id := c.id; var hecho: String = HECHOS[int(_hechos.get(id, 0))]; lid.cuerpos.erase(c); lid.cerebros = lid.cerebros.filter(func(x: Cerebro) -> bool: return x.yo != c); _planes.erase(c); lid.reglas.gente.erase(c)
	_v.rivales.erase(id); _hechos.erase(id); var f := c.ficha; for k in ["temple", "genio", "habilidades"]: if not Poblacion.ficha(id).has(k): f.erase(k)
	if hecho: Vida.sucede(Partida.personaje.id, hecho, id, _testigos(id))
	if not is_instance_valid(a): Cuerpos.apunta(f, _v.datos.id, _j.jugador.actor.casilla); return
	a.lucha = null; Cuerpos.apunta(f, _v.datos.id, a.casilla, a.mira)
	if Cuerpos.estado(id) != "bien":                     # el cuerpo se queda justo donde cayó
		var sitio := Lid._sitio(a); var mira := a.mira; a.queue_free(); _v.poner_tendidos(); if _v.tendidos.has(id): _v.tendidos[id].ajusta(sitio); _v.tendidos[id].mirar(mira); _v.tendidos[id].t_caida = 99.0
		return
	a.andares = Salud.andares(f); a.senyales = Salud.aspecto(f, Tiempo.minuto)
	if _v._lejos(a.casilla): a.queue_free(); Poblacion.desviar(id, {"lugar": "casa", "hace": "reponerse", "casilla": [0, 0]}, Tiempo.minuto + 180); return
	_v.vecinos[id] = a; _da_papel(a, "huye"); _papel[id].marcado = true; _papel[id].t = 0.0 if c.estado == "fuera" else -0.8; _papel[id].hacia = (Lid._sitio(a) - Lid._sitio(_j.jugador.actor)).normalized()

func _suelta() -> void:
	var l := lid; lid = null; if is_instance_valid(_v): l.suelta()
	l.queue_free(); if _j.lid == l: _j.lid = null; _j.hud.lid = null
	Tiempo.a_ritmo_real = false; _planes.clear(); _hechos.clear(); if _j.jugador: _j.jugador.actor.lucha = null; _j.cuerpo.mira()

func corta() -> void:
	## El mapa se va (cargar, morir, volver a la portada): nadie se queda a medias.
	if lid: _suelta()
	_papel.clear()

func patrulla(ahora: int) -> String:
	## Cada minuto: devuelve la escena si llegan y sigues ahí.
	var p: Variant = Partida.mundo.get("patrulla"); if p == null: return ""
	if not p is Dictionary or not Repaso.par(p.get("casilla")) or not Repaso.num(p.get("cuando")): Partida.mundo.erase("patrulla"); return ""
	var aqui: bool = _j.vista != null and _j.vista.datos.id == str(p.get("lugar", "")); var lejos := Vector2(_j.jugador.actor.casilla).distance_to(Vector2(p.casilla[0], p.casilla[1])) if aqui else 999.0; var falta := int(p.cuando) - ahora
	if falta in [1, 2, 3, 4] and lejos < 90.0: Sonido.suena("sirena", -14.0 - 3.0 * falta)
	if falta > 0: return ""
	Partida.mundo.erase("patrulla"); if lejos > 26.0: return ""
	Partida.poner_hecho("patrulla_grave", true if p.get("grave", false) else null); return "escena/patrulla"
