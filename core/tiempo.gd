extends Node
## Reloj, calendario, sol, luna, tiempo atmosférico y agenda de sucesos.
## El tiempo es un único número: minutos desde 1970. Saltar años cuesta lo mismo que saltar un minuto.
const DIAS := ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
const MESES := ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
const LAT := 37.88
const LON := -4.79
const SEGUNDOS_POR_MINUTO := [4.0, 2.5, 1.25]  # opción «reloj»: lento, normal (un día dura una hora de verdad), rápido
var corre := false
var _resto := 0.0
var a_ritmo_real := false:        # en una pelea, un minuto es un minuto
	set(v): if v != a_ritmo_real: a_ritmo_real = v; _resto = 0.0

var minuto: int:
	get: return Partida.mundo.get("minuto", 0)

func _process(d: float) -> void:
	if not corre or not Partida.en_juego: return
	_resto += d
	var s: float = 60.0 if a_ritmo_real else SEGUNDOS_POR_MINUTO[Ajustes.valores.reloj]
	if _resto >= s:
		_resto -= s
		avanzar(1)

signal tramo(ahora: int)                     # en mitad de un salto: cada vez que el mundo ha llegado a una hora más. Quien tenga que cortarlo, que llame a `cortar`
const TRAMO := 30                # minutos que se viven de una vez en un salto
const CUADRO_US := 12000         # lo que se calcula por fotograma con la pantalla fundida, para que la música no se corte
var corte := ""                  # por qué se ha parado el último salto antes de tiempo
var saltando := false

func avanzar(n: int) -> bool:
	## Avanza n minutos, de suceso en suceso. Devuelve false si algo lo interrumpe antes.
	var antes := minuto; var meta := antes + n; var bien := true
	while bien and _toca(meta): bien = _atiende()
	if bien: Partida.mundo.minuto = meta
	Avisos.minuto_cambiado.emit(antes, minuto)
	return bien

func saltar(n: int, pase_lo_que_pase := false) -> bool:
	## Un rato largo (dormir, esperar, el hospital) con la pantalla fundida: la ciudad lo vive entero, tramo a tramo, y algo serio puede cortarlo
	## en su minuto exacto. Da lo mismo saltar de una vez que en varias. Devuelve false si se ha cortado. Hay que esperarlo con `await`.
	var antes := minuto; var meta := antes + n; corte = ""; saltando = true
	while minuto < meta and Partida.en_juego:
		var hasta := mini(mini(meta, (minuto / TRAMO + 1) * TRAMO), Cuerpos.proximo())
		var suceso := _toca(hasta)
		Partida.mundo.minuto = maxi(minuto, Partida.mundo.agenda[0][0]) if suceso else hasta
		while not Vida.ponerse_al_dia(CUADRO_US): await get_tree().process_frame
		if suceso and not _atiende() and corte == "": corte = "suceso"
		tramo.emit(minuto)
		if corte != "" and not pase_lo_que_pase: break
	while Partida.en_juego and not pase_lo_que_pase and corte == "" and _toca(meta): if not _atiende(): corte = "suceso"      # lo que cae justo al final
	saltando = false
	Avisos.minuto_cambiado.emit(antes, minuto)
	return corte == "" or pase_lo_que_pase

func cortar(por: String) -> void:
	## Algo serio pasa mientras duermes o esperas. Fuera de un salto no hace nada.
	if saltando and corte == "": corte = por

func _toca(meta: int) -> bool: return not Partida.mundo.agenda.is_empty() and Partida.mundo.agenda[0][0] <= meta

func _atiende() -> bool:
	## El primero de la agenda. Antes de él, la gente ha vivido ya todo lo anterior.
	var a: Array = Partida.mundo.agenda.pop_front(); Partida.mundo.minuto = maxi(minuto, a[0])
	var s: Dictionary = Catalogo.ficha("suceso", a[1]); datos = a[2] if a.size() > 2 else {}
	if s.is_empty(): return true
	if not Narrativa.cumple(s.get("si", [])):
		if s.has("repetir_min"): apuntar(a[0] + int(s.repetir_min), a[1], datos)
		return true
	if s.get("siempre", false): apuntar(a[0] + int(s.repetir_min), a[1], datos)
	Narrativa.aplicar(s.get("hacer", []))
	Avisos.suceso.emit(a[1])
	return not s.get("interrumpe", false)

const TOPE_AGENDA := 4096       # muy por encima de lo que cabe esperar: es un seguro, no un límite de diseño
var datos := {}                  # los del suceso que se está atendiendo (quién, dónde, de qué plan…)
func apuntar(cuando: int, id: String, con := {}) -> void:
	## Lo mismo puede apuntarse varias veces, a la misma o a distinta hora, con sus propios datos. Son datos de guardar: textos, números, listas y fichas.
	var agenda: Array = Partida.mundo.agenda
	var i := 0
	var j := agenda.size()
	while i < j:
		var m := (i + j) >> 1
		if agenda[m][0] <= cuando: i = m + 1
		else: j = m
	if agenda.size() >= TOPE_AGENDA: push_error("Agenda llena: no cabe «%s»" % id); return
	agenda.insert(i, [cuando, id, con.duplicate(true)] if con else [cuando, id])

