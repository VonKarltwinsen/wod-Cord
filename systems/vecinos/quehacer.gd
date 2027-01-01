class_name Quehacer
## Lo que hace la gente con lo que tiene alrededor mientras está o va a los sitios: sentarse, mirar escaparates, el móvil, fumar, charlar,
## saludarse, tirar algo a la papelera. Es solo lo que se ve: ni cambia su rutina ni se guarda. Qué hace cada cual, en content/reglas/quehaceres.json.
const CERCA := 8                  # casillas a las que se busca asiento desde su puesto
const SIN := Vector2i(99999, 0)

static func reglas() -> Dictionary: return Catalogo.ficha("reglas", "quehaceres")

static func paso_de(id: String) -> float:
	## Segundos que tarda esa persona en andar una casilla (80 cm). Siempre menos de lo que calcula su rutina: así nadie llega tarde.
	var r: Dictionary = reglas().paso; var x := absi(hash(id + "paso")) % 1000 / 1000.0; var q: Array = r.get(Voces.tipo(id), r.normal) if Catalogo.hay("persona", id) else r.normal
	return lerpf(q[0], q[1], x)

static func andares(id: String, f: Dictionary) -> String:
	## Cómo anda cada cual: por cómo está de salud, por su edad, por su carácter y, de madrugada, por lo que ha bebido.
	var n := Salud.nivel(f); if n > 0: var h := Salud.andares(f); if h: return h
	if Catalogo.hay("persona", id):
		var r: Dictionary = reglas().andares; var t := Voces.tipo(id); var x := absi(hash(id + "andares")) % 1000 / 1000.0; var h := Tiempo.hora()
		if (h > 23.5 or h < 6.0) and t != "mayor" and absi(hash([id, Tiempo.minuto / 1440])) % 100 < int(r.bebidos): return "anda_bebido"
		if f.aspecto.get("grosor", 0.0) > 0.035: return "anda_fuerte"
		for q: Array in r.get(t, r.normal) + r.get(t + "_" + str(f.get("sexo", "")), []):
			x -= float(q[1]); if x < 0.0: return q[0]
	return ""

# --- asientos ---
static func asientos(o: Dictionary) -> Array:
	## Los sitios de un banco o de una mesa de bar: [objeto en el que se sienta, casillas desde las que se llega].
	var x := int(o.x); var y := int(o.y); var r := []
	if o.t == "banco":
		for k in int(o.get("solido", [2, 1])[0]): r.append([{"t": "banco", "x": x + k, "y": y, "solido": [1, 1], "hacia": "abajo"}, [Vector2i(x + k, y + 1), Vector2i(x - 1, y), Vector2i(x + 2, y)]])
	elif o.t == "mesa_bar":
		var m := x + 0.5 + float(o.get("dx", 0)) / 16.0
		r.append([{"t": "silla", "x": m - 0.95, "y": y, "solido": [1, 1], "hacia": "derecha"}, [Vector2i(x - 1, y), Vector2i(x, y + 1), Vector2i(x, y - 1)]])
		r.append([{"t": "silla", "x": m + 0.95, "y": y, "solido": [1, 1], "hacia": "izquierda"}, [Vector2i(x + 2, y), Vector2i(x + 1, y + 1), Vector2i(x + 1, y - 1)]])
	return r

static func _libre(m: MapaVista, k: Vector3i, a: Actor) -> bool:
	var q: Variant = m.asientos.get(k); return q == null or not is_instance_valid(q) or q == a or q.que.get("asiento") != k

