extends Node
## Las cosas que hay por el mundo: en el suelo, en los muebles y encima de la gente. Lo que nadie ha tocado se calcula a partir de la semilla
## y no ocupa sitio en la partida; en mundo.cosas solo está lo que ha cambiado: «mapa:x:y» es el suelo y «mapa#mueble:x:y», un mueble abierto.
const TOPE := 600                # sitios cambiados que se recuerdan en zonas comunes; los más viejos los recoge el barrendero
const DURA := 2 * 1440           # minutos que dura lo que se deja tirado en la calle
const SUELO := 120.0             # litros por casilla
signal cambia(mapa: String, casilla: Vector2i)

func _ready() -> void: Avisos.minuto_cambiado.connect(_minuto)

func _todas() -> Dictionary: return Partida.mundo.get_or_add("cosas", {})

static func propio(mapa: String) -> bool: return mapa == "piso"      # lo de tu casa no lo recoge nadie

func _azar(k: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new(); r.seed = hash("%s|%s" % [Partida.mundo.semilla, k]); return r

# --- suelo ---
func suelo(mapa: String, c: Vector2i) -> Equipo.Sitio:
	var k := "%s:%d:%d" % [mapa, c.x, c.y]; return Equipo.Sitio.new("Suelo", _todas()[k].l if _todas().has(k) else [], SUELO, 9)

func hay(mapa: String, c: Vector2i) -> bool: return _todas().has("%s:%d:%d" % [mapa, c.x, c.y])

func deja(mapa: String, c: Vector2i, cosa: Dictionary) -> bool:
	## La suelta en esa casilla o en la más cercana con sitio.
	var q := hueco(mapa, c, cosa); if q.x == 99999: return false
	var k := "%s:%d:%d" % [mapa, q.x, q.y]; var l: Array = _todas()[k].l if _todas().has(k) else []
	Equipo.mete(Equipo.Sitio.new("Suelo", l, SUELO, 9), cosa); _todas()[k] = {"l": l, "m": Tiempo.minuto}; _ajusta(); cambia.emit(mapa, q); return true

func repon(mapa: String, c: Vector2i, cosa: Dictionary) -> void:
	## Devuelta a la casilla de la que se acaba de coger, quepa o no.
	_todas().get_or_add("%s:%d:%d" % [mapa, c.x, c.y], {"l": [], "m": Tiempo.minuto}).l.append(cosa); cambia.emit(mapa, c)

func hueco(mapa: String, c: Vector2i, cosa: Dictionary, lejos := 1) -> Vector2i:
	## La casilla más cercana en cuyo suelo cabe entera, o x = 99999 si no hay ninguna.
	var d := MapaDatos.de(mapa)
	for r in lejos + 1: for recta in [true, false]: for y in range(-r, r + 1): for x in range(-r, r + 1):
		if maxi(absi(x), absi(y)) != r or (x == 0 or y == 0) != recta: continue
		var q := c + Vector2i(x, y)
		if (r == 0 or d.pisable(q)) and Equipo.caben(suelo(mapa, q), cosa) >= Equipo.cuantas(cosa): return q
	return Vector2i(99999, 0)

func coge(mapa: String, c: Vector2i, cosa: Dictionary, n := 0) -> Dictionary:
	var s := suelo(mapa, c); var r := Equipo.saca(s, cosa, n)
	if s.lista.is_empty(): _todas().erase("%s:%d:%d" % [mapa, c.x, c.y])
	if r: cambia.emit(mapa, c)
	return r

func del_mapa(mapa: String) -> Dictionary:
	## casilla -> cosas tiradas en ella
	var r := {}; var pre := mapa + ":"
	for k: String in _todas(): if k.begins_with(pre): var q := k.split(":"); r[Vector2i(int(q[1]), int(q[2]))] = _todas()[k].l
	return r

# --- muebles ---
static func mueble(o: Dictionary) -> String:
	## La clase de mueble que es, o vacío si no se abre.
	if o.get("t", "") == "lavabo_espejo": return "lavabo"
	return o.get("t", "") if Catalogo.hay("mueble", str(o.get("t", ""))) else ""

func abre(mapa: String, o: Dictionary) -> Equipo.Sitio:
	## Lo que hay dentro. Si nadie lo había abierto, se decide ahora y siempre igual en la misma partida.
	var f := Catalogo.ficha("mueble", mueble(o)); var k := _llave(mapa, o); var l: Array
	if _todas().has(k): l = _todas()[k].l
	else:
		var az := _azar(k + (str(Tiempo.minuto / DURA) if f.get("comun", false) else "")); var s := Equipo.Sitio.new("", [], float(f.cabe), int(f.tam))
		for h in f.hay:
			if az.randf() >= float(h[1]): continue
			for _i in az.randi_range(int(h[2]), int(h[3])): Equipo.mete(s, Equipo.nuevo(h[0], 1, _tono(h[0], az)))
		l = s.lista
	var r := Equipo.Sitio.new(f.nombre, l, float(f.cabe), int(f.tam)); r.set_meta("llave", k); return r

static func _llave(mapa: String, o: Dictionary) -> String: return "%s#%s:%d:%d" % [mapa, o.t, int(o.x), int(o.y)]

func tocado(s: Equipo.Sitio) -> void:
	## Alguien ha movido algo de ese mueble: desde ahora se recuerda.
	if not s.has_meta("llave"): return
	_todas()[s.get_meta("llave")] = {"l": s.lista, "m": Tiempo.minuto}; _ajusta()

static func _tono(o: String, az: RandomNumberGenerator) -> String:
	var f := Catalogo.ficha("objeto", o)
	return "" if f.clase != "ropa" or o in ["gafas", "reloj"] else ["#3a4258", "#5a1826", "#26242c", "#6a6a72", "#3f5d4a", "#c9c0b4", "#7d8f9a", "#8a6a44", "#33506f"][az.randi() % 9]

# --- lo que lleva la gente ---
func de(id: String) -> Dictionary:
	## Lo que lleva encima un vecino. Hasta que alguien se lo toca, sale de su ficha y de la semilla.
	var ya: Variant = Poblacion.cambio(id, "cosas")
	if ya: return ya
	var f := Poblacion.ficha(id); var az := _azar("lleva|" + id); var r := Equipo.vestir(f.aspecto); var viejo: bool = Persona3D.entero(f.aspecto).color_pelo in ["#9a9488", "#c9c4b8"]
	var l := [["llaves", 1.0], ["cartera", 0.95], ["movil", 0.95], ["panuelos", 0.4], ["tabaco", 0.22], ["chicles", 0.2], ["boli", 0.15], ["ibuprofeno", 0.25 if viejo else 0.1], ["auriculares", 0.05 if viejo else 0.3], ["pintalabios", 0.3 if f.aspecto.get("cuerpo", "") == "f" else 0.0], ["navaja", 0.03]]
	for x in l: if az.randf() < float(x[1]): _encima(r, Equipo.nuevo(x[0]))
	if Equipo.busca(r, "tabaco"): _encima(r, Equipo.nuevo("mechero"))
	for o in ["dni", "tarjeta_banco"] + (["tarjeta_bus"] if az.randf() < 0.5 else []): _encima(r, Equipo.nuevo(o))
	_encima(r, Equipo.nuevo("billetes", 5 + az.randi() % 16 * 5))
	for p in ["espalda", "hombro"]:
		if r.puesto.has(p): for o in [["agua", 0.5], ["libro", 0.3], ["paraguas", 0.3], ["bocadillo", 0.25], ["cuaderno", 0.25]]: if az.randf() < float(o[1]): _encima(r, Equipo.nuevo(o[0]))
	return r

static func _encima(r: Dictionary, c: Dictionary) -> void:
	var s := Equipo.mejor_sitio(r, c)
	if s and not s.manos: Equipo.mete(s, c)

func lleva(id: String, cosas: Dictionary) -> void: Poblacion.cambiar(id, "cosas", cosas)

func aspecto(id: String) -> Dictionary:
	## Cómo se le ve hoy a un vecino: lo de su ficha, salvo que le hayan quitado o dado ropa.
	var a: Dictionary = Poblacion.ficha(id).aspecto; var ya: Variant = Poblacion.cambio(id, "cosas")
	return Equipo.aspecto(a, ya) if ya else a

static func de_partida(aspecto: Dictionary) -> Dictionary:
	## Con lo que empieza quien se despierta el 1 de enero de 2027: la ropa que ha elegido y lo de todos los días.
	var r := Equipo.vestir(aspecto)
	for o in ["llaves", "movil", "cartera", "mechero", "panuelos"]: _encima(r, Equipo.nuevo(o))
	for o in ["dni", "tarjeta_banco", "tarjeta_bus"]: _encima(r, Equipo.nuevo(o))
	_encima(r, Equipo.nuevo("billetes", 35)); Equipo.pon(r, Equipo.nuevo("reloj")); return r

# --- limpieza ---
func _minuto(antes: int, ahora: int) -> void:
	if Partida.en_juego and antes / 60 != ahora / 60: limpia()

func limpia() -> void:
	for k: String in _todas().keys():
		var mapa := k.split("#")[0].split(":")[0]
		if propio(mapa) or Tiempo.minuto - int(_todas()[k].m) < DURA: continue
		if "#" in k and not Catalogo.ficha("mueble", k.split("#")[1].split(":")[0]).get("comun", false): continue
		_olvida(k)

func _ajusta() -> void:
	if _todas().size() <= TOPE: return
	# antes lo tirado y los contenedores que los cajones: un cajón olvidado volvería a estar lleno
	var l := []
	for k: String in _todas(): if not propio(k.split("#")[0].split(":")[0]): l.append([1 if "#" in k and not Catalogo.ficha("mueble", k.split("#")[1].split(":")[0]).get("comun", false) else 0, int(_todas()[k].m), l.size(), k])
	l.sort()
	for x in l.slice(0, _todas().size() - TOPE): _olvida(x[3])

func _olvida(k: String) -> void:
	_todas().erase(k)
	if not "#" in k: var q := k.split(":"); cambia.emit(q[0], Vector2i(int(q[1]), int(q[2])))

func revisar() -> PackedStringArray:
	## Al cargar una partida: nada desconocido, nada donde no cabe.
	var r: PackedStringArray = []
	for k in _todas().keys():
		var v: Variant = _todas()[k]; var q: PackedStringArray = str(k).split("#"); var mapa := q[0].split(":")[0]
		if not v is Dictionary or not v.get("l") is Array or not Catalogo.hay("mapa", mapa) or (q.size() > 1 and not Catalogo.hay("mueble", q[1].split(":")[0])): _todas().erase(k); r.append("sitio desconocido «%s»" % k); continue
		v.m = int(v.get("m", 0)); var f: Dictionary = Catalogo.ficha("mueble", q[1].split(":")[0]) if q.size() > 1 else {}
		Equipo.repasa_lista(Equipo.Sitio.new(str(k), v.l, float(f.get("cabe", SUELO)), int(f.get("tam", 9))), r)
		if v.l.is_empty() and q.size() == 1: _todas().erase(k)
	return r
