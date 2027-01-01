extends Node
## Lo que cada persona recuerda y sabe. Vale para cualquiera contra cualquiera; el jugador no es especial.
## mundo.memoria[id] = {"r": recuerdos, "s": datos, "o": objetivo}. Solo existe para quien tiene algo que recordar.
##   recuerdo: {q: quién lo hizo, h: qué, a: a quién, g: gravedad, m: minuto, n: veces, c: certeza 0-100, f: fuente, d: qué decidió}
##   dato:     clave -> {v: valor, c: certeza, f: fuente, m: minuto}    p. ej. "casa:jugador", "portal:jugador"
## Fuente: "propio" (me pasó), "vio", "siguio", o el id de quien se lo contó.
const TOPE_R := 10
const TOPE_S := 16
const GRAVE := 7             # lo grave no se olvida
const OLVIDO := 10 * 1440    # lo leve se olvida a los diez días por punto de gravedad

func de(id: String) -> Dictionary:
	return Partida.mundo.memoria.get(id, {})

func _abre(id: String) -> Dictionary:
	return Partida.mundo.memoria.get_or_add(id, {"r": [], "s": {}, "o": {}})

static func gravedad(h: String) -> int:
	return int(Catalogo.ficha("reglas", "conducta").hechos[h].gravedad)

func peso(r: Dictionary, minuto := -1) -> float:
	## Cuánto importa hoy: gravedad por certeza, menos lo que borra el tiempo.
	if minuto < 0: minuto = Tiempo.minuto
	var v := float(r.g) * float(r.c) / 100.0
	return v if int(r.g) >= GRAVE else v * clampf(1.0 - float(minuto - int(r.m)) / (OLVIDO * float(r.g)), 0.0, 1.0)

func recordar(id: String, quien: String, hecho: String, a_quien: String, fuente: String, certeza := 100) -> Dictionary:
	## Anota algo o refuerza lo que ya se recordaba. Devuelve el recuerdo.
	var m := _abre(id); var ahora := Tiempo.minuto
	for r in m.r:
		if r.q == quien and r.h == hecho and r.a == a_quien:
			if fuente == "propio" or fuente == "vio":
				r.n = mini(int(r.n) + 1, 99); r.g = mini(gravedad(hecho) + int(r.n) - 1, 10); r.m = ahora; r.f = fuente; r.d = ""
			r.c = maxi(r.c, certeza)
			return r
	var nuevo := {"q": quien, "h": hecho, "a": a_quien, "g": gravedad(hecho), "m": ahora, "n": 1, "c": certeza, "f": fuente, "d": ""}
	m.r.append(nuevo)
	if m.r.size() > TOPE_R: _olvida_el_menor(m.r)
	return nuevo

func _olvida_el_menor(l: Array) -> void:
	var peor := 0
	for i in l.size() - 1:                               # el último acaba de entrar
		if peso(l[i]) < peso(l[peor]): peor = i
	l.remove_at(peor)

func saber(id: String, clave: String, valor: Variant, certeza: int, fuente: String) -> void:
	var s: Dictionary = _abre(id).s
	if s.has(clave) and s[clave].v == valor: s[clave].c = maxi(s[clave].c, certeza); s[clave].m = Tiempo.minuto; return
	if s.has(clave) and int(s[clave].c) > certeza: return      # no cambia lo que cree más seguro
	s[clave] = {"v": valor, "c": certeza, "f": fuente, "m": Tiempo.minuto}
	if s.size() > TOPE_S:
		var vieja := ""
		for k in s: if k != clave and (vieja == "" or int(s[k].m) < int(s[vieja].m)): vieja = k
		s.erase(vieja)

func dato(id: String, clave: String, minimo := 60) -> Variant:
	## Lo que esa persona da por cierto, o null. Algunos datos los trae ya su ficha (un vecino sabe dónde vives).
	var d: Dictionary = de(id).get("s", {}).get(clave, {})
	if not d.is_empty(): return d.v if int(d.c) >= minimo else null
	return Poblacion.ficha(id).get("sabe", {}).get(clave) if Catalogo.hay("persona", id) else null

func peor(id: String, quien: String) -> Dictionary:
	## Lo que más le pesa de alguien.
	var r := {}
	for x in de(id).get("r", []):
		if x.q == quien and (r.is_empty() or peso(x) > peso(r)): r = x
	return r if not r.is_empty() and peso(r) >= 1.0 else {}

func perdonar(id: String, quien: String, cuanto: int) -> void:
	for x in de(id).get("r", []):
		if x.q == quien: x.g = maxi(int(x.g) - cuanto, 0); x.d = "perdon"
	var o: Dictionary = de(id).get("o", {})
	if o.get("contra", "") == quien: _abre(id).o = {}

func contar(de_quien: String, a: String, r: Dictionary) -> bool:
	## Boca a boca: cada vez se cree un poco menos. Devuelve false si ya no merece la pena.
	var c := int(float(r.c) * 0.7)
	if c < 30 or a == r.q or a == r.a or a == r.f: return false
	for x in de(a).get("r", []): if x.q == r.q and x.h == r.h and x.a == r.a and int(x.c) >= c: return false
	recordar(a, r.q, r.h, r.a, de_quien, c)
	return true

func limpiar() -> void:
	## Una vez por semana: fuera lo que ya no pesa. Así una partida de años ocupa lo mismo que una de un mes.
	var mem: Dictionary = Partida.mundo.memoria
	for id in mem.keys():
		var m: Dictionary = mem[id]
		m.r = m.r.filter(func(r: Dictionary) -> bool: return peso(r) >= 0.5)
		for k in m.s.keys():
			if Tiempo.minuto - int(m.s[k].m) > 365 * 1440: m.s.erase(k)
		if m.r.is_empty() and m.s.is_empty() and m.o.is_empty(): mem.erase(id)
	for id in Partida.mundo.personas.keys():
		var p: Dictionary = Partida.mundo.personas[id]
		if p.has("excepcion") and Tiempo.minuto > Poblacion.fin_excepcion(p.excepcion): p.erase("excepcion")
		if p.has("dano") and Salud.nivel(p.dano, Tiempo.minuto) == 0: p.erase("dano")
		if p.is_empty(): Partida.mundo.personas.erase(id)
