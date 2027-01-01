extends Node
## Reloj, calendario, sol, luna, tiempo atmosférico y agenda de sucesos.
## El tiempo es un único número: minutos desde 1970. Saltar años cuesta lo mismo que saltar un minuto.
const DIAS := ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
const MESES := ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
const LAT := 37.88
const LON := -4.79
const SEGUNDOS_POR_MINUTO := [2.0, 1.0, 0.5]   # opción «reloj»: lento, normal, rápido
var corre := false
var _resto := 0.0

var minuto: int:
	get: return Partida.mundo.get("minuto", 0)

func _process(d: float) -> void:
	if not corre or not Partida.en_juego: return
	_resto += d
	var s: float = SEGUNDOS_POR_MINUTO[Ajustes.valores.reloj]
	if _resto >= s:
		_resto -= s
		avanzar(1)

func avanzar(n: int) -> bool:
	## Avanza n minutos, de suceso en suceso. Devuelve false si algo lo interrumpe antes.
	var antes := minuto
	var meta := antes + n
	var agenda: Array = Partida.mundo.agenda
	while not agenda.is_empty() and agenda[0][0] <= meta:
		var a: Array = agenda.pop_front()
		Partida.mundo.minuto = maxi(minuto, a[0])
		if a[1].begins_with("@"):                       # algo que alguien tenía pendiente
			var escena := Conducta.atiende(a[1], a[2])
			if escena == "": continue
			Avisos.minuto_cambiado.emit(antes, minuto); Avisos.escena.emit(escena)
			return false
		var s: Dictionary = Catalogo.ficha("suceso", a[1])
		if s.is_empty(): continue
		if not Narrativa.cumple(s.get("si", [])):
			if s.has("repetir_min"): apuntar(a[0] + int(s.repetir_min), a[1])
			continue
		if s.get("siempre", false): apuntar(a[0] + int(s.repetir_min), a[1])
		Narrativa.aplicar(s.get("hacer", []))
		if s.get("interrumpe", false):
			Avisos.minuto_cambiado.emit(antes, minuto)
			Avisos.suceso.emit(a[1])
			return false
		Avisos.suceso.emit(a[1])
	Partida.mundo.minuto = meta
	Avisos.minuto_cambiado.emit(antes, meta)
	return true

func apuntar(cuando: int, id: String, datos := {}) -> void:
	var agenda: Array = Partida.mundo.agenda
	var i := 0
	var j := agenda.size()
	while i < j:
		var m := (i + j) >> 1
		if agenda[m][0] <= cuando: i = m + 1
		else: j = m
	agenda.insert(i, [cuando, id, datos])

func sembrar_agenda() -> void:
	for id in Catalogo.todas("suceso"):
		var c: Dictionary = Catalogo.ficha("suceso", id).cuando
		apuntar(de_fecha(c.fecha, c.hora), id)
	Conducta.sembrar()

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
