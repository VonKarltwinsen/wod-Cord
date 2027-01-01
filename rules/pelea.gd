class_name Pelea
## Una pelea en directo, sin saber nada de la pantalla: quién está, en qué momento de su golpe, y qué pasa cuando llega. Sirve igual desde arriba,
## en primera persona, para los vecinos y para simular mil combates. Los tiempos están en content/pelea/tempo.json.
## No hay azar: si ves que un golpe te da, te da; si lo paras a tiempo, lo has parado.
signal suceso(que: String, datos: Dictionary)      # prepara, falla, esquivado, parada, bloqueado, guardia_rota, golpe, derriba, desarma, sangra, cae, muere, huye, se_rinde, fin
const ACTIVOS := ["libre", "prepara", "pega", "recupera", "bloquea", "esquiva", "aturdido", "derribado", "ocupado"]
const CARA := {"rapido": ["boca", "ojo_i", "nariz", "ojo_d"], "fuerte": ["pomulo_i", "ojo_d", "ceja_i", "boca"]}      # dónde suele dar cada golpe
var gente: Array[Combatiente] = []
var t := 0.0
var acabada := false
var sin_fin := false             # en la calle no acaba porque caiga uno: pueden venir más. Y a quien huye o se entrega también se le puede pegar
var minuto := 0
static func tempo() -> Dictionary: return Catalogo.ficha("pelea", "tempo")

func entra(c: Combatiente) -> Combatiente: c.pelea = self; gente.append(c); return c

func rivales(c: Combatiente) -> Array[Combatiente]:
	return gente.filter(func(o: Combatiente) -> bool: return o.bando != c.bando and o.en_pie())

func rival(c: Combatiente) -> Combatiente:
	var m: Combatiente = null
	for o in rivales(c): if m == null or o.pos.distance_squared_to(c.pos) < m.pos.distance_squared_to(c.pos): m = o
	return m

func paso(d: float) -> void:
	if acabada: return
	d = minf(d, 0.05) * float(tempo().ritmo); t += d
	for c in gente: c.avanza(d)
	var bandos := {}
	for c in gente: if c.en_pie(): bandos[c.bando] = true
	if bandos.size() < 2 and not sin_fin: acabada = true; suceso.emit("fin", {"bando": bandos.keys()[0] if bandos.size() else ""})

func golpea(a: Combatiente) -> void:
	## El momento del impacto: decide una sola vez a quién da y cómo.
	var m: Combatiente = null; var mejor := INF
	for o in gente:
		if o.bando == a.bando or not (o.en_pie() or (sin_fin and o.estado in ["rendido", "fuera"])): continue
		var r := o.pos - a.pos; var l := r.length()
		if l <= a.alcance() and l < mejor and (l < 0.3 or r.normalized().dot(a.rumbo) > 0.55): m = o; mejor = l
	if m == null: suceso.emit("falla", {"de": a}); return
	var g: Dictionary = tempo().golpes[a.golpe]; var ar := a.datos_arma(); var q := {"de": a, "a": m, "golpe": a.golpe, "arma": a.arma}; var hacia := (m.pos - a.pos).normalized() if mejor > 0.01 else a.rumbo
	if m.libra(): suceso.emit("esquivado", q); return
	var danyo := a.danyo(); var b: Dictionary = tempo().bloqueo
	if m.estado == "bloquea" and m.rumbo.dot(-hacia) > 0.35:
		if m.t_estado <= m.ventana(ar.danyo == "letal"):
			a.aturdir(float(tempo().parada.aturde)); m.aliento = minf(m.aliento + 8, m.aliento_max()); suceso.emit("parada", q)
			if m.arma == "punos" and a.arma != "punos" and int(m.ficha.atributos.fuerza) + m.hab("pelea") >= int(tempo().desarme): suceso.emit("desarma", q); a.arma = "punos"      # le coge la muñeca y se la quita
			return
		m.gasta(float(b.aliento) * float(g.fuerza) * (float(ar.peso)))
		if m.aliento > 0.0: q.merge(Salud.recibir(m.ficha, ar.danyo, danyo * (float(b.manos_contra_filo) if ar.danyo == "letal" and m.arma == "punos" else float(b.deja_pasar[ar.danyo])), minuto)); m.empuje = hacia * float(g.empuja) * 0.5; suceso.emit("bloqueado", q); _mira_si_cae(m, q); return
		m.aturdir(0.7); suceso.emit("guardia_rota", q)
	var d: Dictionary = tempo().derribo; var tumba: bool = ar.danyo == "contundente" and a.golpe == "fuerte" and m.estado != "derribado" and danyo > (float(d.base) + float(d.por_resistencia) * int(m.ficha.atributos.resistencia)) * (0.55 + 0.45 * m.aliento / m.aliento_max())
	q.merge(Salud.recibir(m.ficha, ar.danyo, danyo, minuto)); m.empuje = hacia * float(g.empuja) * (1.25 if tumba else 1.0); m.duele(-hacia, a.golpe, a.serie)
	if m.zona == "cara" and ar.danyo == "contundente" and q.puntos >= 4: Salud.marca(m.ficha, CARA[a.golpe][(a.serie + m.serie_dolor) % 4], q.puntos / 16.0, minuto)      # los flojos no dejan señal
	if tumba: m.derriba(float(d.dura)); q.derriba = true
	else: m.encaja(float(g.aturde), a.golpe == "fuerte")
	suceso.emit("golpe", q); _mira_si_cae(m, q)

func estampa(c: Combatiente) -> void:
	## Lo han empujado contra una pared o un mueble: duele y deja un momento vendido. Saber dónde se pelea también cuenta.
	c.empuje = Vector2.ZERO
	if c.estado == "derribado" or c.estado == "aturdido" and c.golpe == "pared": return
	var q := {"de": null, "a": c, "golpe": "fuerte", "arma": "punos"}; q.merge(Salud.recibir(c.ficha, "contundente", 4.0, minuto)); c.pon("aturdido", 0.75); c.golpe = "pared"; suceso.emit("estampado", q); _mira_si_cae(c, q)

func desangra(c: Combatiente, puntos: float) -> void:
	## Un corte abierto no espera a que acabe la pelea.
	Salud.pierde(c.ficha, puntos); var q := {"de": null, "a": c, "golpe": "", "arma": "navaja", "muere": not c.ficha.get("vivo", true)}; suceso.emit("sangra", q); _mira_si_cae(c, q)

func _mira_si_cae(m: Combatiente, q: Dictionary) -> void:
	if q.muere: m.pon("caido"); suceso.emit("muere", q)
	elif Salud.nivel(m.ficha) >= 7: m.pon("caido"); suceso.emit("cae", q)

func problemas() -> PackedStringArray:
	var r: PackedStringArray = []
	for c in gente:
		for p in Salud.problemas(c.ficha): r.append("%s: %s" % [c.id, p])
		if c.aliento < 0 or c.aliento > c.aliento_max() + 0.01: r.append("%s: aliento imposible %s" % [c.id, c.aliento])
		if not (c.estado in ACTIVOS + ["caido", "fuera", "rendido"]): r.append("%s: estado imposible %s" % [c.id, c.estado])
		if c.en_pie() and Salud.nivel(c.ficha) >= 7: r.append("%s: sigue en pie incapacitado" % c.id)
		if not c.pos.is_finite(): r.append("%s: posición imposible" % c.id)
	return r
