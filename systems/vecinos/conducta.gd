extends Node
## Qué hace cada cual con lo que recuerda y sabe. Se piensa por sucesos de la agenda, nunca de continuo.
## El azar elige solo entre opciones que ya tienen sentido para esa persona.
## Asuntos de la agenda: @pensar, @venganza, @llama, @policia, @roce, @limpia.
const YO := "jugador"
const ASUNTOS := ["@pensar", "@llama", "@policia", "@roce", "@limpia"]

func sembrar() -> void:
	Tiempo.apuntar(Tiempo.minuto + 7 * 1440, "@limpia")
	Tiempo.apuntar(Tiempo.minuto + 600, "@roce")

func _azar(a: int, b: int) -> int: return Partida.azar.randi_range(a, b)

# --- algo ha pasado ---
func sucede(quien: String, hecho: String, a_quien: String, sitio: Dictionary, testigos: Array) -> void:
	## sitio: {lugar, casilla}. Lo llaman tanto los actos del jugador como los de los vecinos entre sí.
	var g := Memoria.gravedad(hecho)
	if a_quien != YO:
		Memoria.recordar(a_quien, quien, hecho, a_quien, "propio")
		Memoria.saber(a_quien, "sitio:" + quien, [sitio.lugar, sitio.casilla[0], sitio.casilla[1], Tiempo.minuto % 1440], 90, "propio")
		var ed: String = Catalogo.ficha("mapa", sitio.lugar).get("edificio", "")
		if ed != "" and quien == YO: Memoria.saber(a_quien, "portal:" + quien, ed, 65, "propio")
		Poblacion.cambiar_relacion(a_quien, quien, "confianza", -g * 6)
		if g >= 5: Poblacion.cambiar_relacion(a_quien, quien, "temor", g * 4)
		_piensa_en(a_quien, _azar(20, 90))
	for t in testigos:
		if t == quien or t == a_quien or t == YO: continue
		Memoria.recordar(t, quien, hecho, a_quien, "vio", 95)
		Poblacion.cambiar_relacion(t, quien, "confianza", -g * 2)
		if g >= 3: _piensa_en(t, _azar(60, 300))

func _piensa_en(id: String, minutos: int) -> void:
	## Una sola cita pendiente por persona: la nueva sustituye a la anterior.
	var ag: Array = Partida.mundo.agenda
	for i in range(ag.size() - 1, -1, -1):
		if ag[i][1] == "@pensar" and ag[i][2].id == id: ag.remove_at(i)
	Tiempo.apuntar(Tiempo.minuto + minutos, "@pensar", {"id": id})

func atiende(asunto: String, d: Dictionary) -> String:
	## Lo llama la agenda. Devuelve la escena que interrumpe al jugador, o "".
	match asunto:
		"@pensar": pensar(d.id)
		"@llama": return _llama(d.id)
		"@policia": return _policia(d.id)
		"@roce": _roce()
		"@limpia": Memoria.limpiar(); Tiempo.apuntar(Tiempo.minuto + 7 * 1440, "@limpia")
	return ""

# --- decidir ---
func pensar(id: String) -> void:
	if not Poblacion.cambio(id, "vivo", true): return
	if Salud.nivel(Poblacion.cambio(id, "dano"), Tiempo.minuto) >= Salud.SUELO: _piensa_en(id, 1440); return
	if not Memoria.de(id).get("o", {}).is_empty(): _avanzar(id); return
	var r := {}
	for x in Memoria.de(id).get("r", []):
		if x.d == "" and (r.is_empty() or Memoria.peso(x) > Memoria.peso(r)): r = x
	if r.is_empty(): return
	var op := opciones(id, r)
	var que := _elige(op)
	r.d = que
	match que:
		"vengar":
			Memoria.de(id).o = {"que": "vengar", "contra": r.q, "por": r.h, "desde": r.m, "paso": "buscar", "veces": 0, "notado": false}
			_avanzar(id)
		"denunciar": _denunciar(id, r)
		"contar": _cotillear(id, r)
		"informar": _informar(id, r)
	if que != "contar" and Poblacion.caracter(id, "lengua") >= 4: _cotillear(id, r)

