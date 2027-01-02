class_name Chats
## «Guasa»: hablar por el móvil con quien te haya dado su número. Como la charla de la calle, se monta con piezas escritas a
## mano (content/charlas, clases «tel_…» y «g_…»), y cada cual escribe a su manera. Solo se guarda quién te lo dio:
## mundo.telefonos = {persona: minuto}. Todo lo demás (si contesta, cuándo, cómo escribe) se calcula.
const CLASES := ["p_tel", "tel_si", "tel_largas", "tel_no", "g_p_hola", "g_hola", "g_escribe", "g_hebra", "g_que_tal", "g_barrio", "g_donde", "g_adios", "g_corta", "p_g_que_tal", "p_g_barrio", "p_g_donde", "p_g_adios"]
const TEMAS := ["g_que_tal", "g_barrio", "g_donde"]
const TOPE := 60
const PIDE := {"hosco": 45, "solitario": 45, "tradicionalista": 35, "protector": 20, "bravucon": 20, "confabulador": 15, "vividor": 15, "bufon": 15}      # confianza que hace falta; los demás, 25
const DUERME := {"mayor": [23.0, 7.0], "joven": [2.0, 9.0], "noche": [8.5, 15.5], "trabajo": [0.0, 6.5], "recados": [0.0, 7.0]}
const GRAVE := ["golpe", "paliza", "robo", "amenaza", "muerte", "chivatazo"]

static func _libro() -> Dictionary: return Partida.mundo.get_or_add("telefonos", {})
static func tiene(id: String) -> bool: return Partida.mundo.get("telefonos", {}).has(id)
static func borrar(id: String) -> void: _libro().erase(id); Partida.mundo.get("guasa", {}).erase(id)

# --- lo ya hablado: mundo.guasa = {clave: {n: nombre, m: minuto, l: [[de, texto]…]}}. La clave es la persona o, si no está en la agenda, «m:» y quien firma.
const HILOS := 14                # conversaciones que se guardan; al empezar otra, se va la más vieja
const RENGLONES := 12            # y lo último que se dijo en cada una
static func anota(k: String, n: String, de: String, t: String) -> void:
	var g: Dictionary = Partida.mundo.get_or_add("guasa", {})
	if not g.has(k):
		g[k] = {"n": n, "m": 0, "l": []}
		while g.size() > HILOS:
			var viejo := ""
			for x: String in g: if x != k and (viejo == "" or int(g[x].m) < int(g[viejo].m)): viejo = x
			g.erase(viejo)
	var h: Dictionary = g[k]; h.m = Tiempo.minuto; h.l.append([de, t]); while h.l.size() > RENGLONES: h.l.pop_front()

static func hablado(k: String) -> Dictionary: return Partida.mundo.get("guasa", {}).get(k, {})
static func hablados() -> Array:
	## [{k, n, m, l}], lo más reciente primero.
	var g: Dictionary = Partida.mundo.get("guasa", {}); var r := []; for k: String in g: if g[k].l: r.append({"k": k, "n": g[k].n, "m": g[k].m, "l": g[k].l})
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.m > b.m if a.m != b.m else a.k < b.k); return r

static func apuntar(id: String) -> bool:
	if id == "" or not Catalogo.hay("persona", id) or (_libro().size() >= TOPE and not tiene(id)): return false
	if not tiene(id): _libro()[id] = Tiempo.minuto
	return true

static func contactos() -> Array:
	## [{id, nombre}], por orden alfabético.
	var l := Array(Partida.mundo.get("telefonos", {}).keys()).map(func(x: String) -> Dictionary: return {"id": x, "nombre": Hebras.nombre(x)})
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.nombre.naturalnocasecmp_to(b.nombre) < 0); return l

static func pide(id: String) -> String:
	## Qué hace si le pides el teléfono: «si», «largas» o «no».
	var v := Poblacion.relacion(id, Partida.personaje.id, "confianza"); var n: int = PIDE.get(Voces.conducta(id), 25)
	return "no" if Charla.recuerdo(id) or v * 5 < n * 2 else ("si" if v >= n else "largas")

static func _delante(id: String) -> bool:
	## A dos pasos de ti: para eso no hace falta el móvil.
	var p: Dictionary = Partida.personaje; var aqui: Variant = null; var tu: Variant = p.get("casilla")
	if Juego.i != null and Juego.i.vista != null and Juego.i.jugador != null:
		var v: Variant = Juego.i.vista.vecinos.get(id); tu = Juego.i.jugador.actor.casilla; aqui = v.casilla if is_instance_valid(v) else null
	else:
		var b := Poblacion.donde(id, Tiempo.minuto)
		if b.get("lugar", "") == p.get("lugar", "-") and b.get("casilla") is Array: aqui = Vector2i(int(b.casilla[0]), int(b.casilla[1]))
		if tu is Array: tu = Vector2i(int(tu[0]), int(tu[1]))
	return aqui != null and tu is Vector2i and maxi(absi(aqui.x - tu.x), absi(aqui.y - tu.y)) <= 2