static func _asiento(a: Actor) -> Dictionary:
	## El asiento libre más a mano, o vacío: {asiento, objeto, desde, mesa}.
	var mejor := {}; var nota := 1e9; var m := a.mapa
	for q in m.datos.trozos(Rect2i(a.casilla, Vector2i.ONE).grow(CERCA)):
		for o: Dictionary in m.datos.en_trozo(q, "objetos"):
			if o.t != "banco" and o.t != "mesa_bar" or Vector2(o.x, o.y).distance_to(Vector2(a.puesto)) > CERCA: continue
			var l := asientos(o)
			for i in l.size():
				var k := Vector3i(int(o.x), int(o.y), i); if not _libre(m, k, a): continue
				for c: Vector2i in l[i][1]:
					var n := Vector2(c).distance_to(Vector2(a.casilla)); if n >= nota or not m.datos.pisable(c): continue
					if c != a.casilla and m.actor_en(c): continue
					nota = n; mejor = {"asiento": k, "objeto": l[i][0], "desde": c, "mesa": o.t == "mesa_bar"}
	return mejor

# --- parado en su sitio ---
static func parado(a: Actor, de_golpe := false) -> void:
	## Ha llegado adonde iba, o ha terminado lo que hacía: elige otra cosa.
	var az := RandomNumberGenerator.new(); az.seed = hash([a.ficha_id, Tiempo.minuto / 15, a.vueltas]); a.vueltas += 1
	var que := elige(str(a.bloque.get("hace", "")), Voces.tipo(a.ficha_id) if Catalogo.hay("persona", a.ficha_id) else "", az); var q := {"que": que, "para": a.puesto, "queda": 0.0, "cada": az.randf_range(3.0, 9.0), "extra": []}
	var t: Array = reglas().dura[que]; q.queda = az.randf_range(t[0], t[1])
	if Tiempo.llueve() and que in ["sentarse", "fumar"]: que = "mirar" if az.randf() < 0.6 else "movil"; q.que = que; q.queda = az.randf_range(5.0, 15.0)      # nadie se sienta a mojarse
	var s := _asiento(a) if que == "sentarse" else {}
	if que == "sentarse" and s.is_empty(): que = "charlar" if az.randf() < 0.6 else "mirar"; q.que = que; q.queda = az.randf_range(8.0, 25.0)      # no hay sitio: de pie
	if que != "sentarse":                                   # si hay otro pegado, se busca su hueco
		var h := _hueco(a)
		if h != a.casilla and h != SIN:
			if de_golpe: a.colocar(h)
			else: q.hueco = h
	match que:
		"sentarse":
			q.merge(s, true); a.mapa.asientos[s.asiento] = a; q.extra = reglas().en_la_mesa.get(a.bloque.get("hace", ""), reglas().en_la_mesa.normal) if s.mesa else reglas().en_el_banco.get(Voces.tipo(a.ficha_id), reglas().en_el_banco.normal)
			if de_golpe: a.colocar(s.desde); _sienta(a, q, true)
		"charlar":
			var b := _con_quien(a)
			if b == null: q.que = "movil"; que = "movil"
			else: _charla(a, b, q)
	a.que = q
	if q.has("hueco"): return                               # primero se aparta; lo demás, al llegar
	_empieza(a, q, de_golpe)

static func _empieza(a: Actor, q: Dictionary, de_golpe := false) -> void:
	if q.que in ["movil", "fumar"]: a.hace(q.que)
	elif q.que == "charlar":
		var b: Actor = a.mapa.vecinos.get(q.con); if b: a.encara(b); b.encara(a)
	elif q.que == "mirar" and not de_golpe and randf() < 0.6: a.mirar(Actor.DIR.keys().pick_random())

static func _hueco(a: Actor) -> Vector2i:
	## La casilla más cercana a su puesto sin nadie pegado; la suya, si ya lo está.
	var otros: Array[Vector2i] = []
	for b: Actor in a.mapa.vecinos.values(): if b != a and not b.moviendo and b.casilla.distance_squared_to(a.puesto) < 150: otros.append(b.que.get("hueco", b.casilla))
	var bien := func(c: Vector2i) -> bool: return not otros.any(func(o: Vector2i) -> bool: return o.distance_squared_to(c) < 3)
	if bien.call(a.casilla): return a.casilla
	var mejor := SIN; var nota := 1e9
	for y in range(-6, 7): for x in range(-6, 7):
		var c := a.puesto + Vector2i(x, y); var n := Vector2(x, y).length() + absi(hash([a.ficha_id, x, y])) % 100 / 100.0
		if n < nota and a.mapa.datos.acera(c) and bien.call(c) and a.libre(c): nota = n; mejor = c
	return mejor

