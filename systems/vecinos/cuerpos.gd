extends Node
## Quien está malherido, sin sentido o muerto. Son estados que duran: el cuerpo se queda donde cayó, con lo que llevaba, hasta que despierta o
## alguien lo encuentra. Un muerto no vuelve, y nadie ocupa su lugar. Todo está en mundo.personas: «salud», «caido», «vivo» y «murio».
const LEJOS := 30                # casillas: delante de quien juega, nadie desaparece
signal cambia(id: String)

func _ready() -> void: Avisos.minuto_cambiado.connect(_minuto); Tiempo.tramo.connect(func(ahora: int) -> void: _minuto(ahora, ahora))

func proximo() -> int:
	## El minuto más cercano en que a alguien tendido o que sangra le puede pasar algo: en un salto hay que pararse a mirarlo.
	var ahora := Tiempo.minuto; var r := 1 << 40
	for id in Partida.mundo.personas:
		var p: Dictionary = Partida.mundo.personas[id]; var c: Variant = p.get("caido")
		if p.get("vivo", true) and p.has("salud") and (c or p.salud.sangra): return ahora + 1
		if c: for k in ["hasta", "hallan"]: if int(c[k]) > ahora: r = mini(r, int(c[k]))
	return r

func ficha(id: String) -> Dictionary:
	## Su ficha con las heridas de ahora. Es una copia: lo que se le haga se apunta con «apunta».
	var f := Poblacion.ficha(id).duplicate(); f.vivo = Poblacion.cambio(id, "vivo", true); var s: Variant = Poblacion.cambio(id, "salud")
	if s: f.salud = s.duplicate()
	return f

func estado(id: String) -> String:
	if not Poblacion.cambio(id, "vivo", true): return "muerto"
	return "inconsciente" if Poblacion.cambio(id, "caido") else "bien"

func tendidos(mapa: String) -> Dictionary:
	var r := {}
	for id in Partida.mundo.personas: var c: Variant = Poblacion.cambio(id, "caido"); if c and c.lugar == mapa: r[id] = c
	return r

func apunta(f: Dictionary, mapa: String, casilla: Vector2i, mira := "abajo") -> void:
	## Después de un golpe, una cura o una pelea: lo que le ha pasado a esa persona queda en el mundo.
	var id: String = f.id; var p: Dictionary = Partida.mundo.personas.get_or_add(id, {})
	if not p.get("vivo", true): return
	if f.has("salud"): p.salud = f.salud
	else: p.erase("salud")
	if not f.get("vivo", true): mata(id, mapa, casilla, mira)
	elif Salud.nivel(f) >= 7: tumba(id, mapa, casilla, mira, 30 + _azar(id) % 90)
	elif p.is_empty(): Partida.mundo.personas.erase(id)

func tumba(id: String, mapa: String, casilla: Vector2i, mira: String, minutos: int) -> void:
	if estado(id) == "muerto": return
	var m := Tiempo.minuto; Poblacion.cambiar(id, "caido", {"lugar": mapa, "casilla": [casilla.x, casilla.y], "mira": mira, "desde": m, "hasta": m + maxi(1, minutos), "hallan": m + _tardan(id, mapa)}); cambia.emit(id)

func mata(id: String, mapa: String, casilla: Vector2i, mira := "abajo") -> void:
	if estado(id) == "muerto": return
	var m := Tiempo.minuto; var ya: Variant = Poblacion.cambio(id, "caido")
	if ya: ya.hasta = -1
	else: Poblacion.cambiar(id, "caido", {"lugar": mapa, "casilla": [casilla.x, casilla.y], "mira": mira, "desde": m, "hasta": -1, "hallan": m + _tardan(id, mapa)})
	Poblacion.cambiar(id, "vivo", false); Poblacion.cambiar(id, "murio", m)
	for k in ["excepcion", "salud"]: Partida.mundo.personas[id].erase(k)
	cambia.emit(id)

func _azar(id: String) -> int: return absi(hash("%s|%s|%d" % [Partida.mundo.semilla, id, Tiempo.minuto / 60]))

func _tardan(id: String, mapa: String) -> int:
	## Minutos hasta que alguien pasa por allí y llama al 112. En tu casa no entra nadie.
	if Objetos.propio(mapa): return 1 << 30
	var t: Array = {"manzana": [6, 30], "portal": [10, 50], "rellano": [15, 90]}.get("manzana" if Ciudad.de_mapa(mapa) else mapa, [60, 360]); var k := 3 if Tiempo.es_de_noche() else 1
	return (t[0] + _azar(id) % (t[1] - t[0])) * k

