class_name Repaso
## La forma de lo que viene de un archivo. Aquí solo se mira que cada cosa sea lo que tiene que ser (una lista, un número, un texto); si no lo es,
## vuelve a su valor de partida y se anota. Lo que significa cada cosa lo revisa después su sistema (Partida.revisar).
const MIRA := ["abajo", "arriba", "izquierda", "derecha"]

static func num(v: Variant) -> bool: return v is int or (v is float and is_finite(v))
static func par(v: Variant) -> bool: return v is Array and v.size() == 2 and num(v[0]) and num(v[1])

static func _pon(d: Dictionary, k: String, vale: bool, por: Variant, r: PackedStringArray) -> void:
	if vale: return
	if d.has(k): r.append("«%s» no se entiende, vuelve a su valor de partida" % k)
	d[k] = por

static func _quita(d: Dictionary, k: String, vale: bool, r: PackedStringArray, de := "") -> void:
	if d.has(k) and not vale: d.erase(k); r.append("%s«%s» no se entiende, fuera" % [de + ": " if de else "", k])

static func mundo(m: Dictionary) -> PackedStringArray:
	var r: PackedStringArray = []; var inicio := Tiempo.de_fecha("2027-01-01", "07:10")
	_pon(m, "minuto", num(m.get("minuto")) and m.minuto >= inicio - 1440, inicio, r); m.minuto = int(m.minuto)
	_pon(m, "jugado", num(m.get("jugado")) and m.jugado >= 0.0, 0.0, r)
	for k in ["hechos", "personas", "relaciones", "cosas", "historia", "viviendas"]: _pon(m, k, m.get(k) is Dictionary, {}, r)
	_pon(m, "agenda", m.get("agenda") is Array, [], r)
	_quita(m, "charla", _charla(m.get("charla")), r)
	_quita(m, "mensajes", m.get("mensajes") is Dictionary and m.mensajes.get("ya") is Array and m.mensajes.get("sin") is Array, r)
	var pa: Variant = m.get("patrulla"); _quita(m, "patrulla", pa is Dictionary and par(pa.get("casilla")) and num(pa.get("cuando")) and pa.cuando < m.minuto + 1440 and pa.get("lugar") is String, r)
	_quita(m, "contador", m.get("contador") is Dictionary and num(m.contador.get("kwh")) and num(m.contador.get("desde")), r)
	if m.has("contador"): m.contador.desde = mini(int(m.contador.desde), m.minuto)
	_quita(m, "hebras", m.get("hebras") is Dictionary, r)
	for id in m.get("hebras", {}).keys(): var h: Variant = m.hebras[id]; _quita(m.hebras, id, h is Dictionary and h.get("p") is String and h.get("e") is String and num(h.get("m")), r, "historias")
	_quita(m, "anclas", m.get("anclas") is Dictionary, r)
	for k in m.get("anclas", {}).keys(): _quita(m.anclas, k, par(m.anclas[k]), r, "anclas")
	_agenda(m, r)
	for id in m.personas.keys():
		if not m.personas[id] is Dictionary: m.personas.erase(id); r.append("%s: no se entiende, fuera" % id); continue
		_persona(m.personas[id], id, m.minuto, r)
	return r

static func _charla(c: Variant) -> bool:
	return c is Dictionary and c.get("dicho") is Array and c.get("gente") is Dictionary and c.gente.values().all(par)

static func _agenda(m: Dictionary, r: PackedStringArray) -> void:
	## Cada suceso, con su minuto y en orden. Los que aún no han llegado y no están (escritos después de empezar esta partida) se apuntan.
	var l := []; var hay := {}
	for a in m.agenda:
		if not a is Array or a.size() not in [2, 3] or not num(a[0]) or not a[1] is String or a.size() == 3 and not a[2] is Dictionary: r.append("suceso que no se entiende, retirado"); continue
		if not Catalogo.hay("suceso", a[1]): r.append("suceso desconocido «%s», retirado" % a[1]); continue
		if l.size() >= Tiempo.TOPE_AGENDA: r.append("agenda imposible de larga: se queda con lo primero"); break
		l.append([int(a[0]), a[1], a[2]] if a.size() == 3 and a[2] else [int(a[0]), a[1]]); hay[a[1]] = true
	for id: String in Catalogo.todas("suceso"):
		if hay.has(id) or not Catalogo.ficha("suceso", id).has("cuando"): continue
		var c: Dictionary = Catalogo.ficha("suceso", id).cuando; var t := Tiempo.de_fecha(c.fecha, c.hora)
		if t > m.minuto: l.append([t, id])
	# a la misma hora, en el orden en que estaban: por eso el puesto entra en la comparación
	var puesto := range(l.size()); puesto.sort_custom(func(a: int, b: int) -> bool: return l[a][0] < l[b][0] if l[a][0] != l[b][0] else a < b); m.agenda = puesto.map(func(k: int) -> Array: return l[k])