static func elige(hace: String, tipo: String, az: RandomNumberGenerator) -> String:
	var l: Dictionary = reglas().al_estar.get(hace, reglas().al_estar.normal); var total := 0.0; var pesos := {}
	for k: String in l: pesos[k] = float(l[k]) * float(reglas().tipos.get(tipo, {}).get(k, 1.0)); total += pesos[k]
	var x := az.randf() * total
	for k: String in pesos: x -= pesos[k]; if x <= 0.0: return k
	return "mirar"

static func _con_quien(a: Actor) -> Actor:
	var mejor: Actor = null; var nota := 13
	for b: Actor in a.mapa.vecinos.values():
		if b == a or b.moviendo or b.se_va or b.via or b.quieto or b.casilla == a.casilla or b.que.has("hueco"): continue
		var n := b.casilla.distance_squared_to(a.casilla); if n < nota and b.que.get("que", "") in ["mirar", "movil", "pasear"]: nota = n; mejor = b
	return mejor

static func _charla(a: Actor, b: Actor, q: Dictionary) -> void:
	## Los dos dejan lo que tenían entre manos y se ponen de cara.
	suelta(b); b.que = {"que": "charlar", "para": b.puesto, "queda": q.queda, "cada": 0.0, "extra": [], "con": a.ficha_id, "turno": 1}; q.con = b.ficha_id; q.turno = 0
	a.encara(b); b.encara(a)

static func _sienta(a: Actor, q: Dictionary, ya := false) -> void:
	var ac := a.hace("sentar", q.objeto)
	if ac == null: q.queda = 0.0; return
	ac.hacia = q.objeto.hacia; q.sentado = true
	if ya: ac.t = float(ac.f.ida) + 0.5; ac.llega = true

static func suelta(a: Actor) -> void:
	## Deja lo que esté haciendo: se levanta, guarda el móvil.
	if a.que.has("asiento") and a.mapa.asientos.get(a.que.asiento) == a: a.mapa.asientos.erase(a.que.asiento)
	if a.accion and a.accion.id != "abrir": a.accion.suelta()
	a.que = {}

static func sigue(a: Actor, d: float) -> bool:
	## Un rato más con lo que tenía entre manos. Verdadero mientras no pueda ponerse a andar.
	var q := a.que
	if q.is_empty(): return a.accion != null and not a.accion.f.get("andando", false)
	q.queda -= d
	if q.queda <= 0.0 or q.para != a.puesto or a.se_va or a.via: suelta(a); return true
	if q.has("hueco"):
		if a.casilla == q.hueco: q.erase("hueco"); _empieza(a, q)
		elif not a.ir_hacia(q.hueco): suelta(a)
		return true
	match q.que:
		"sentarse":
			if not q.has("sentado"):
				if a.casilla == q.desde: _sienta(a, q); return true
				if a.ir_hacia(q.desde): return true
				suelta(a); return false                      # no se llega
			_extra(a, q, d)
		"pasear": q.queda = 0.0; a.mover(Actor.DIR.values().pick_random())
		"charlar":
			var b: Actor = a.mapa.vecinos.get(q.con)
			if b == null or b.que.get("con", "") != a.ficha_id: q.queda = minf(q.queda, 0.4); return true      # el otro se ha ido
			q.cada -= d
			if q.cada <= 0.0:                                # por turnos: uno habla y el otro escucha
				q.cada = 3.4; q.turno += 1
				if q.turno % 2 == 1: a.hace("hablar"); a.encara(b)
				elif a.accion: a.accion.suelta()
	return true