func _minuto(_antes: int, ahora: int) -> void:
	if not Partida.en_juego: return
	for id in Partida.mundo.personas.keys():
		var p: Dictionary = Partida.mundo.personas.get(id, {}); var c: Variant = p.get("caido")
		if p.get("vivo", true) and p.has("salud") and (c or p.salud.sangra): _sigue_su_curso(id, ahora)
		if c == null or not p.has("caido"): continue
		c = p.caido
		if int(c.hasta) >= 0 and ahora >= int(c.hasta): despierta(id)
		elif ahora >= int(c.hallan) and not _delante(c): recogen(id)

func _sigue_su_curso(id: String, ahora: int) -> void:
	var f := ficha(id); Salud.al_dia(f, ahora); var c: Variant = Poblacion.cambio(id, "caido"); var p: Dictionary = Partida.mundo.personas[id]
	if f.vivo:
		if f.has("salud"): p.salud = f.salud
		else: p.erase("salud")
		return
	if c: mata(id, c.lugar, Vector2i(int(c.casilla[0]), int(c.casilla[1])), c.mira)
	else:                                                # se ha ido por su pie y no ha llegado a tiempo
		var b := Poblacion.donde(id, ahora)
		if Catalogo.hay("mapa", b.get("lugar", "")) and b.has("casilla"): mata(id, b.lugar, Vector2i(int(b.casilla[0]), int(b.casilla[1])))
		else: mata(id, "fuera", Vector2i.ZERO); p.erase("caido")

func _delante(c: Dictionary) -> bool:
	var q: Variant = Partida.personaje.get("casilla"); if Juego.i and Juego.i.jugador: q = [Juego.i.jugador.actor.casilla.x, Juego.i.jugador.actor.casilla.y]
	return Partida.personaje.get("lugar", "") == c.lugar and q is Array and Vector2(q[0], q[1]).distance_to(Vector2(c.casilla[0], c.casilla[1])) < LEJOS

func despierta(id: String) -> void:
	## Vuelve en sí y se va: a casa, a dormirla, más tiempo cuanto peor esté.
	if estado(id) != "inconsciente": return
	var m := Tiempo.minuto; var n := Salud.nivel(ficha(id)); Partida.mundo.personas[id].erase("caido")
	Poblacion.desviar(id, {"lugar": "casa", "hace": "reponerse", "casilla": [0, 0]}, m + 120 + n * 240); cambia.emit(id)

func recogen(id: String) -> void:
	## La ambulancia. A un muerto se lo llevan para siempre, con lo que llevaba.
	var p: Dictionary = Partida.mundo.personas[id]; var m := Tiempo.minuto; p.erase("caido")
	if estado(id) == "muerto": p.erase("cosas")
	else:
		var f := ficha(id); Salud.curar(f, true); if f.has("salud"): p.salud = f.salud
		Poblacion.desviar(id, {"lugar": "hospital", "hace": "ingresado", "casilla": [0, 0]}, m + [360, 360, 360, 720, 1440, 2880, 4320, 14400][Salud.nivel(f)])
	cambia.emit(id)

func revisar() -> PackedStringArray:
	## Al cargar: ni muertos que andan ni cuerpos en ninguna parte.
	var r: PackedStringArray = []
	for id in Partida.mundo.personas:
		var p: Dictionary = Partida.mundo.personas[id]; var c: Variant = p.get("caido")
		if c != null and (not c is Dictionary or not Catalogo.hay("mapa", str(c.get("lugar", ""))) or not c.get("casilla") is Array or c.casilla.size() != 2): p.erase("caido"); r.append("%s: cuerpo en ninguna parte" % id); c = null
		if not p.get("vivo", true):
			for k in ["salud", "excepcion"]: if p.has(k): p.erase(k); r.append("%s: está muerto y tenía «%s»" % [id, k])
			if c: c.hasta = -1
		elif c and int(c.get("hasta", -1)) < 0: c.hasta = Tiempo.minuto + 30; r.append("%s: sin sentido para siempre" % id)
		if p.has("salud"): for x in Salud.problemas({"salud": p.salud}): p.erase("salud"); r.append("%s: %s" % [id, x]); break
	return r