func opciones(id: String, r: Dictionary) -> Dictionary:
	## Peso de cada salida según el carácter. Lo que no tiene sentido para esa persona pesa 0.
	var g := Memoria.peso(r); var c := func(k: String) -> int: return Poblacion.caracter(id, k)
	var temor := Poblacion.relacion(id, r.q, "temor") / 15.0
	var o := {}
	if r.a == id:
		o = {"olvidar": maxf(0, 9 - g - c.call("rencor")), "evitar": maxf(0, g + 2 + temor - 2 * c.call("valor")),
			"vengar": maxf(0, g + c.call("rencor") + c.call("orgullo") + c.call("valor") - 11 - temor), "denunciar": maxf(0, c.call("civismo") + g - 6) if g >= 4.5 else 0.0}
	else:
		o = {"olvidar": maxf(1, 8 - g), "contar": c.call("lengua") * 1.0, "denunciar": maxf(0, c.call("civismo") + g - 8) if g >= 4.5 and r.f == "vio" else 0.0}
	if Poblacion.ficha(id).has("responde_a") and g >= 2: o["informar"] = 6.0
	var f := Poblacion.ficha(id)
	return Ficha.modulo(f).sopesar(f, r, o)

func _elige(op: Dictionary) -> String:
	var total := 0.0
	for k in op: total += op[k]
	if total <= 0: return "olvidar"
	var n := Partida.azar.randf() * total
	for k in op:
		n -= op[k]
		if n < 0: return k
	return op.keys()[-1]

# --- vengarse: encontrar a la persona, averiguar dónde vive, avisar o rondar, y presentarse ---
func _avanzar(id: String) -> void:
	var m := Memoria.de(id); var o: Dictionary = m.o
	if Memoria.peor(id, o.contra).is_empty() or int(o.veces) > 6: _desiste(id); return
	if o.contra != YO: _entre_ellos(id, o); return
	if Memoria.dato(id, "casa:" + YO) != null:
		if not o.notado: _rondar(id, o)
		else: _citarse(id, o)
	elif Memoria.dato(id, "portal:" + YO) != null: _preguntar(id, o)
	else: _buscar(id, o)

func _desiste(id: String) -> void:
	for r in Memoria.de(id).r: if r.q == Memoria.de(id).o.contra: r.d = "dejar"
	Memoria.de(id).o = {}

func _proxima(hora: float) -> int:
	## Minuto de la próxima vez que sean esas horas.
	var hoy := Tiempo.minuto - Tiempo.minuto % 1440 + int(hora * 60)
	return hoy if hoy > Tiempo.minuto + 30 else hoy + 1440

func _buscar(id: String, o: Dictionary) -> void:
	## Vuelve al sitio donde te cruzaste con él, a la misma hora.
	var s: Variant = Memoria.dato(id, "sitio:" + YO, 0)
	o.veces = int(o.veces) + 1
	if s == null: _desiste(id); return
	var t := _proxima(fposmod(int(s[3]) / 60.0 - 1.0, 24.0))
	o.paso = "seguir"
	Poblacion.desviar(id, {"lugar": s[0], "casilla": [int(s[1]), int(s[2])], "ronda": 3, "hace": "esperar a alguien"}, t + 180, t)
	_piensa_en(id, t + 185 - Tiempo.minuto)

func acecha(id: String) -> bool:
	var o: Dictionary = Memoria.de(id).get("o", {})
	return o.get("paso", "") == "seguir" and o.contra == YO

func perdido(id: String) -> void:
	## Le has dado esquinazo.
	Poblacion.cambiar(id, "excepcion", null); _piensa_en(id, _azar(300, 900))

func te_vio_entrar(id: String, edificio: String) -> void:
	if edificio == "" or not acecha(id): return
	Memoria.saber(id, "portal:" + YO, edificio, 75, "siguio")
	Poblacion.cambiar(id, "excepcion", null)
	Memoria.de(id).o.paso = "portal"; _piensa_en(id, _azar(600, 1300))

func notado(id: String) -> void:
	var o: Dictionary = Memoria.de(id).get("o", {})
	if not o.is_empty(): o.notado = true

