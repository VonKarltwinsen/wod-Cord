extends Node
## Interruptores, luz de escalera y cuánta claridad hay en cada sitio. Cada circuito es una ficha de content/circuitos.
## Lo encendido se guarda como un hecho («luz:piso:salon»): un sí o un no o, si es de las que se apagan solas, el minuto en que se apaga.
## La misma cuenta vale para las dos vistas y para lo que ve la gente: aquí no se dibuja nada.
const RADIO := {"luz_chica": 1.5, "luz_media": 3.0, "luz_grande": 5.0, "luz_farola": 7.5, "luz_ventana": 3.2}      # hasta dónde llega cada lámpara, en casillas
signal cambia(id: String)
var ojos := 1.0                  # cuánto se han acostumbrado a la oscuridad los del jugador; no se guarda

func _ready() -> void: Avisos.minuto_cambiado.connect(_minuto)

static func _clave(id: String) -> String: return "luz:" + id

func encendida(id: String) -> bool:
	if not Catalogo.hay("circuito", id): return true
	if Partida.suelta: return true                        # en un duelo no hay nadie para darle al interruptor
	var f := Catalogo.ficha("circuito", id)
	if f.has("general") and not encendida(f.general): return false
	var v: Variant = Partida.hecho(_clave(id))
	if f.has("dura"): return v != null and (v is float or v is int) and int(v) > Tiempo.minuto and int(v) <= Tiempo.minuto + int(f.dura)
	return bool(v) if v != null else bool(f.get("nace", false))

func dada(id: String) -> bool:
	## Si el interruptor está dado, aunque no haya corriente.
	var v: Variant = Partida.hecho(_clave(id)); return bool(v) if v != null else bool(Catalogo.ficha("circuito", id).get("nace", false))

func pulsa(id: String) -> void:
	if not Catalogo.hay("circuito", id): return
	var f := Catalogo.ficha("circuito", id); _cuenta()
	if f.has("dura"): Partida.poner_hecho(_clave(id), Tiempo.minuto + int(f.dura))
	else: Partida.poner_hecho(_clave(id), not dada(id))
	cambia.emit(id)

func prende(id: String) -> void:
	## Alguien pasa y necesita ver. Si ya hay luz, no la toca.
	if Catalogo.hay("circuito", id) and not encendida(id): pulsa(id)

func rotulo(id: String) -> String:
	var f := Catalogo.ficha("circuito", id)
	if f.has("dura"): return "Dar " + str(f.nombre)
	return ("Apagar " if dada(id) else "Encender ") + str(f.nombre)

func del_mapa(mapa: String) -> String:
	## El circuito que enciende quien entra en ese mapa, si lo hay.
	return Catalogo.ficha("mapa", mapa).get("al_pasar", "") if Catalogo.hay("mapa", mapa) else ""

func _minuto(antes: int, ahora: int) -> void:
	for id: String in Catalogo.todas("circuito"):          # los temporizadores, al acabar, hacen clic
		if not Catalogo.ficha("circuito", id).has("dura"): continue
		var v: Variant = Partida.hecho(_clave(id))
		if v != null and int(v) <= ahora: Partida.poner_hecho(_clave(id), null); cambia.emit(id)

# --- consumo de casa: lo que luego llega en la factura ---
func vatios() -> float:
	var r := 0.0
	for id: String in Catalogo.todas("circuito"): if id.begins_with("piso:") and encendida(id): r += float(Catalogo.ficha("circuito", id).get("vatios", 0))
	return r

func _cuenta() -> void:
	## Suma lo gastado desde la última vez que se tocó un interruptor. Un solo número: no crece.
	var c: Dictionary = Partida.mundo.get_or_add("contador", {"kwh": 0.0, "desde": Tiempo.minuto})
	c.kwh = float(c.kwh) + vatios() * maxf(0.0, Tiempo.minuto - int(c.desde)) / 60000.0; c.desde = Tiempo.minuto

func kwh() -> float: _cuenta(); return Partida.mundo.contador.kwh

# --- claridad: la oirá el sigilo ---
func lamparas(d: MapaDatos, zona: Rect2i) -> Array:
	## Las lámparas encendidas que alcanzan esa zona, ya con su fuerza: [x, y, radio, color·energía, viva, tapan las paredes, ficha]
	var alt := Tiempo.altura_sol(); var fuera: bool = d.ficha.has("exterior"); var r := []; var todas: Array = []
	if d.grande: for t in d.trozos(zona): todas.append_array(d.en_trozo(t, "luces"))
	else: todas = d.ficha.get("luces", [])
	for l: Dictionary in todas:
		if l.has("si") and not Narrativa.cumple(l.si): continue
		var col := Color(l.get("color", "#ffffff")); var en: float = l.get("energia", 1.0); var an: String = l.get("anim", "fija")
		if an == "sol": en *= snappedf(smoothstep(-5, 10, alt), 0.1); col = Color("#ff9a6b").lerp(Color("#dfe2ea"), snappedf(smoothstep(0, 14, alt), 0.1))
		elif fuera: en *= 1.0 - 0.9 * snappedf(smoothstep(0, 8, alt), 0.25)      # a pleno sol, una farola no se nota
		if en >= 0.02: r.append([l.x, l.y, float(l.get("radio", RADIO.get(l.t, 4.0))), col * en, an in ["neon", "vela", "tele"], not fuera, l])
	return r

static func ambiente(d: MapaDatos) -> Color:
	## El color de lo que no alumbra ninguna lámpara, según la altura del sol.
	var alt := Tiempo.altura_sol(); var f := d.ficha
	return Color(f.get("noche", "#47405f")).lerp(Color(f.get("alba", "#6f5a72")) if d.ficha.has("exterior") or f.has("alba") else Color(f.get("noche", "#47405f")).lerp(Color(f.get("dia", "#a7a2ad")), 0.35), smoothstep(-9, -1, alt)).lerp(Color(f.get("dia", "#a7a2ad")), smoothstep(-1, 12, alt))

func claridad(d: MapaDatos, c: Vector2i) -> float:
	## De 0 (no se ve nada) a 1 (pleno día). Las paredes tapan.
	var a := ambiente(d); var v := a.get_luminance(); var p := Vector2(c) + Vector2(0.5, 0.5)
	for l in lamparas(d, Rect2i(c - Vector2i(8, 8), Vector2i(17, 17))):
		var q := Vector2(l[0], l[1]).distance_to(p) / float(l[2])
		if q < 1.0 and (not l[5] or d.se_ven(Vector2i(floori(l[0]), floori(l[1])), c)): v += (l[3] as Color).get_luminance() * (1.0 - q) * (1.0 - q * 0.6)
	return clampf(v, 0.0, 1.0)
