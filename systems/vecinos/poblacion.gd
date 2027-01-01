extends Node
## Vecinos. Su rutina es una función de la hora: nadie gasta proceso mientras no se le mira.
## Solo lo que se sale de la rutina (muerte, mudanza, encierro) se guarda en mundo.personas.
var _por_lugar := {}     # lugar -> ids que pasan por él en algún momento

func _ready() -> void:
	indexar(Catalogo.todas("persona"))

func indexar(personas: Dictionary) -> void:
	_por_lugar.clear()
	for id in personas:
		for b in personas[id].rutina:
			var l: Array = _por_lugar.get_or_add(b.lugar, [])
			if l.is_empty() or l[-1] != id: l.append(id)

func ficha(id: String) -> Dictionary:
	return Catalogo.ficha("persona", id)

func cambio(id: String, k: String, por_defecto: Variant = null) -> Variant:
	return Partida.mundo.personas.get(id, {}).get(k, por_defecto)

func cambiar(id: String, k: String, v: Variant) -> void:
	Partida.mundo.personas.get_or_add(id, {})[k] = v

func donde(id: String, m: int) -> Dictionary:
	## Bloque de rutina activo (lugar, casilla, qué hace) o vacío si no está localizable.
	if not cambio(id, "vivo", true) or not Catalogo.hay("persona", id): return {}
	var ex: Variant = cambio(id, "excepcion")        # un suceso lo saca de su rutina hasta cierta hora
	while ex is Dictionary:
		if m >= int(ex.get("desde", 0)) and m < int(ex.hasta): return ex.bloque
		ex = ex.get("luego")
	var h := float(m % 1440) / 60.0
	var dia := int(m / 1440 + 4) % 7                 # 0 = domingo
	for b in ficha(id).rutina:
		if b.has("dias") and not (float(dia) in b.dias): continue
		if b.has("si") and not Narrativa.cumple(b.si): continue
		if (h >= b.desde and h < b.hasta) if b.desde < b.hasta else (h >= b.desde or h < b.hasta): return b
	return {}

func presentes(lugar: String, m: int) -> Dictionary:
	var r := {}
	for id in _por_lugar.get(lugar, []):
		var b := donde(id, m)
		if b.get("lugar", "") == lugar: r[id] = b
	for id in Partida.mundo.personas:                  # quien está aquí por excepción
		if not r.has(id) and cambio(id, "excepcion"):
			var b := donde(id, m)
			if b.get("lugar", "") == lugar: r[id] = b
	return r

func desviar(id: String, bloque: Dictionary, hasta: int, desde := 0, luego: Variant = null) -> void:
	## Lo saca de su rutina entre dos momentos. «luego» encadena otra excepción (del suelo, al hospital).
	var ex := {"bloque": bloque, "desde": desde, "hasta": hasta}
	if luego: ex["luego"] = luego
	cambiar(id, "excepcion", ex)

static func fin_excepcion(ex: Variant) -> int:
	var f := 0
	while ex is Dictionary: f = maxi(f, int(ex.hasta)); ex = ex.get("luego")
	return f

func lugares() -> Array: return _por_lugar.keys()

const RASGOS := ["orgullo", "valor", "rencor", "civismo", "lengua"]
func caracter(id: String, rasgo: String) -> int:
	## De 1 a 5. Si su ficha no lo dice, sale de su identificador: siempre el mismo.
	return int(ficha(id).get("caracter", {}).get(rasgo, absi(hash(id + rasgo)) % 5 + 1))

func conoce(id: String) -> bool:
	return Partida.personaje.get("sabe", {}).has("nombre:" + id)

func como(id: String, modo := "") -> String:
	## Cómo llama el personaje a alguien: por su nombre si lo sabe; si no, por lo que ve.
	if id == "": return "alguien"
	if id == "jugador": return Partida.personaje.nombre
	var f := ficha(id)
	if conoce(id): return f.nombre
	var s: String = f.get("senas", "alguien")
	if modo == "corto": return s.left(1).to_upper() + s.substr(1)
	return s if s == "alguien" else ("la " if f.get("sexo", "") == "f" else "el ") + s

static func ventanas_encendidas(h: float) -> float:
	## Qué parte de las ventanas del barrio tiene luz a cada hora.
	return 0.06 if h < 6 else (0.06 + (h - 6) * 0.11 if h < 9 else (0.12 if h < 17 else (0.62 if h < 23 else 0.3)))

# --- relaciones: entre dos personas cualesquiera, no solo con el jugador. Van de -100 a 100.
func relacion(de: String, hacia: String, que: String) -> int:
	return int(Partida.mundo.relaciones.get(de + ">" + hacia, {}).get(que, ficha(de).get("relaciones", {}).get(hacia, {}).get(que, 0) if Catalogo.hay("persona", de) else 0))

func cambiar_relacion(de: String, hacia: String, que: String, n: int) -> void:
	var v := clampi(relacion(de, hacia, que) + n, -100, 100)
	Partida.mundo.relaciones.get_or_add(de + ">" + hacia, {})[que] = v

func conocidos(id: String) -> Array:
	var r := []
	for k in Partida.mundo.relaciones:
		var a: String = k.get_slice(">", 0)
		if k.ends_with(">" + id) and (id != "jugador" or conoce(a) or Partida.personaje.sabe.has("cara:" + a)): r.append(a)
	return r

static func trato(confianza: int) -> String:
	for p in [[-50, "No te puede ni ver"], [-10, "Te mira mal"], [5, "Os saludáis"], [25, "Te tiene aprecio"], [60, "Confía en ti"]]:
		if confianza < p[0]: return p[1]
	return "Como de la familia" if confianza >= 60 else "Confía en ti"
