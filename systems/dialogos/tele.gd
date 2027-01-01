class_name Tele
## La televisión: canales inventados que se montan al mirarla, con lo que ha pasado en la partida (`Webs.sucesos`, lo mismo que lee
## el periódico), el día, la hora y el tiempo que va a hacer. No guarda nada. Una tele es una ficha de diálogo con «tele»: el hecho
## que dice que está apagada, o "" si no la apagas tú (la de un bar). Todo sale de content/tele:
##   canal:    {id, clase: "canal", nombre, si?}
##   programa: {id, clase: "programa", canal, n: cómo se llama, quien: quién habla, si?, peso?, pasos: [pasos]}
##   paso:     {t: [frases], quien?, si?} | {saca: clase, n?: cuántas, orden?: una cada día, por orden} | {tiempo: días} ; con «sigue», va en la misma pantalla que el siguiente
##   pieza:    {id, clase, t: [frases], quien?, si?, peso?, abre?: va la primera, diario?, racha?: cuántos sucesos graves seguidos hacen falta, calma?: que no haya ninguno,
##              suceso?: [hechos], tuyo?: lo hiciste tú, dias?: [desde, hasta], testigos?: que alguien lo viera, o que no}
const PESA := {"muerte": 20, "paliza": 14, "robo": 8, "golpe": 8, "ayuda": 5, "empujon": 3, "infidelidad": 3, "ruptura": 3, "insulto": 1}
const GRAVES := ["golpe", "paliza", "robo", "muerte"]
const DIAS := [0, 2]             # si la pieza no dice otra cosa, de un suceso se habla el día que pasa y los dos siguientes
const PELO := {"corto": "de pelo corto y", "rapado": "con el pelo rapado,", "rizado": "de pelo rizado y", "media": "con media melena de color", "largo": "de pelo largo y", "coleta": "con coleta y el pelo", "mono": "con moño y el pelo", "cresta": "con una cresta de color", "calvo": "sin un pelo en la cabeza"}
const COLOR := {"#241a2c": "negro", "#4a2a20": "castaño", "#6b4a30": "castaño", "#7a1626": "rojo", "#9a7440": "rubio", "#22583c": "verde", "#857f8c": "gris", "#c9c4b8": "blanco"}
static var _por_clase := {}
static var _ya := {}             # en una misma tele no sale dos veces la misma pieza…
static var _dicho := {}          # … ni en un mismo programa el mismo suceso

static func piezas(clase: String) -> Array:
	if _por_clase.is_empty():
		for p in Catalogo.todas("tele").values(): _por_clase.get_or_add(p.clase, []).append(p)
	return _por_clase.get(clase, [])

static func montar(f: Dictionary) -> Dictionary:
	## La ficha de una tele con todo lo que echan ahora mismo, lista para Dialogo.
	var antes := Narrativa.otro; Narrativa.otro = ""; _ya = {}; var r := f.duplicate(true); var l := canales(); var m: String = f.get("tele", "")
	r.erase("tele"); r.inicio = [{"ir": l[0].id.get_slice("/", 1) + "_0"}]
	if m: r.inicio.push_front({"si": [{"hecho": m}], "ir": "0"}); r.nodos["0"].op[0]["ir"] = r.inicio[-1].ir      # al encenderla se ve lo que echan
	for k in l.size():
		var c: String = l[k].id.get_slice("/", 1); var p := programa(c); var v := _pantallas(p); v[0].t.push_front("*%s: %s." % [l[k].nombre, _texto(p.n, {})])
		for n in v.size():
			var nota: Array = [{"diario": v[n].diario}] if v[n].has("diario") else []; var q := {"quien": v[n].quien, "t": v[n].t, "op": []}
			if n + 1 < v.size(): q.op.append({"t": "Seguir mirando", "hacer": nota, "ir": "%s_%d" % [c, n + 1]})
			if l.size() > 1: q.op.append({"t": "Cambiar de canal", "hacer": nota + [{"sonido": "clic"}], "ir": l[(k + 1) % l.size()].id.get_slice("/", 1) + "_0"})
			if m: q.op.append({"t": "Apagarla", "hacer": [{"alterna": m}, {"sonido": "clic"}] + nota})
			q.op.append({"t": "Dejarla de fondo" if m else "Dejar de mirar", "hacer": nota}); r.nodos["%s_%d" % [c, n]] = q
	Narrativa.otro = antes; return r

static func canales() -> Array: return piezas("canal").filter(func(c: Dictionary) -> bool: return Narrativa.cumple(c.get("si", [])))

static func programa(canal: String) -> Dictionary:
	## Lo que echan ahora: lo más concreto de lo que cuadre con la hora y el día.
	var r := {}; var mejor := -1
	for p in piezas("programa"):
		var n := _peso(p)
		if p.canal == canal and n > mejor and Narrativa.cumple(p.get("si", [])): r = p; mejor = n
	return r

static func _peso(p: Dictionary) -> int: return p.get("si", []).size() * 2 + int(p.get("peso", 0))

static func _pantallas(p: Dictionary) -> Array:
	## [{quien, t, diario?}]: lo que se ve entre pulsación y pulsación.
	var r := []; var pega := false; _dicho = {}
	for x: Dictionary in p.pasos:
		if not Narrativa.cumple(x.get("si", [])): continue
		var l := []
		if x.has("t"): l = [{"quien": x.get("quien", p.quien), "t": x.t.map(func(t: String) -> String: return _texto(t, {}))}]
		elif x.has("saca"): l = _saca(x, p.quien)
		if x.has("tiempo"): l.append({"quien": p.quien, "t": ["*En el rótulo: " + ". ".join(Webs._prevision(int(x.tiempo))) + "."]}); if l.size() > 1: l[0].t += l.pop_back().t
		if l.is_empty(): continue
		if pega and r and r[-1].quien == l[0].quien: r[-1].t += l[0].t; r[-1].merge(l.pop_front())
		r.append_array(l); pega = x.get("sigue", false)
	return r