static func contesta(id: String, m: int) -> Dictionary:
	## Le escribiste en el minuto `m`. {estado, cuando}: «contesta» en ese minuto; «visto»: lo lee entonces y no dice nada; «bloqueo»;
	## «nada»: no le llega (ni vivo ni despierto… o sin teléfono que valga); «delante»: lo tienes al lado. Los que no contestan, cuando = -1.
	if not tiene(id) or not Catalogo.hay("persona", id) or not Poblacion.cambio(id, "vivo", true) or Poblacion.cambio(id, "caido"): return {"estado": "nada", "cuando": -1}
	var r := Charla.recuerdo(id)
	if r.get("h", "") in GRAVE or Poblacion.relacion(id, Partida.personaje.id, "confianza") <= -25: return {"estado": "bloqueo", "cuando": -1}
	if _delante(id): return {"estado": "delante", "cuando": m}
	var t := Voces.tipo(id); var d: Array = DUERME.get(t, DUERME.trabajo); var n := absi(hash([Partida.mundo.get("semilla", 0), id, m])); var c := Voces.conducta(id)
	if Tiempo.entre(d[0], d[1], m):                        # de noche no se contesta: al levantarse
		var h := fposmod(d[1] - Tiempo.hora(m), 24.0); return {"estado": "contesta", "cuando": m + int(h * 60.0) + 1 + n % 40}
	var ganas: int = {"mal": 30, "regular": 8, "bien": 2}[Voces.humor(id, m)] + (10 if c in ["hosco", "solitario"] else 0)
	var tarda: int = {"joven": 3, "mayor": 35, "trabajo": 25, "noche": 12}.get(t, 15) * (3 if Poblacion.donde(id, m).get("lugar", "") == "~trabajo" or Voces.le_pasa(id, m) == "prisa" else 1)
	return {"estado": "visto" if n / 64 % 100 < ganas else "contesta", "cuando": m + 1 + n % tarda}

static func letra(id: String) -> String:
	## Cómo escribe: «gritos», «puntos», «suelto» o «normal». Siempre igual.
	var l: Array = {"mayor": ["gritos", "gritos", "puntos", "puntos", "normal"], "joven": ["suelto", "suelto", "suelto", "normal"], "noche": ["normal", "suelto"]}.get(Voces.tipo(id), ["normal", "normal", "normal", "suelto", "puntos"])
	return l[Voces._azar([id, "letra"], l.size())]

