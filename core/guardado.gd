extends Node
## Guardado seguro: se escribe aparte, se comprueba y solo entonces sustituye al anterior.
## Formato: 1.ª línea cabecera JSON (versión, resumen, firma de los datos, lista de bloques con la firma de cada uno y, al final, sello de la propia
## cabecera); después, un bloque JSON por línea. Si se daña el personaje o el mundo, se abre la copia anterior; si es otro, solo se pierde ese.
## Hasta la versión 4, los datos eran una sola línea.
const VERSION := 5
const BLOQUES := ["personaje", "mundo", "relaciones", "historia", "viviendas"]
const FUNDAMENTALES := ["personaje", "mundo"]
const COPIAS := 3
const SELLO := ",\"sello\":\""
var carpeta := "user://partidas"
var ultimo_error := ""
## versión antigua -> función que convierte los datos a la siguiente
var conversores := {1: _a_la_2, 2: _a_la_3, 3: _a_la_4, 4: _a_la_5}

static func _a_la_2(d: Dictionary) -> Dictionary:
	## La manzana y el portal se giraron (norte arriba): las posiciones de antes ya no valen; apareces en la entrada.
	if d.personaje.get("lugar", "") in ["manzana", "portal", "azotea"]: d.personaje.casilla = null
	return d

static func _a_la_3(d: Dictionary) -> Dictionary:
	## La ropa pasa de ser un dibujo a ser prendas, con sus bolsillos y lo de todos los días dentro.
	d.personaje.cosas = Objetos.de_partida(d.personaje.get("aspecto", {})); d.mundo.cosas = {}
	return d

static func _a_la_4(d: Dictionary) -> Dictionary:
	## La sangre pasa de «sangra o no» a puntos que se pierden, y todo el que no lo tenía lleva su reloj: la hora ya no está en la pantalla.
	var gente: Array = d.mundo.get("personas", {}).values() if d.mundo.get("personas") is Dictionary else []
	for p in [d.personaje] + gente:
		var s: Variant = p.get("salud") if p is Dictionary else null
		if s is Dictionary: s.sangra = 0.05 if s.get("sangra") is bool and s.sangra else 0.0; s.falta = 0.0; s.pulso = s.get("fecha", 0)
	var c: Variant = d.personaje.get("cosas")
	if c is Dictionary and c.get("puesto") is Dictionary and not c.puesto.has("muneca"): c.puesto.muneca = Equipo.nuevo("reloj")
	# La calle y el portal se rehicieron con los vídeos del barrio: lo que había donde ahora hay una pared pasa al hueco más cercano.
	if d.personaje.get("lugar", "") == "portal": d.personaje.casilla = null
	_recoloca(d.mundo, gente); return d

static func _a_la_5(d: Dictionary) -> Dictionary:
	## Sitio para lo que vaya pasando (la historia) y para las casas en las que entres. Lo de antes no se inventa: empiezan vacías.
	## Y en el juego ya no hay menores: los que hubiera conservan casa y familia, con 18 años o más.
	var v := Trato.desempaquetar(d.mundo.vida) if d.mundo.get("vida") is String else {}; var t := Trato.new(Catalogo.ficha("reglas", "trato"))
	if t.poner(v): t.sin_menores(int(d.mundo.get("minuto", 0)) / 1440); v.nace = t.nace; d.mundo.vida = Trato.empaquetar(v)
	d.mundo.historia = {}; d.mundo.viviendas = {}; return d

static func _hueco(m: MapaDatos, c: Vector2i) -> Vector2i:
	var q := Paso.suelo(m, c); var e: Array = m.ficha.entradas.inicio
	return q if q.x != 99999 else Vector2i(int(e[0]), int(e[1]))

