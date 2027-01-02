extends Node
## Puerta de entrada a las relaciones, los recuerdos y los objetivos de la gente. El resto del juego habla con ids; aquí se pasan a números.
## Va siempre un poco por detrás del reloj y se pone al día a ratitos, para no dar tirones.
signal asunto(que: String, quien: String, contra: String, hecho: String)
const RATO_US := 400                             # lo que puede gastar en un fotograma
var c: Convivencia
var _dados := 0

func nueva(semilla: int, minuto: int) -> void:
	_dados = 0; c = Convivencia.new(Catalogo.ficha("reglas", "trato"), semilla)
	_barrios.clear(); _llegando.clear(); c.preparar(Catalogo.todas("persona").keys(), Catalogo.ficha("reglas", "trato").edades, minuto); c.empezar(minuto)

var _barrios := []                # aquellos cuya gente ya se trata. Los demás se dan de alta al acercarte por primera vez
var _llegando := {}               # barrio -> por quién va
func llega(mapa: String, us := 0) -> void:
	## Con límite, portal a portal y un poco cada vez: se llama mientras te acercas y, al cruzar, se termina lo que falte.
	if c == null or Partida.suelta or mapa in _barrios or not Catalogo.gente_de.has(mapa): return
	var l := Poblacion.del_barrio(mapa); var fin := Time.get_ticks_usec() + us; var edades: Dictionary = Catalogo.ficha("reglas", "trato").edades
	if not _llegando.has(mapa):
		_llegando[mapa] = 0; c.alta(l)
		if us: return
	while _llegando[mapa] < l.size():
		var k: int = _llegando[mapa]; var j := mini(k + (8 if us else l.size()), l.size())
		while j < l.size() and Convivencia._su_puerta(Poblacion.ficha(l[j])) == Convivencia._su_puerta(Poblacion.ficha(l[j - 1])): j += 1
		c.preparar(l.slice(k, j), edades, maxi(Tiempo.minuto, c.minuto), false); _llegando[mapa] = j
		if us and Time.get_ticks_usec() >= fin: return
	_llegando.erase(mapa); _barrios.append(mapa); _entierra()

func _entierra() -> void:
	## Quien murió antes de que aquí se supiera de él (en un barrio aún sin conocer, o en una partida anterior a las relaciones) tampoco vive aquí.
	for id: String in Partida.mundo.personas: if not Poblacion.cambio(id, "vivo", true) and n(id) >= 0 and c.t.vivo[n(id)]: c.t.poner_vivo(n(id), false, Tiempo.minuto / 1440)

func _process(_d: float) -> void:
	if not Partida.en_juego or c == null: return
	if c.minuto < Tiempo.minuto and not Partida.suelta: c.avanza(Tiempo.minuto, RATO_US)
	while not c.asuntos.is_empty() and asunto.has_connections(): var a: Array = c.asuntos.pop_front(); asunto.emit(a[1], a[2], a[3], a[4])      # si nadie atiende todavía, esperan

func atraso() -> int: return Tiempo.minuto - c.minuto if c else 0

func ponerse_al_dia(us := 0) -> bool:
	## Tras dormir o saltar tiempo, con la pantalla fundida. Sin límite, termina de una vez.
	return c == null or Partida.suelta or c.avanza(Tiempo.minuto, us)

func n(id: String, crear := false) -> int:
	if crear and not c.t.indice.has(id): c.alta([id])
	return c.t.indice.get(id, -1)

func sucede(quien: String, hecho: String, a: String, testigos := []) -> void:
	## Lo llaman los actos del jugador y las escenas. Los testigos son los que de verdad lo han visto.
	var h := c.t.n_hecho(hecho)
	if h < 0: push_error("Hecho desconocido: " + hecho); return
	ponerse_al_dia()                              # primero, lo anterior: nadie comenta algo antes de que pase
	var i := n(quien, true); var j := n(a, true); var m := maxi(Tiempo.minuto, c.minuto)
	_dados += 1; c._sortea(i, m, _dados); c.sucede(i, h, j, testigos.map(func(x: String) -> int: return n(x, true)), m)

func relacion(de: String, hacia: String, que: String) -> int:
	var i := n(de); var j := n(hacia); var k := Trato.CAMPOS.find(que)
	return 0 if i < 0 or j < 0 or k < 0 else c.t.valor(i, j, k, Tiempo.minuto / 1440)

func cambiar_relacion(de: String, hacia: String, que: String, cuanto: int) -> void:
	var k := Trato.CAMPOS.find(que)
	if k < 0: push_error("Relación desconocida: " + que); return
	ponerse_al_dia()
	c.t.cambiar(n(de, true), n(hacia, true), k, cuanto, Tiempo.minuto / 1440)