static func _dias(x: Dictionary) -> int: return Tiempo.minuto / 1440 - int(x.m) / 1440

static func racha() -> int:
	## Cuántas cosas graves han pasado en los últimos cuatro días.
	return Webs.sucesos().filter(func(x: Dictionary) -> bool: return x.h in GRAVES and _dias(x) < 4 and x.a != Partida.personaje.id).size()

static func _casa(q: Dictionary, x: Dictionary) -> bool:
	var d: Array = q.get("dias", DIAS)
	return x.h in q.suceso and (x.quien == Partida.personaje.id) == q.get("tuyo", false) and x.a != Partida.personaje.id and _dias(x) >= int(d[0]) and _dias(x) <= int(d[1]) and (not q.has("testigos") or q.testigos == (x.sabe.size() > 0))

static func _saca(x: Dictionary, quien: String) -> Array:
	## Las piezas que tocan: lo que abre, lo que ha pasado (como mucho, dos de cada tres) y el resto, al azar del día y de la edición.
	var hoy := Tiempo.minuto / 1440; var n := int(x.get("n", 1)); var l := piezas(x.saca)
	if x.get("orden", false): return [_sale(l[(hoy - Tiempo.de_fecha("2027-01-01") / 1440) % l.size()], {}, quien)] if l else []
	var turno := Tiempo.minuto / 360; var va := []; var resto := []; var grave := racha(); var toca := {}
	for q: Dictionary in l:
		if _ya.has(q.id) or not Narrativa.cumple(q.get("si", [])) or grave < int(q.get("racha", 0)) or (q.has("calma") and grave > 0): continue
		if q.has("suceso"): toca[q.id] = q
		else:                                              # lo del tiempo que hace no manda más que lo demás; lo de una fiesta, una edición sí y otra no
			var sale: bool = not q.get("si", []).any(func(c: Dictionary) -> bool: return c.has("estacion") or ((c.has("epoca") or c.has("llueve")) and Webs._nota([turno, q.id]) % 2 == 0))
			resto.append([99 if q.has("abre") else _peso(q) + 2 * int(q.has("racha")) if sale else 0, Webs._nota([q.id]), q])
	resto.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	for k in resto.size(): resto[k][1] = posmod(k - turno * n, resto.size())      # se van turnando: nada se repite hasta que ha salido lo demás
	resto.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	while resto and resto[0][2].has("abre") and va.size() < n: va.append([resto.pop_front()[2], {}])
	var cabe := maxi(1, n * 2 / 3); var de := Webs.sucesos().filter(func(s: Dictionary) -> bool: return not _dicho.has(Webs._clave(s))) if toca else []
	de = de.map(func(s: Dictionary) -> Array: return [int(PESA[s.h]) + (4 if s.quien == Partida.personaje.id else 0) - 2 * _dias(s), s.m, s])
	de.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] > b[1])
	for s in de:
		if cabe == 0 or va.size() >= n: break
		var mejor := []
		for q: Dictionary in toca.values():
			if _ya.has(q.id) or not _casa(q, s[2]): continue
			var v := [_peso(q) + 2 * int(q.has("testigos") and _dias(s[2]) == 0), Webs._nota([hoy, q.id, Webs._clave(s[2])]), q]
			if mejor.is_empty() or v[0] > mejor[0] or (v[0] == mejor[0] and v[1] > mejor[1]): mejor = v
		if mejor: va.append([mejor[2], s[2]]); _ya[mejor[2].id] = true; _dicho[Webs._clave(s[2])] = true; cabe -= 1
	while va.size() < n and resto: va.append([resto.pop_front()[2], {}])
	return va.map(func(y: Array) -> Dictionary: return _sale(y[0], y[1], quien))

static func _sale(q: Dictionary, con: Dictionary, quien: String) -> Dictionary:
	_ya[q.id] = true; var r := {"quien": q.get("quien", quien), "t": q.t.map(func(t: String) -> String: return _texto(t, con))}
	if q.has("diario"): r["diario"] = q.diario
	return r

static func senas(a: Dictionary) -> String:
	## Cómo te describe quien te vio, detrás de «una persona»: lo que no te cambias con la ropa. «alta, de pelo largo y rojo».
	var t := float(a.get("talla", 1.0)); var alta := "muy alta" if t > 1.065 else "alta" if t > 1.02 else "muy baja" if t < 0.935 else "baja" if t < 0.98 else "ni alta ni baja"
	var pelo: String = PELO.get(a.get("pelo", ""), ""); var color: String = COLOR.get(a.get("color_pelo", ""), "")
	if pelo == "" or (color == "" and a.pelo != "calvo"): return alta
	return "%s, %s" % [alta, pelo if a.pelo == "calvo" else pelo + " " + color]

static func _texto(t: String, con: Dictionary) -> String:
	## Además de los huecos de las webs: {senas}, {vecino} y {Vecino} («un vecino», «una vecina») y {o}, la terminación que le toca a quien lo sufrió.
	if "{senas}" in t: t = t.replace("{senas}", senas(Partida.personaje.get("aspecto", {})))
	if con.has("a"):
		var ella := Catalogo.hay("persona", con.a) and Voces.sexo(con.a) == "f"
		t = t.replace("{vecino}", "una vecina" if ella else "un vecino").replace("{Vecino}", "Una vecina" if ella else "Un vecino").replace("{o}", "a" if ella else "o")
	return Webs._texto(t.replace("{capitulo}", str(812 + Tiempo.minuto / 1440 - Tiempo.de_fecha("2027-01-01") / 1440)), con)