static func _persona(p: Dictionary, id: String, ahora: int, r: PackedStringArray) -> void:
	_quita(p, "vivo", p.get("vivo") is bool, r, id); _quita(p, "cosas", p.get("cosas") is Dictionary, r, id)
	var x: Variant = p.get("excepcion"); _quita(p, "excepcion", x is Dictionary and num(x.get("hasta")) and num(x.get("desde", 0)) and x.get("bloque") is Dictionary and x.bloque.get("lugar") is String and (not x.bloque.has("casilla") or par(x.bloque.casilla)), r, id)
	_quita(p, "salud", _salud(p.get("salud")), r, id)
	var c: Variant = p.get("caido"); _quita(p, "caido", c is Dictionary and c.get("lugar") is String and par(c.get("casilla")) and num(c.get("hasta")), r, id)
	if p.has("caido"):
		c = p.caido; if not c.get("mira") in MIRA: c.mira = "abajo"
		for k in ["desde", "hallan"]: if not num(c.get(k)): c[k] = ahora
		if c.has("ancla") and not par(c.ancla): c.erase("ancla")

static func _salud(s: Variant) -> bool:
	return s is Dictionary and num(s.get("sangra")) and s.get("medico") is bool and ["contundente", "letal", "agravado", "fecha", "falta", "pulso"].all(func(k: String) -> bool: return num(s.get(k)))

static func _corriente() -> String:
	## Lo que es todo el mundo mientras no se diga otra cosa.
	for id: String in Catalogo.todas("criatura"): if Catalogo.ficha("criatura", id).get("corriente", false): return id
	return ""

static func personaje(p: Dictionary, ahora: int) -> PackedStringArray:
	var r: PackedStringArray = []
	var fija := {"id": "jugador", "nombre": "Sin nombre", "criatura": _corriente(), "lugar": "piso"}
	for k: String in fija: _pon(p, k, p.get(k) is String and p[k] != "", fija[k], r)
	_pon(p, "criatura", Catalogo.hay("criatura", p.criatura), fija.criatura, r)
	_pon(p, "vivo", p.get("vivo") is bool, true, r); _pon(p, "mira", p.get("mira") in MIRA, "abajo", r)
	p.get_or_add("casilla", null); _pon(p, "casilla", p.casilla == null or par(p.casilla), null, r); if p.casilla != null: p.casilla = [int(p.casilla[0]), int(p.casilla[1])]
	_pon(p, "aspecto", p.get("aspecto") is Dictionary, {}, r); _pon(p, "cosas", p.get("cosas") is Dictionary, Equipo.vacio(), r)
	_pon(p, "diario", p.get("diario") is Array and p.diario.all(func(x: Variant) -> bool: return x is String), p.diario.filter(func(x: Variant) -> bool: return x is String) if p.get("diario") is Array else [], r)
	_quita(p, "destino", p.get("destino") is Array and (p.destino.is_empty() or p.destino.size() >= 3 and par(p.destino.slice(0, 2)) and p.destino[2] is String and (p.destino.size() == 3 or Catalogo.hay("mapa", str(p.destino[3])))), r)
	_quita(p, "salud", _salud(p.get("salud")), r)
	_pon(p, "voluntad", num(p.get("voluntad")), 3, r); _pon(p, "atributos", p.get("atributos") is Dictionary, {}, r)
	for a in Ficha.ATRIBUTOS: _pon(p.atributos, a, num(p.atributos.get(a)), 2, r)
	_pon(p, "necesidades", p.get("necesidades") is Dictionary, {}, r); var n: Dictionary = p.necesidades
	for k: String in Catalogo.ficha("criatura", p.criatura).get("necesidades", {}): _pon(n, k, num(n.get(k)) and n[k] <= ahora, ahora, r)
	return r