func edad(id: String) -> int:
	## Años cumplidos hoy: los de su ficha o los que le tocaron al nacer la partida. -1 si no se sabe.
	var e: Variant = Poblacion.ficha(id).get("edad") if Catalogo.hay("persona", id) else null
	if Repaso.num(e): return int(e)
	var i := n(id) if c else -1; return c.t.edad(i, Tiempo.minuto / 1440) if i >= 0 else -1

func conocidos(id: String) -> Array:
	return Array(c.t.quienes_conocen(n(id))).map(func(i: int) -> String: return c.t.ids[i]) if n(id) >= 0 else []

func sabe(id: String, tipo: int, sobre: String, lugar: String, certeza: int, fuente: String) -> void:
	ponerse_al_dia()
	c.t.saber(n(id, true), tipo, n(sobre, true), c.t.lugar(lugar), certeza, n(fuente, true), maxi(Tiempo.minuto, c.minuto))

func recuerda(id: String, de_quien: String) -> Dictionary:
	## Lo peor que recuerda de alguien, o vacío.
	var i := n(id); var j := n(de_quien); var s := -1 if i < 0 or j < 0 else c.t.peor(i, j, Tiempo.minuto)
	var f := 0 if s < 0 else c.t.r_fuente[s]
	return {} if s < 0 else {"fuente": "propio" if f == i else ("vio" if f < 0 else "oyo"), "se_lo_dijo": c.t.ids[f] if f >= 0 and f != i else "","hecho": c.t.hechos[c.t.r_hecho[s]], "a": c.t.ids[c.t.r_a[s]], "certeza": c.t.r_cert[s], "veces": c.t.r_veces[s], "decidio": c.t.r_dec[s], "minuto": c.t.r_min[s]}

func de_que_hablar(id: String) -> Dictionary:
	## Para las conversaciones: qué hizo el jugador que más le pesa y cómo lo sabe («propio», «vio», «oyo»), o vacío.
	var r := recuerda(id, Partida.personaje.get("id", ""))
	return {} if r.is_empty() else {"h": r.hecho, "f": r.fuente}

# --- guardar ---
func foto() -> Dictionary:
	if c == null: return {}
	var d := c.t.copia(); d["reloj"] = [c.minuto, c.sigue, _dados]; d["asuntos"] = c.asuntos.duplicate(true); d["barrios"] = _barrios.duplicate(); return d

func cargar(texto: String, semilla: int, minuto: int, sueltas: Dictionary) -> PackedStringArray:
	## Si la partida no lo trae (es anterior) o no se entiende, se crea de la semilla. `sueltas`: las relaciones del formato viejo.
	var r: PackedStringArray = []; var d := Trato.desempaquetar(texto) if texto != "" else {}
	c = Convivencia.new(Catalogo.ficha("reglas", "trato"), semilla)
	if texto != "" and not c.t.poner(d): r.append("relaciones ilegibles: se empiezan de nuevo"); d = {}
	if not d.is_empty():
		if not c.t.faltan.is_empty(): r.append("relaciones: falta «%s», se empieza de cero" % ", ".join(c.t.faltan))
		var rj: Variant = d.get("reloj"); if not rj is Array or rj.size() != 3 or not rj.all(Repaso.num): d.reloj = [minuto, 0, 0]
		if not d.get("asuntos") is Array: d.asuntos = []
		if not d.get("barrios") is Array: d.barrios = []
		d.asuntos = d.asuntos.filter(func(a: Variant) -> bool: return a is Array and a.size() == 5 and Repaso.num(a[0]) and a.slice(1).all(func(x: Variant) -> bool: return x is String) and a[1] in Convivencia.PESO_ASUNTO).slice(-Convivencia.TOPE_ASUNTOS)
		# quien ya no existe y nunca tuvo ficha (el jugador) se queda; los vecinos retirados se dan de baja
		var j: String = Partida.personaje.get("id", "")
		r.append_array(c.t.revisar(maxi(minuto, int(d.reloj[0])), true, func(id: String) -> bool: return id == j or Catalogo.hay("persona", id)))
	var gente: Array = Catalogo.todas("persona").keys(); _barrios.clear(); _llegando.clear()
	for b in d.get("barrios", []): if Catalogo.gente_de.has(b): _barrios.append(b); gente.append_array(Poblacion.del_barrio(b))
	c.preparar(gente, Catalogo.ficha("reglas", "trato").edades, minuto)
	if d.is_empty(): c.empezar(minuto); _dados = 0
	else: c.minuto = int(d.reloj[0]); c.sigue = int(d.reloj[1]); _dados = int(d.reloj[2]); c.asuntos = d.asuntos.duplicate(true)
	_entierra()
	for k: String in sueltas: for q in sueltas[k]: if q in Trato.CAMPOS: cambiar_relacion(k.get_slice(">", 0), k.get_slice(">", 1), q, int(sueltas[k][q]) - relacion(k.get_slice(">", 0), k.get_slice(">", 1), q))
	return r