static func _recoloca(mundo: Dictionary, gente: Array) -> void:
	## Cuerpos, cosas tiradas y muebles abiertos de las zonas comunes: nada se queda dentro de un muro ni en un mueble que ya no está.
	for p: Variant in gente:
		var k: Variant = p.get("caido") if p is Dictionary else null
		if not k is Dictionary or not Repaso.par(k.get("casilla")) or not Catalogo.hay("mapa", str(k.get("lugar", ""))): continue
		var q := _hueco(MapaDatos.de(k.lugar), Vector2i(int(k.casilla[0]), int(k.casilla[1]))); k.casilla = [q.x, q.y]
	if not mundo.get("cosas") is Dictionary: return
	for k: String in mundo.cosas.keys():
		var t := k.split("#"); var s := t[t.size() - 1].split(":"); var mapa := t[0] if t.size() == 2 else s[0]; var v: Variant = mundo.cosas[k]
		if mapa == "piso" or s.size() != 3 or not Catalogo.hay("mapa", mapa) or not v is Dictionary or not v.get("l") is Array: continue
		var m := MapaDatos.de(mapa); var c := Vector2i(int(s[1]), int(s[2]))
		if t.size() == 2 and m.ficha.objetos.any(func(o: Dictionary) -> bool: return o.t == s[0] and int(o.x) == c.x and int(o.y) == c.y): continue
		if t.size() == 1 and m.pisable(c): continue
		var q := _hueco(m, c); var n := "%s:%d:%d" % [mapa, q.x, q.y]; mundo.cosas.erase(k)
		if mundo.cosas.get(n) is Dictionary and mundo.cosas[n].get("l") is Array: mundo.cosas[n].l.append_array(v.l)
		else: mundo.cosas[n] = v

func ruta(ranura: String) -> String:
	return "%s/%s.wod" % [carpeta, ranura]

var _tarea := -1
var _bien := true

func guardar(ranura: String, de_fondo := false) -> bool:
	## De fondo: se hace una foto de la partida al momento y se escribe en otro hilo, sin parar el juego. Si falla, avisa después.
	if Partida.suelta: return true
	esperar()
	DirAccess.make_dir_recursive_absolute(carpeta)
	var cab := {"version": VERSION, "nombre": Partida.personaje.nombre, "fecha": Tiempo.minuto,
		"lugar": Catalogo.ficha("mapa", Partida.personaje.lugar).nombre, "jugado": int(Partida.mundo.jugado), "escrito": Time.get_unix_time_from_system()}
	var d := Partida.exportar()
	if not de_fondo: return _escribir(ruta(ranura), d, cab)
	_tarea = WorkerThreadPool.add_task(func() -> void: _bien = _escribir(ruta(ranura), d, cab))
	return true

func esperar() -> void:
	## Nadie lee ni escribe mientras haya un guardado a medias.
	if _tarea < 0: return
	WorkerThreadPool.wait_for_task_completion(_tarea); _tarea = -1
	if not _bien: Avisos.nota.emit("ERROR al autoguardar: " + ultimo_error)

func _process(_d: float) -> void:
	if _tarea >= 0 and WorkerThreadPool.is_task_completed(_tarea): esperar()

func _exit_tree() -> void: esperar()

func _escribir(r: String, d: Dictionary, cab: Dictionary) -> bool:
	if not d.mundo.vida.is_empty(): d.mundo.vida = Trato.empaquetar(d.mundo.vida)
	else: d.mundo.vida = ""
	var lineas := _partir(d); var datos := "\n".join(lineas); cab["bloques"] = []
	for k in BLOQUES.size(): cab.bloques.append([BLOQUES[k], lineas[k].sha256_text()])
	cab["firma"] = datos.sha256_text()
	var f := FileAccess.open(r + ".tmp", FileAccess.WRITE)
	if f == null: return _fallo("no se puede escribir en la carpeta de partidas")
	f.store_string(_sellada(cab) + "\n" + datos)
	f.flush()
	if f.get_error() != OK: return _fallo("disco lleno o protegido")
	f.close()
	if _leer(r + ".tmp").get("rotos", ["todo"]) != []: return _fallo("la copia escrita no es correcta")
	for i in range(COPIAS, 0, -1):
		var de := r if i == 1 else "%s.%d" % [r, i - 1]
		if FileAccess.file_exists(de):
			if FileAccess.file_exists("%s.%d" % [r, i]): DirAccess.remove_absolute("%s.%d" % [r, i])
			DirAccess.rename_absolute(de, "%s.%d" % [r, i])
	if DirAccess.rename_absolute(r + ".tmp", r) != OK: return _fallo("no se pudo completar el guardado")
	return true

