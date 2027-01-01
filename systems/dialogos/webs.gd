class_name Webs
## El internet del juego: webs inventadas (content/webs) que cambian con el día y con lo que ha pasado. Nada sale a la red de
## verdad ni se guarda: cada página se monta al abrirla. El navegador solo ve cinco bloques ya resueltos: t, p, a, lista y foto.
##   web: {id, direccion, nombre, color, busca: [palabras], paginas: {nombre: {titulo, si?, cuerpo: [bloques]}}}
##   bloque: {t} | {p} | {a, va, op?} | {lista} | {foto}, con «si» si hace falta; y estos, que aquí se cambian por los de arriba:
##     {saca: clase, n, salta?, cada?: días que aguantan, enlace?: solo el titular}   {prevision: días}   {esquelas: cuántas}
##   pieza (content/noticias): {id, clase, si?, peso?, t?, cuerpo: [bloques], firma?: la escribe un vecino, suceso?: [hechos], tuyo?: lo hiciste tú}
const BLOQUES := ["t", "p", "a", "lista", "foto"]
const PROPIOS := ["saca", "prevision", "esquelas"]
const FRESCO := 12               # días que un suceso sigue siendo noticia
const SALEN := ["insulto", "empujon", "golpe", "paliza", "robo", "muerte", "infidelidad", "ruptura", "ayuda"]
static var _por_clase := {}
static var _vistos := []         # sucesos recientes, con su hora: se miran como mucho una vez por hora del juego
static var _cuando := []
static var _usadas := {}         # en una misma página no sale dos veces la misma pieza

static func piezas(clase: String) -> Array:
	if _por_clase.is_empty():
		for p in Catalogo.todas("noticia").values(): _por_clase.get_or_add(p.clase, []).append(p)
	return _por_clase.get(clase, [])

static func _nota(de: Array) -> int: return absi(hash([Partida.mundo.get("semilla", 0)] + de))

static func ver(va: String) -> Dictionary:
	## Una página lista para pintar: {sitio, nombre, direccion, color, titulo, cuerpo}. Si no existe, la que dice que no existe.
	var s := va.get_slice("/", 0); var q := va.substr(s.length() + 1); if q == "": q = "inicio"
	if not Catalogo.hay("web", s): return ver("que/nada")
	var w: Dictionary = Catalogo.ficha("web", s); var r := {"sitio": s, "nombre": w.nombre, "color": w.color, "direccion": w.direccion + ("" if q == "inicio" else "/" + q.replace(":", "-").replace("_", "-")), "titulo": "", "cuerpo": []}
	_usadas = {}; var antes := Narrativa.otro; Narrativa.otro = ""
	if q.begins_with("n:"): _articulo(q, r)
	elif q.begins_with("u:"): _perfil(q.substr(2), r)
	elif w.paginas.has(q) and Narrativa.cumple(w.paginas[q].get("si", [])): r.titulo = _texto(w.paginas[q].titulo, {}); r.cuerpo = _llano(w.paginas[q].cuerpo, {}, s)
	Narrativa.otro = antes
	return r if r.cuerpo or s == "que" else ver("que/nada")

static func pulsa(b: Dictionary) -> String:
	## Al tocar un enlace: lo que provoca, y a dónde lleva.
	Narrativa.aplicar(b.get("op", [])); return b.get("va", "")

