class_name Gestos
extends RefCounted
## Qué hace el cuerpo en cada acción. Los gestos (content/gestos) son poses de tools/gente3d.py con sus tiempos; los usos (content/usos)
## dicen qué gesto pide cada objeto y a qué altura. Nadie toca nada sin mover el cuerpo: una prueba lo vigila.
const FISICOS := ["alterna", "luz", "satisface", "dormir", "pasar", "guardar", "ascensor", "viaja"]      # efectos que no ocurren solos: alguien los hace

class Accion extends RefCounted:
	## Un gesto en marcha. Va, llega (ahí pasa lo que tenga que pasar), para un poco y vuelve. Se puede cortar en cualquier momento.
	var id: String
	var f: Dictionary
	var punto := Vector2.INF       # adónde va la mano, en píxeles del mapa
	var alto := 1.2                # y a qué altura, en casillas
	var hacia := ""                # si el cuerpo tiene que quedar mirando a un lado fijo (un sofá, una cama)
	var desvio := Vector2.ZERO     # lo que se aparta el cuerpo de donde está, para sentarse o tumbarse
	var encima: Accion             # lo que hacen los brazos mientras el cuerpo sigue sentado: beber, el móvil
	var cosa := {}                 # lo que lleva en la mano mientras dura
	var t := 0.0
	var llega := false
	var acaba := false
	var _vuelve := -1.0            # segundos que lleva volviendo
	var _desde := 1.0
	func _init(q: String) -> void: id = q; f = Catalogo.ficha("gesto", q); cosa = Equipo.nuevo(f.cosa) if f.has("cosa") else {}
	func avanza(d: float) -> void:
		if encima:
			encima.avanza(d)
			if encima.acaba: encima = null
		if _vuelve >= 0.0: _vuelve += d; acaba = _vuelve >= float(f.vuelta); return
		t += d; llega = llega or t >= float(f.ida)
		if t >= float(f.ida) + float(f.para) and not f.get("mantiene", false): _regresa()
	func suelta() -> void:
		## Deja de hacerlo: si aún no había llegado, ya no llega.
		if _vuelve < 0.0: _regresa()
	func _regresa() -> void: _desde = k(); _vuelve = 0.0
	func cuanto_falta() -> float: return maxf(0.0, float(f.ida) - t)
	func volviendo() -> bool: return _vuelve >= 0.0
	func k() -> float:
		## Cuánto manda el gesto sobre el cuerpo, de 0 a 1.
		var x := clampf(t / maxf(float(f.ida), 0.01), 0.0, 1.0) if _vuelve < 0.0 else _desde * (1.0 - clampf(_vuelve / maxf(float(f.vuelta), 0.01), 0.0, 1.0)); return x * x * (3.0 - 2.0 * x) if _vuelve < 0.0 else x
	func meneo() -> float:
		## El vaivén de la mano cuando ya está en la cosa: remover, escribir, acariciar.
		if not f.has("vaiven") or t < float(f.ida): return 0.0
		return float(f.vaiven[0]) * sin((t - float(f.ida)) * float(f.vaiven[1]) * TAU)

static func raiz(t: String) -> String:
	## «contenedor_azul» usa lo de «contenedor» si no tiene uso propio.
	if Catalogo.hay("uso", t): return t
	var c := t.rfind("_"); return raiz(t.substr(0, c)) if c > 0 else ""

static func uso(o: Dictionary) -> Dictionary:
	var r := raiz(str(o.get("t", ""))); return Catalogo.ficha("uso", r) if r else {}

static func fisico(hacer: Array) -> bool: return hacer.any(func(e: Dictionary) -> bool: return e.keys()[0] in FISICOS)

static func para(o: Dictionary, hacer: Array, propio := "") -> String:
	## El gesto de hacer eso con ese objeto. Vacío: no hay nada que mover.
	if propio: return propio
	if not fisico(hacer): return ""
	for e: Dictionary in hacer:
		match e.keys()[0]:
			"satisface": return "comer" if e.satisface == "comer" else "beber" if e.satisface == "beber" else str(uso(o).get("gesto", "pulsar"))
			"dormir": return "tumbar"
	return str(uso(o).get("gesto", "pulsar"))

static func accion(id: String, o := {}, altura := -1.0) -> Accion:
	## o: el objeto que se usa. Sin objeto, el gesto va hacia delante.
	if not Catalogo.hay("gesto", id): return null
	var a := Accion.new(id); var u := uso(o); a.alto = altura if altura >= 0.0 else float(a.f.get("alto", u.get("alto", 1.1)))
	if o.has("x"):
		var s: Array = o.get("solido", [1, 1]); a.punto = Vector2(float(o.x) + float(s[0]) / 2.0, float(o.y) + 1.0 - float(s[1]) / 2.0) * 16.0
	if a.f.pose in ["sentado", "tumbado"]: a.hacia = str(o.get("hacia", u.get("hacia", "")))
	return a