func cargar(ranura: String) -> Dictionary:
	## Devuelve {ok, copia, arreglos}. Si el archivo está dañado, prueba las copias de la más nueva a la más vieja.
	esperar()
	for i in COPIAS + 1:
		var r := ruta(ranura) + ("" if i == 0 else ".%d" % i)
		if not FileAccess.file_exists(r): continue
		var d := _leer(r)
		if d.is_empty(): continue
		var mal: PackedStringArray = []
		for k: String in d.rotos: mal.append(_rescata(d.datos, k, ranura, i + 1))
		if int(d.cabecera.version) < VERSION: _aparta(r, ranura, d.cabecera)
		var arreglos := Partida.importar(d.datos); mal.append_array(arreglos)
		return {"ok": true, "copia": i, "arreglos": mal}
	return {"ok": false}

func _rescata(datos: Dictionary, k: String, ranura: String, desde: int) -> String:
	## Un bloque dañado que no es fundamental se toma de la copia más nueva que lo tenga bien; si no lo tiene ninguna, empieza de cero.
	var campo := "vida" if k == "relaciones" else k
	for i in range(desde, COPIAS + 1):
		var r := "%s.%d" % [ruta(ranura), i]
		if not FileAccess.file_exists(r): continue
		var d := _leer(r)
		if d.is_empty() or k in d.rotos or not d.datos.mundo.has(campo): continue
		if int(d.datos.mundo.get("semilla", 0)) != int(datos.mundo.get("semilla", 0)) or int(d.cabecera.fecha) > int(datos.mundo.get("minuto", 0)): continue      # es de otra partida
		datos.mundo[campo] = d.datos.mundo[campo]; return "«%s» estaba dañado: se recupera de una copia anterior" % k
	return "«%s» estaba dañado y no hay copia: empieza de cero" % k

func _aparta(r: String, ranura: String, cab: Dictionary) -> void:
	## Antes de pasar una partida a un formato nuevo se guarda tal cual estaba, por si hiciera falta volver a ella.
	var d := carpeta + "/antiguas"; DirAccess.make_dir_recursive_absolute(d)
	var a := "%s/%s-formato%d-%s.wod" % [d, ranura, int(cab.version), str(cab.firma).left(8)]
	if not FileAccess.file_exists(a) and DirAccess.copy_absolute(r, a) != OK: push_warning("No se puede apartar la partida antigua: " + a)

func cabecera(ranura: String) -> Dictionary:
	esperar()
	for i in COPIAS + 1:
		var r := ruta(ranura) + ("" if i == 0 else ".%d" % i)
		if FileAccess.file_exists(r):
			var d := _leer(r, true)
			if not d.is_empty(): return d.cabecera
	return {}

func ultima() -> String:
	var mejor := ""
	var t := -1.0
	for s in ["auto", "1", "2", "3"]:
		var c := cabecera(s)
		if not c.is_empty() and float(c.escrito) > t: t = c.escrito; mejor = s
	return mejor

static func _partir(d: Dictionary) -> PackedStringArray:
	var m: Dictionary = d.mundo.duplicate(); var r: PackedStringArray = []
	var b := {"personaje": d.personaje, "relaciones": m.vida, "historia": m.get("historia", {}), "viviendas": m.get("viviendas", {})}
	for k in ["vida", "historia", "viviendas"]: m.erase(k)
	b.mundo = m
	for k in BLOQUES: r.append(JSON.stringify(b[k], "", true, true))      # con todas las cifras: una herida redondeada ya no es la misma
	return r