static func buscar(que: String) -> Array:
	## Resultados [{nombre, direccion, va}], los mejores primero. También encuentra a vecinos por su nombre.
	var l := Array(_pelado(que).split(" ", false)).filter(func(x: String) -> bool: return x.length() > 2); var r := []; var todo := _pelado(que).strip_edges()
	if todo.length() < 3: return r
	for w in Catalogo.todas("web").values():
		var n := 9 if _pelado(w.nombre).strip_edges() == todo else 0; var mejor := 0; var pag := "inicio"
		for x in l:
			if _pelado(w.nombre + " " + w.direccion).contains(x): n += 3
			for b in w.busca: if _pelado(b).begins_with(x) or x.begins_with(_pelado(b)): n += 2; break
		for p in w.paginas:
			var k := l.filter(func(x: String) -> bool: return x in _pelado(w.paginas[p].titulo)).size()
			if k > mejor and not w.paginas[p].has("si") and p != "nada": mejor = k; pag = p
		if n + mejor: r.append([n + mejor, {"nombre": w.nombre if pag == "inicio" else "%s: %s" % [w.nombre, _texto(w.paginas[pag].titulo, {})], "direccion": w.direccion, "va": "%s/%s" % [w.id, pag]}])
	r.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); r = r.slice(0, 6).map(func(x: Array) -> Dictionary: return x[1])
	var n := 0
	for id in Catalogo.todas("persona"):
		if n == 3: break
		if _publico(id) and _pelado(Hebras.nombre(id)) == todo: n += 1; r.append({"nombre": Hebras.nombre(id) + " en Corrala", "direccion": Catalogo.ficha("web", "corrala").direccion, "va": "corrala/u:" + id})
	return r

static func _pelado(t: String) -> String:
	t = t.to_lower()
	for c in [["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["ü", "u"], ["¿", ""], ["?", ""], ["¡", ""], ["!", ""], [".", " "], [",", " "]]: t = t.replace(c[0], c[1])
	return t

# --- lo que ha pasado en la partida
static func sucesos() -> Array:
	## Lo último que se recuerda por ahí: [{h, quien, a, m, sabe: [quien lo vio o lo oyó]}], de lo más nuevo a lo más viejo. Sale de los recuerdos de la gente.
	var t := Vida.c.t; var ahora := [Partida.mundo.get("semilla", 0), Tiempo.minuto / 60, t.get_instance_id(), Vida._dados]
	if _cuando == ahora: return _vistos
	_cuando = ahora; var por := {}; var desde := Tiempo.minuto - FRESCO * 1440; var de: PackedInt32Array = []
	for h in SALEN: de.append(t.n_hecho(h))
	var g := t.r_grav; var mi := t.r_min; var he := t.r_hecho
	for s in g.size():
		if g[s] == 0 or mi[s] < desde or mi[s] > Tiempo.minuto or not (he[s] in de) or t.r_quien[s] < 0 or t.r_a[s] < 0 or t.r_quien[s] == t.r_a[s]: continue
		var k := [t.r_quien[s], t.r_a[s], he[s]]
		if not por.has(k): por[k] = {"h": t.hechos[he[s]], "quien": t.ids[k[0]], "a": t.ids[k[1]], "m": mi[s], "sabe": []}
		por[k].m = mini(por[k].m, mi[s]); var i := s / Trato.RECUERDOS
		if i != k[0] and i != k[1] and por[k].sabe.size() < 4: por[k].sabe.append(t.ids[i])
	_vistos = por.values(); _vistos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.m > b.m if a.m != b.m else str(a) < str(b)); _vistos = _vistos.slice(0, 40)
	return _vistos

static func _clave(x: Dictionary) -> String: return str(absi(hash([x.quien, x.a, x.h])) % 1000000)

static func _publico(id: String) -> bool:
	return str(Poblacion.ficha(id).get("dialogo", "")).begins_with("vecino/") and Poblacion.cambio(id, "vivo", true)

# --- montar
static func _llano(l: Array, con: Dictionary, s: String) -> Array:
	var r := []
	for b: Dictionary in l:
		if not Narrativa.cumple(b.get("si", [])): continue
		if b.has("saca"): r.append_array(_saca(b, s))
		elif b.has("prevision"): r.append({"lista": _prevision(int(b.prevision))})
		elif b.has("esquelas"): r.append_array(_esquelas(int(b.esquelas)))
		else:
			var x := b.duplicate(true); x.erase("si")
			for k in ["t", "p", "a", "foto"]: if x.has(k): x[k] = _texto(x[k], con)
			if x.has("op"): x.op = x.op.map(func(e: Dictionary) -> Dictionary: return {"diario": _texto(e.diario, con)} if e.has("diario") else e)
			if x.has("lista"): x.lista = x.lista.map(func(q: String) -> String: return _texto(q, con))
			r.append(x)
	return r

static func _saca(b: Dictionary, s: String) -> Array:
	## Elige las piezas de hoy: primero lo que ha pasado, luego lo más concreto y, entre iguales, al azar del día.
	var dia := Tiempo.minuto / 1440 / int(b.get("cada", 1)); var l := []; var quedan := sucesos().duplicate()
	for p in piezas(b.saca):
		if _usadas.has(p.id): continue
		var con := {}
		if p.has("suceso"):
			for x in quedan:
				if not (x.h in p.suceso) or (x.quien == Partida.personaje.id) != p.get("tuyo", false) or x.a == Partida.personaje.id or (p.get("firma", false) and x.sabe.filter(_publico).is_empty()): continue
				if x.h == "muerte" or _nota([p.id, _clave(x)]) % 3 == 0 or p.get("tuyo", false): con = x; break      # una muerte sale siempre
			if con.is_empty(): continue
		if not p.get("firma", false) and not Narrativa.cumple(p.get("si", [])): continue
		l.append([p.get("si", []).size() * 2 + int(p.get("peso", 0)) + (6 if p.has("suceso") else 0), _nota([dia, p.id]), p, con])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] if x[0] != y[0] else x[1] > y[1])
	var r := []; var n := 0; var contados := {}; var autores := {}; var salta := int(b.get("salta", 0)); var n_pide := int(b.n) + salta
	var hechos := l.filter(func(x: Array) -> bool: return x[3].has("h")); var resto := l.filter(func(x: Array) -> bool: return not x[3].has("h"))
	while n < n_pide and (hechos or resto):                    # de cada tres, una es de sucesos
		var x: Array = hechos.pop_front() if hechos and (contados.size() * 3 <= n or resto.is_empty()) else resto.pop_front()
		var p: Dictionary = x[2]; var con: Dictionary = x[3]
		if con.has("h") and contados.has(_clave(con)): continue      # de cada suceso se habla una vez por página
		if p.get("firma", false):                              # quién lo firma se busca solo para lo que va a salir
			con = con.duplicate(); con["autor"] = _firma(p, con, dia)
			if con.autor == "" or autores.has(con.autor): continue
			autores[con.autor] = true
		_usadas[p.id] = true; n += 1; if con.has("h"): contados[_clave(con)] = true
		if n <= salta: continue
		if b.get("enlace", false): r.append({"a": _texto(p.t, con), "va": "%s/n:%s%s" % [s, p.id.get_slice("/", 1), ":" + _clave(con) if con.has("h") else ""]}); continue
		if con.has("autor"): r.append({"a": Hebras.nombre(con.autor), "va": "corrala/u:" + con.autor})
		elif p.has("t"): r.append({"t": _texto(p.t, con)})
		var antes := Narrativa.otro; Narrativa.otro = con.get("autor", ""); r.append_array(_llano(p.cuerpo, con, s)); Narrativa.otro = antes
	for k in range(r.size() - 1, 0, -1): if r[k].has("lista") and r[k - 1].has("lista"): r[k - 1].lista.append_array(r[k].lista); r.remove_at(k)
	return r