func _preguntar(id: String, o: Dictionary) -> void:
	## Sabe el portal; le falta el piso. Pregunta a quien lo sepa, y quien lo sabe puede callárselo.
	o.veces = int(o.veces) + 1; o.paso = "portal"
	for v in Catalogo.todas("persona"):
		if v == id or not Poblacion.cambio(v, "vivo", true) or Memoria.dato(v, "casa:" + YO) == null: continue
		var suelta := Poblacion.caracter(v, "lengua") * 12 - Poblacion.relacion(v, YO, "confianza")
		if _azar(1, 100) <= clampi(suelta, 5, 90): Memoria.saber(id, "casa:" + YO, Memoria.dato(v, "casa:" + YO), 85, v)
		if not (v in Partida.mundo.cola.map(func(a: Dictionary) -> String: return a.get("quien", ""))):
			_en_casa({"escena": "trato/preguntan", "de": id, "quien": v, "si_relacion": -20})
		break
	if Memoria.dato(id, "casa:" + YO) == null and int(o.veces) >= 4: Memoria.saber(id, "casa:" + YO, Partida.personaje.casa, 65, "siguio")   # vigilando los buzones
	_piensa_en(id, _azar(500, 1100))

func _rondar(id: String, o: Dictionary) -> void:
	## Antes de ir, comprueba si estás. Quien tiene mucho orgullo prefiere que lo sepas.
	o.paso = "rondar"
	_en_casa({"escena": "trato/papel" if Poblacion.caracter(id, "orgullo") >= 4 else "trato/portero", "de": id})

func _citarse(id: String, o: Dictionary) -> void:
	## Se planta en tu puerta una de las próximas noches, cuando no trabaja.
	o.veces = int(o.veces) + 1; o.paso = "visitar"
	var t := _proxima(20.0 + Partida.azar.randf() * 3.0)
	var casa: Dictionary = Catalogo.ficha("mapa", Partida.personaje.casa)
	Poblacion.desviar(id, {"lugar": casa.puerta[0], "casilla": [int(casa.puerta[1]), int(casa.puerta[2])], "ronda": 1, "hace": "esperar en tu puerta"}, t + 90, t)
	Tiempo.apuntar(t + _azar(5, 50), "@llama", {"id": id})
	_piensa_en(id, t + 95 - Tiempo.minuto)

func visita(id: String) -> bool:
	var o: Dictionary = Memoria.de(id).get("o", {})
	return o.get("paso", "") == "visitar" and o.contra == YO

func _llama(id: String) -> String:
	if not visita(id) or Poblacion.donde(id, Tiempo.minuto).get("hace", "") != "esperar en tu puerta": return ""
	if Partida.personaje.lugar != Partida.personaje.casa: return ""
	Narrativa.otro = id
	return "trato/visita"

func cerrado(id: String, como: String) -> void:
	## El asunto se acaba: se ha desahogado, le has convencido o le has asustado.
	if not Memoria.de(id).get("o", {}).is_empty(): _desiste(id)
	for r in Memoria.de(id).get("r", []): if r.q == YO: r.d = como
	Poblacion.cambiar(id, "excepcion", null)

func _entre_ellos(id: String, o: Dictionary) -> void:
	## La misma regla entre vecinos: se encuentran y uno le devuelve el golpe al otro.
	var t := Tiempo.minuto; o.veces = int(o.veces) + 1
	for h in range(1, 48):
		var a := Poblacion.donde(id, t + h * 60); var b := Poblacion.donde(o.contra, t + h * 60)
		if a.is_empty() or b.is_empty() or a.lugar != b.lugar or a.lugar.begins_with("~") or a.lugar == Partida.personaje.lugar: continue
		var v: String = o.contra
		Poblacion.cambiar(v, "dano", Salud.golpear(Poblacion.cambio(v, "dano"), _azar(1, 3), t))
		cerrado(id, "desahogo"); _desiste_de(id)
		sucede(id, "golpe", v, {"lugar": a.lugar, "casilla": a.casilla}, [])
		return
	if int(o.veces) >= 3: _desiste(id)
	else: _piensa_en(id, 2000)

func _desiste_de(id: String) -> void:
	for r in Memoria.de(id).get("r", []): if r.a == id and r.q != YO and r.d == "vengar": r.d = "desahogo"

# --- contarlo ---
func _companeros(id: String) -> Array:
	## Gente con la que coincide de verdad en su día.
	var r := []
	for b in Poblacion.ficha(id).rutina:
		if b.lugar.begins_with("~"): continue
		var m := Tiempo.minuto - Tiempo.minuto % 1440 + int(fposmod(b.desde + 0.1, 24.0) * 60)
		for x in Poblacion.presentes(b.lugar, m): if x != id and not (x in r): r.append(x)
	return r