static func _extra(a: Actor, q: Dictionary, d: float) -> void:
	## Sentado también se hacen cosas: beber, el móvil, hablar con el de enfrente.
	if a.accion == null or a.accion.id != "sentar": q.queda = 0.0; return
	q.cada -= d
	if q.cada > 0.0 or a.accion.k() < 1.0: return
	if Tiempo.llueve(): q.queda = minf(q.queda, randf_range(0.0, 6.0)); q.cada = 9.0; return      # empieza a llover: se levanta
	if a.accion.encima: if a.accion.encima.f.get("mantiene", false): a.accion.encima.suelta(); q.cada = randf_range(4.0, 12.0)
	if a.accion.encima or q.extra.is_empty(): q.cada = maxf(q.cada, 1.0); return
	var g: String = q.extra.pick_random()
	if g == "hablar":                                       # solo si hay alguien al lado
		var k: Vector3i = q.asiento; var b: Variant = a.mapa.asientos.get(Vector3i(k.x, k.y, 1 - k.z)); if b == null or not is_instance_valid(b) or not (b as Actor).que.has("sentado"): g = "movil" if "movil" in q.extra else "";
	if g: a.accion.encima = Gestos.Accion.new(g); q.cada = randf_range(5.0, 14.0) if a.accion.encima.f.get("mantiene", false) else randf_range(6.0, 15.0)
	else: q.cada = 5.0

# --- de camino ---
static func de_camino(a: Actor, d: float) -> bool:
	## Lo que hace quien va andando. Solo se para si va con tiempo de sobra: así llega a su hora. Verdadero si se queda parado ahora.
	if a.parada > 0.0:
		a.parada -= d
		if a.parada <= 0.0 and a.accion and a.accion.f.get("mantiene", false): a.accion.suelta()
		return a.parada > 0.0 or a.accion != null
	if a.casilla.x * 7 + a.casilla.y * 3 & 3: return false      # se mira una de cada cuatro casillas
	if a.accion and a.accion.id == "movil_andando":
		if randf() < 0.06: a.accion.suelta()
	elif a.accion == null and randf() < float(reglas().andando.get(Voces.tipo(a.ficha_id), reglas().andando.normal)): a.hace("movil_andando")
	for b: Actor in a.mapa.vecinos.values():                   # quien se conoce, se saluda
		if b == a or b.saluda == a.ficha_id or a.saluda == b.ficha_id or b.casilla.distance_squared_to(a.casilla) > 12 or a.accion or b.accion or not b.moviendo: continue
		if Vector2(a.destino - a.casilla).dot(Vector2(b.casilla - a.casilla)) <= 0.0 or not _se_conocen(a.ficha_id, b.ficha_id): continue
		a.saluda = b.ficha_id; b.saluda = a.ficha_id; a.hace("saludar"); b.hace("saludar"); return false
	if a.holgura < 4.0: return false
	for q in a.mapa.datos.trozos(Rect2i(a.casilla, Vector2i.ONE).grow(5)):
		for o: Dictionary in a.mapa.datos.en_trozo(q, "objetos"):
			var tienda: bool = o.t == "aplique" and o.has("toca") and str(o.get("habla", "")) in ["calle/tienda_ajena", "calle/bar_ajeno"]
			if not tienda and o.t != "papelera": continue
			var c := Vector2i(int(o.x), int(o.y)); var r := c - a.casilla
			if c == a.visto or r.x * r.x + r.y * r.y > (26 if tienda else 5): continue
			a.visto = c; if randf() > float(reglas().parar.escaparate if tienda else reglas().parar.papelera): continue
			a.parada = minf(a.holgura, randf_range(3.0, 8.0)) if tienda else 1.2; a.holgura -= a.parada
			if a.accion: a.accion.suelta()
			if tienda: a.mirar(("derecha" if r.x > 0 else "izquierda") if absi(r.x) > absi(r.y) else ("abajo" if r.y > 0 else "arriba"))
			else: a.hace("tirar", o, 0.95)
			return true
	return false

static func _se_conocen(a: String, b: String) -> bool:
	return Poblacion.ficha(a).get("puerta", "") == Poblacion.ficha(b).get("puerta", "-") or Poblacion.relacion(a, b, "confianza") > 15