func olvidar(id: String, con := {}) -> int:
	## Quita de la agenda lo apuntado con ese nombre (y, si se dan, con esos datos). Devuelve cuántos eran.
	var n: int = Partida.mundo.agenda.size()
	Partida.mundo.agenda = Partida.mundo.agenda.filter(func(a: Array) -> bool: return a[1] != id or con and not con.keys().all(func(k: String) -> bool: return a.size() > 2 and a[2].get(k) == con[k]))
	return n - Partida.mundo.agenda.size()

func sembrar_agenda() -> void:
	for id in Catalogo.todas("suceso"):
		if not Catalogo.ficha("suceso", id).has("cuando"): continue      # los hay que solo se apuntan cuando hacen falta
		var c: Dictionary = Catalogo.ficha("suceso", id).cuando
		apuntar(de_fecha(c.fecha, c.hora), id)

# --- calendario ---
func de_fecha(f: String, h := "00:00") -> int:
	return int(Time.get_unix_time_from_datetime_string("%sT%s:00" % [f, h])) / 60

func partes(m := minuto) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(m * 60)

func hora_texto(m := minuto) -> String:
	return "%02d:%02d" % [(m / 60) % 24, m % 60]

func fecha_corta(m := minuto) -> String:
	var p := partes(m)
	return "%s %d %s" % [DIAS[p.weekday].substr(0, 3), p.day, MESES[p.month - 1].substr(0, 3)]

func fecha_larga(m := minuto) -> String:
	var p := partes(m)
	return "%s, %d de %s de %d" % [DIAS[p.weekday], p.day, MESES[p.month - 1], p.year]

func hora(m := minuto) -> float:
	return float(m % 1440) / 60.0

func entre(a: float, b: float, m := minuto) -> bool:
	var h := hora(m)
	return (h >= a and h < b) if a <= b else (h >= a or h < b)

func estacion(m := minuto) -> String:
	var p := partes(m); var d: int = p.month * 100 + p.day
	return "invierno" if d < 320 or d >= 1221 else ("primavera" if d < 621 else ("verano" if d < 923 else "otoño"))

func epoca(id: String, m := minuto) -> bool:
	## Fiestas y temporadas: fechas mes-día en content/calendario; pueden cruzar el fin de año.
	var f: Dictionary = Catalogo.ficha("calendario", id)
	var p := partes(m); var hoy := "%02d-%02d" % [p.month, p.day]
	return (hoy >= f.desde and hoy <= f.hasta) if f.desde <= f.hasta else (hoy >= f.desde or hoy <= f.hasta)

func fiestas(m := minuto) -> Array:
	return Catalogo.todas("calendario").values().filter(func(f: Dictionary) -> bool: return epoca(f.id, m))

# --- sol y luna (Córdoba) ---
func _desfase(m: int) -> float:
	# hora peninsular: UTC+1, y UTC+2 entre el último domingo de marzo y el de octubre
	var p := partes(m)
	if p.month < 3 or p.month > 10: return 1.0
	if p.month > 3 and p.month < 10: return 2.0
	var ultimo: bool = p.day - p.weekday >= 25      # ya ha pasado el último domingo (ambos meses tienen 31 días)
	return 2.0 if ultimo == (p.month == 3) else 1.0

func altura_sol(m := minuto) -> float:
	var p := partes(m)
	var n := float((m - de_fecha("%04d-01-01" % p.year)) / 1440 + 1)
	var b := TAU * (n - 81.0) / 365.0
	var decl := deg_to_rad(23.44) * sin(b)
	var eot := 9.87 * sin(2 * b) - 7.53 * cos(b) - 1.5 * sin(b)
	var h := deg_to_rad(15.0 * (hora(m) - _desfase(m) + LON / 15.0 + eot / 60.0 - 12.0))
	var f := deg_to_rad(LAT)
	return rad_to_deg(asin(sin(f) * sin(decl) + cos(f) * cos(decl) * cos(h)))

func es_de_noche(m := minuto) -> bool:
	return altura_sol(m) < -0.83

func luna(m := minuto) -> float:
	## 0 = nueva, 0.5 = llena
	return fposmod((m / 1440.0 - 10962.76) / 29.530588, 1.0)

func luna_texto(m := minuto) -> String:
	return ["luna nueva", "luna creciente", "cuarto creciente", "luna gibosa", "luna llena", "luna gibosa menguante", "cuarto menguante", "luna menguante"][int(luna(m) * 8.0 + 0.5) % 8]

func llueve(m := minuto) -> bool:
	## Función de la semilla y el bloque de 6 horas: no ocupa nada en el guardado.
	var bloque := m / 360
	if bloque <= de_fecha("2027-01-02", "06:00") / 360: return bloque % 4 != 2
	return hash([Partida.mundo.get("semilla", 0), bloque]) % 100 < 22