func _cotillear(id: String, r: Dictionary) -> void:
	var l := _companeros(id)
	for _n in mini(2, l.size()):
		var a: String = l.pop_at(_azar(0, l.size() - 1))
		if not Memoria.contar(id, a, r): continue
		Poblacion.cambiar_relacion(a, r.q, "confianza", -int(r.g))
		if Poblacion.caracter(a, "lengua") >= 4: _piensa_en(a, _azar(600, 2000))

func _informar(id: String, r: Dictionary) -> void:
	## Quien responde ante alguien le cuenta lo que sabe, datos incluidos. Lo que haga con ello es cosa suya.
	var jefe: String = Poblacion.ficha(id).responde_a
	Memoria.recordar(jefe, r.q, r.h, r.a, id, int(r.c * 0.9))
	for k in Memoria.de(id).s:
		if k.ends_with(":" + r.q): Memoria.saber(jefe, k, Memoria.de(id).s[k].v, int(Memoria.de(id).s[k].c * 0.9), id)
	r.d = ""; r["informado"] = true
	if not r.has("repite"): r["repite"] = 1; _piensa_en(id, _azar(300, 900))
	else: r.d = "informar"

func _denunciar(id: String, r: Dictionary) -> void:
	if r.q != YO: return
	if Memoria.dato(id, "casa:" + YO) != null or Memoria.dato(id, "portal:" + YO) != null: Tiempo.apuntar(_proxima(10.0 + Partida.azar.randf() * 3), "@policia", {"id": id})

func _policia(id: String) -> String:
	Partida.poner_hecho("denuncias", int(Partida.hecho("denuncias", 0)) + 1)
	_en_casa({"escena": "trato/policia", "de": id, "de_dia": true})
	return ""

# --- asuntos que te esperan en casa ---
func _en_casa(a: Dictionary) -> void:
	var c: Array = Partida.mundo.cola
	a["m"] = Tiempo.minuto + 30
	c.append(a)
	if c.size() > 6: c.pop_front()

func hay_recado() -> String:
	## Lo que ocurre cuando estás en casa a una hora razonable. Devuelve la escena.
	if Partida.personaje.lugar != Partida.personaje.casa or not Tiempo.entre(9, 23.5): return ""
	var c: Array = Partida.mundo.cola
	for i in c.size():
		var a: Dictionary = c[i]
		if Tiempo.minuto < int(a.m) or (a.get("de_dia", false) and not Tiempo.entre(9, 21)): continue
		c.remove_at(i)
		if a.has("si_relacion") and Poblacion.relacion(a.quien, YO, "confianza") < int(a.si_relacion): return ""      # quien te avisaría no te habla
		Narrativa.otro = a.de; notado(a.de)
		if not Memoria.de(a.de).get("o", {}).is_empty(): _piensa_en(a.de, 180)
		return a.escena
	return ""

# --- la vida sin ti ---
func _roce() -> void:
	## Una vez al día, dos personas que coinciden en algún sitio tienen sus más y sus menos.
	Tiempo.apuntar(Tiempo.minuto + _azar(900, 1900), "@roce")
	var l := Poblacion.lugares().filter(func(x: String) -> bool: return not x.begins_with("~") and x != Partida.personaje.lugar)
	if l.is_empty(): return
	var lugar: String = l[_azar(0, l.size() - 1)]
	var hay := Poblacion.presentes(lugar, Tiempo.minuto); var ids := hay.keys()
	if ids.size() < 2: return
	var a: String = ids.pop_at(_azar(0, ids.size() - 1)); var b: String = ids[_azar(0, ids.size() - 1)]
	sucede(a, "empujon" if Poblacion.caracter(a, "valor") + Poblacion.caracter(a, "orgullo") >= 9 else "insulto", b, {"lugar": lugar, "casilla": hay[a].casilla}, [])

# --- cómo te saludan ---
func saludo(id: String, habitual: String) -> String:
	Narrativa.otro = id
	if acecha(id): return "trato/pillado"
	if visita(id): return "trato/espera"
	var r := Memoria.peor(id, YO)
	if r.is_empty() or r.d in ["perdon", "desahogo"]: return habitual
	if r.a == id: return "trato/asustado" if r.d == "evitar" else "trato/ofendido"
	return "trato/rumor" if Memoria.peso(r) >= 2 and Poblacion.relacion(id, YO, "confianza") < 0 else habitual

func evita(id: String) -> bool:
	var r := Memoria.peor(id, YO)
	return not r.is_empty() and r.d == "evitar"