static func _firma(p: Dictionary, con: Dictionary, dia: int) -> String:
	## Quién lo publica: alguien que lo sabe o, si no es de nadie en concreto, un vecino con quien encaje.
	var l: Array = con.sabe.filter(_publico) if con.has("h") else []
	if l: return l[_nota([p.id]) % l.size()]
	var t := Catalogo.todas("persona").keys(); var antes := Narrativa.otro; var r := ""
	for k in 40:
		var id: String = t[_nota([dia, p.id, k]) % t.size()]; Narrativa.otro = id
		if _publico(id) and Narrativa.cumple(p.get("si", [])): r = id; break
	Narrativa.otro = antes; return r

static func _articulo(q: String, r: Dictionary) -> void:
	## n:pieza o n:pieza:suceso. Si ya no es noticia, no está.
	for p in Catalogo.todas("noticia").values():
		if p.id.get_slice("/", 1) != q.get_slice(":", 1) or not p.has("t"): continue
		var con := {}
		if p.has("suceso"):
			for x in sucesos(): if _clave(x) == q.get_slice(":", 2): con = x
			if con.is_empty(): return
		r.titulo = _texto(p.t, con); _usadas[p.id] = true; r.cuerpo = _llano(p.cuerpo, con, r.sitio); return

static func _perfil(id: String, r: Dictionary) -> void:
	if not Catalogo.hay("persona", id) or not _publico(id): return
	r.titulo = Hebras.nombre(id); Narrativa.otro = id; var con := {"autor": id}; var l := piezas("perfil").filter(func(p: Dictionary) -> bool: return Narrativa.cumple(p.get("si", [])))
	if l: r.cuerpo = _llano(l[_nota([id, "perfil"]) % l.size()].cuerpo, con, "corrala")
	var pa := Charla.pareja(id); r.cuerpo.append({"lista": ["Vive en " + _zona(Voces.barrio(id)), "Conoce a %d personas" % maxi(1, Vida.conocidos(id).size())]})
	if pa != "" and _publico(pa): r.cuerpo.append({"a": "Comparte casa o cosas con " + Hebras.nombre(pa), "va": "corrala/u:" + pa})