static func _juntar(b: Dictionary) -> Dictionary:
	var m: Dictionary = b.mundo; m.vida = b.relaciones if b.get("relaciones") is String else ""
	for k in ["historia", "viviendas"]: m[k] = b[k] if b.get(k) is Dictionary else {}
	return {"mundo": m, "personaje": b.personaje}

static func _sellada(cab: Dictionary) -> String:
	## La cabecera en texto. El sello es la firma de todo lo que va delante de él: si cambia una letra, se nota.
	var t := JSON.stringify(cab).trim_suffix("}"); return t + SELLO + t.sha256_text() + "\"}"

static func _cabecera_vale(linea: String, cab: Dictionary) -> bool:
	## Las partidas antiguas no llevan sello: a esas se les pide, al menos, que lo imprescindible esté y sea posible.
	if cab.has("sello") and linea.left(linea.rfind(SELLO)).sha256_text() != str(cab.sello): return false
	for k in ["version", "escrito"]: if not Repaso.num(cab.get(k)): return false
	return int(cab.version) >= 0 and cab.get("firma") is String

func _leer(r: String, solo_cabecera := false) -> Dictionary:
	## Para la lista de partidas basta la cabecera: se comprueba la firma, pero no se abren los datos.
	var t := FileAccess.get_file_as_string(r)
	var corte := t.find("\n")
	if corte < 0: push_warning("Partida dañada: " + r); return {}
	var j := JSON.new()
	if j.parse(t.substr(0, corte)) != OK or not (j.data is Dictionary): push_warning("Cabecera dañada: " + r); return {}
	var cab: Dictionary = j.data
	if not _cabecera_vale(t.left(corte), cab): push_warning("Cabecera dañada: " + r); return {}
	var cuerpo := t.substr(corte + 1); var v5: bool = cab.get("bloques") is Array; var entera: bool = cuerpo.sha256_text() == cab.get("firma", "")
	if not entera and not v5: push_warning("La firma no coincide: " + r); return {}
	if int(cab.version) > VERSION: push_warning("Partida de una versión más nueva: " + r); return {}
	for k in ["nombre", "lugar"]: cab[k] = str(cab.get(k, "¿?"))
	for k in ["fecha", "jugado"]: cab[k] = int(cab[k]) if Repaso.num(cab.get(k)) else 0
	if solo_cabecera and entera: return {"cabecera": cab}
	var datos := {}; var rotos := []
	if v5:
		var lineas := cuerpo.split("\n"); var b := {}
		for n in cab.bloques.size():
			var q: Variant = cab.bloques[n]; if not q is Array or q.size() != 2: push_warning("Lista de bloques ilegible: " + r); return {}
			if n < lineas.size() and (entera or lineas[n].sha256_text() == str(q[1])) and j.parse(lineas[n]) == OK: b[q[0]] = j.data
			else: rotos.append(str(q[0]))
		for k in FUNDAMENTALES: if not b.get(k) is Dictionary: push_warning("«%s» está dañado: %s" % [k, r]); return {}
		if solo_cabecera: return {"cabecera": cab}
		datos = _juntar(b)
	else:
		if j.parse(cuerpo) != OK or not j.data is Dictionary or not j.data.get("mundo") is Dictionary or not j.data.get("personaje") is Dictionary: push_warning("Datos ilegibles: " + r); return {}
		datos = j.data
	for v in range(int(cab.version), VERSION):
		if not conversores.has(v): push_error("Falta el conversor de la versión %d" % v); return {}
		datos = conversores[v].call(datos)
	return {"cabecera": cab, "datos": datos, "rotos": rotos}

func _fallo(t: String) -> bool:
	ultimo_error = t
	push_error("Guardado: " + t)
	return false