static func escribe(f: String, como: String) -> String:
	## La misma frase, tecleada por esa persona. Lo que cuenta el narrador («*») y lo que dices tú no se tocan.
	if f.begins_with("*") or f.begins_with("Tú: ") or como == "normal": return f
	if como == "puntos": return f.replace("...", "…").replace(". ", "… ").trim_suffix(".") + ("" if f.ends_with("?") or f.ends_with("!") or f.ends_with("…") else "…")
	for c in [["¿", ""], ["¡", ""], ["«", "\""], ["»", "\""], ["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["Á", "A"], ["É", "E"], ["Í", "I"], ["Ó", "O"], ["Ú", "U"]]: f = f.replace(c[0], c[1])
	if como == "gritos": return f.to_upper().trim_suffix(".")
	f = f.to_lower().trim_suffix(".")
	for c in [[" que ", " q "], ["porque ", "pq "], ["tambien", "tb"]]: f = f.replace(c[0], c[1])
	return f

static func _di(clase: String, id: String) -> Array:
	return Charla.elegir(clase, id).map(func(x: String) -> String: return escribe(x, letra(id)))

static func montar(id: String, te_escribe := false) -> Dictionary:
	## La conversación como ficha de diálogo normal. Con «te_escribe», empieza la otra persona.
	var e := contesta(id, Tiempo.minuto); var nodos := {}; var f := {"id": "chat/" + id, "quien": Hebras.nombre(id) if Catalogo.hay("persona", id) else "", "inicio": [{"ir": "hola"}], "nodos": nodos, "paciencia": maxi(2, Voces.paciencia(id)) if Catalogo.hay("persona", id) else 1}
	var nadie: bool = e.estado != "contesta" and not (te_escribe and e.estado in ["visto", "delante"])      # si acaba de escribirte, lee lo que contestes
	if te_escribe and Catalogo.hay("persona", id): nodos["hola"] = {"t": _di("g_hebra" if Hebras.toca(id) else "g_escribe", id)}
	else:
		var tuyo := "Tú: " + str(Charla.elegir("g_p_hola", id)[0]) if Catalogo.hay("persona", id) else "*Ese número ya no está."
		match e.estado:
			"nada": nodos["hola"] = {"t": [tuyo, "*Un solo tic. No le ha llegado."]}
			"bloqueo": nodos["hola"] = {"t": [tuyo, "*Un solo tic. La foto ya no se ve. Te ha bloqueado."]}
			"visto": nodos["hola"] = {"t": [tuyo, "*Dos tics azules. Escribiendo…", "*Ya no escribe."]}
			"delante": nodos["hola"] = {"t": [tuyo, "*Suena un móvil a dos pasos. Lo mira, te mira y se lo guarda."]}
			_:
				if e.cuando - Tiempo.minuto > 180: nodos["hola"] = {"t": [tuyo, "*Última vez, hace un rato largo. A estas horas duerme."]}; nadie = true
				else: nodos["hola"] = {"antes": [{"charlado": id}], "t": [tuyo] + _di("g_hebra" if Hebras.toca(id) else "g_hola", id)}
	if nadie: return f
	var ops := []; var suyas := {"hola": []}
	_replicar(nodos, suyas, "hola", id)
	for c in TEMAS:
		var l := _di(c, id)
		if l.is_empty(): continue
		nodos[c] = {"t": l}; suyas[c] = []; _replicar(nodos, suyas, c, id)
		ops.append({"t": Charla.elegir("p_" + c, id)[0], "ir": c, "clave": c})
	nodos["adios"] = {"t": _di("g_adios", id)}; nodos["corta"] = {"t": _di("g_corta", id)}
	ops.append({"t": Charla.elegir("p_g_adios", id)[0], "ir": "adios"})
	for n in suyas:
		nodos[n].op = suyas[n] + ops.filter(func(o: Dictionary) -> bool: return o.get("clave", "") != n); nodos[n].ir = "corta"
	return f

static func _replicar(nodos: Dictionary, suyas: Dictionary, c: String, id: String) -> void:
	for r in Charla._replicas.duplicate():
		var n := "%s_%d" % [c, suyas[c].size()]; var q := {"t": r.t, "ir": n, "replica": true, "clave": "r_" + c}
		if r.has("rasgo"): q["rasgo"] = r.rasgo
		nodos[n] = {"t": Charla._nombres(r.r, id).map(func(x: String) -> String: return escribe(x, letra(id)))}; if r.has("trato"): nodos[n]["antes"] = [{"trato": r.trato}]
		suyas[c].append(q); suyas[n] = []

static func escriben(l: Dictionary) -> String:
	## Como mucho una vez al día, alguien de tu agenda te escribe porque sí. Devuelve quién, o vacío. `l` es el libro de Mensajes.
	var t: Array = Partida.mundo.get("telefonos", {}).keys(); var dia := Tiempo.minuto / 1440; var n := absi(hash([Partida.mundo.get("semilla", 0), dia, "guasa"]))
	if t.is_empty() or n % 100 >= 20 + mini(t.size(), 20) * 2 or Tiempo.minuto % 1440 / 60 != 9 + n / 100 % 13: return ""
	var id: String = t[n / 2000 % t.size()]
	if ("chat/" + id) in l.sin or l.sin.size() >= 5 or contesta(id, Tiempo.minuto).estado != "contesta" or contesta(id, Tiempo.minuto).cuando - Tiempo.minuto > 180: return ""
	l.sin.append("chat/" + id); return Hebras.nombre(id)

static func revisar() -> PackedStringArray:
	## Al cargar: fuera los números de quien ya no existe, y nunca más de los que caben.
	var r: PackedStringArray = []; var d: Variant = Partida.mundo.get("telefonos", {})
	if not d is Dictionary: Partida.mundo.telefonos = {}; r.append("agenda ilegible: vacía"); return r
	for vale in [func(id: Variant) -> bool: return Catalogo.hay("persona", str(id)), func(_id: Variant) -> bool: return d.size() <= TOPE]:
		for id in d.keys(): if not vale.call(id): d.erase(id); r.append("número de «%s», retirado" % id)
	var g: Variant = Partida.mundo.get("guasa", {})
	if not g is Dictionary: Partida.mundo.guasa = {}; r.append("conversaciones ilegibles: ninguna"); return r
	for k in g.keys():
		var h: Variant = g[k]
		if not h is Dictionary or not h.get("n") is String or not Repaso.num(h.get("m")) or not h.get("l") is Array or not h.l.all(func(x: Variant) -> bool: return x is Array and x.size() == 2 and x[0] is String and x[1] is String): g.erase(k); r.append("conversación con «%s» que no se entiende, fuera" % k)
		elif h.l.size() > RENGLONES: h.l = h.l.slice(-RENGLONES)
	while g.size() > HILOS: g.erase(g.keys()[0])
	return r