static func _prevision(n: int) -> Array:
	## Acierta siempre: es el mismo cielo que va a hacer.
	var r := []; var hoy := Tiempo.minuto / 1440
	for d in n:
		var moja := []
		for k in 4: if Tiempo.llueve((hoy + d) * 1440 + k * 360 + 60) and (d > 0 or (k + 1) * 360 > Tiempo.minuto % 1440): moja.append(["de madrugada", "por la mañana", "por la tarde", "por la noche"][k])
		var nombre: String = ["Hoy", "Mañana"][d] if d < 2 else (Tiempo.DIAS[Tiempo.partes((hoy + d) * 1440).weekday] as String).capitalize()
		r.append("%s: %s" % [nombre, "no llueve" if moja.is_empty() else ("llueve todo el día" if moja.size() == 4 else "llueve " + ", ".join(moja.slice(0, -1)) + (" y " if moja.size() > 1 else "") + moja[-1])])
	return r

static func _esquelas(n: int) -> Array:
	var l := []
	for id in Partida.mundo.personas:
		var m := int(Partida.mundo.personas[id].get("murio", -1))
		if not Partida.mundo.personas[id].get("vivo", true) and m >= 0 and id != Partida.personaje.id and Catalogo.hay("persona", id): l.append([m, id])
	l.sort(); l.reverse(); var r := []
	for x in l.slice(0, n): r.append({"t": Hebras.nombre(x[1])}); r.append({"p": "Descansó %s. Era de %s. Quienes le conocían lo dicen más bajito que esto." % [_dia(x[0]), _zona(Voces.barrio(x[1]))]})
	return r

static func _zona(z: String) -> String:
	for x in Ciudad.zonas(): if x.id == z: return x.nombre
	return "Córdoba"

static func _quien(id: String) -> String: return Hebras.nombre(id) if Catalogo.hay("persona", id) else "alguien"

static func _dia(m: int) -> String:
	var d := Tiempo.minuto / 1440 - m / 1440; var p := Tiempo.partes(m)
	return "hoy" if d <= 0 else ("ayer" if d == 1 else ("el " + Tiempo.DIAS[p.weekday] if d < 7 else "el %d de %s" % [p.day, Tiempo.MESES[p.month - 1]]))

static func _texto(t: String, con: Dictionary) -> String:
	## Los huecos son datos de verdad: nombres, días y barrios. {barrio:petra} es donde vive Petra en esta partida.
	if not "{" in t: return t
	while "{barrio:" in t: var h := t.get_slice("{barrio:", 1).get_slice("}", 0); t = t.replace("{barrio:%s}" % h, _zona(Hebras.barrio(h)))
	if con.has("h"): t = t.replace("{quien}", _quien(con.quien)).replace("{a}", _quien(con.a)).replace("{dia}", _dia(con.m)).replace("{barrio}", _zona(Voces.barrio(con.a)))
	if con.has("autor"): t = t.replace("{barrio}", _zona(Voces.barrio(con.autor)))
	return Narrativa.texto(t.replace("{hoy}", Tiempo.fecha_larga()))
