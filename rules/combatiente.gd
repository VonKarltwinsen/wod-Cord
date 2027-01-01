class_name Combatiente
## Una persona dentro de una pelea. La mueve quien la controle (el jugador o Cerebro) pidiendo acciones; aquí se decide si puede y cuánto tarda.
var id := ""
var ficha: Dictionary
var arma := "punos"
var bando := ""
var pelea: Pelea:
	get: return _pelea.get_ref() if _pelea else null
	set(v): _pelea = weakref(v)
var _pelea: WeakRef                  # sin fuerza: la pelea ya sujeta a su gente
var pos := Vector2.ZERO              # en casillas; lo pone quien lo mueve
var rumbo := Vector2.DOWN
var quiere := Vector2.ZERO           # hacia dónde quiere andar, de 0 a 1
var empuje := Vector2.ZERO           # casillas por segundo que le manda el último golpe
var estado := "libre"
var t_estado := 0.0
var dura := 0.0
var golpe := ""
var aliento := 0.0
var hacia := Vector2.ZERO            # de la esquiva
var _pide := ""                      # lo último que se pidió, por si se pulsó un pelín antes de tiempo
var _t_pide := 0.0
var _espera := 0.0                   # hasta que vuelve a recuperar aliento
var _firme := 0.0                    # recién aturdido, no se le vuelve a aturdir
var _pegado := false
var serie := 0                       # cuántos golpes lleva lanzados: los gestos se van turnando
var sangra := 0.0                    # puntos por segundo que pierde por los cortes
var _pierde := 0.0
var dolor := Vector2.ZERO            # de dónde le vino el último golpe; con t_dolor, para que el cuerpo lo acuse
var t_dolor := 9.0
var zona := "cara"
var serie_dolor := 0
var fuerte_dolor := false

func _init(f: Dictionary, con := "punos", de := "") -> void:
	ficha = f; id = f.id; arma = con; bando = de if de else f.id; aliento = aliento_max()

func en_pie() -> bool: return estado in Pelea.ACTIVOS
func hab(k: String) -> int: return int(ficha.get("habilidades", {}).get(k, 0))
func datos_arma() -> Dictionary: return Catalogo.ficha("arma", arma)
func alcance() -> float: return float(datos_arma().alcance)
func aliento_max() -> float: var a: Dictionary = Pelea.tempo().aliento; return float(a.base) + float(a.por_resistencia) * int(ficha.atributos.resistencia)
func danyo() -> float:
	var a := datos_arma(); return maxf(1.0, (float(a.base) + float(a.por_fuerza) * int(ficha.atributos.fuerza) + float(a.por_habilidad) * hab(a.habilidad)) * float(Pelea.tempo().golpes[golpe].fuerza) * (1.0 - 0.06 * Salud.torpeza(ficha)))
func lentitud() -> float:
	## Cuánto tarda en todo: menos con Destreza y oficio, más si está herido, sin aliento o con algo pesado.
	return clampf(1.12 - 0.05 * int(ficha.atributos.destreza) - 0.03 * hab(datos_arma().habilidad) + 0.05 * Salud.torpeza(ficha), 0.72, 1.5) * (1.25 if aliento < 8 else 1.0)
func ventana(filo := false) -> float: return (float(Pelea.tempo().bloqueo.ventana) + 0.025 * hab("pelea") + 0.015 * (int(ficha.atributos.astucia) - 2)) * (float(Pelea.tempo().bloqueo.ventana_contra_filo) if filo and arma == "punos" else 1.0)      # parar un filo con las manos exige más tino
func libra() -> bool: var l: Array = Pelea.tempo().esquiva.libra; return estado == "esquiva" and t_estado >= float(l[0]) and t_estado <= float(l[1]) + 0.02 * hab("atletismo")
func rapidez() -> float:
	## Parte de su paso normal que puede usar ahora.
	var k: float = {"libre": 1.0, "bloquea": float(Pelea.tempo().bloqueo.anda), "prepara": 0.35, "recupera": 0.3, "pega": 0.2}.get(estado, 0.0); return k * Salud.PASO[Salud.nivel(ficha)]
func velocidad(andar: float) -> Vector2:
	## Lo que se mueve de verdad, en casillas por segundo, juntando lo que quiere, lo que embiste y lo que le empujan.
	if not en_pie(): return empuje
	if estado == "esquiva": return hacia * float(Pelea.tempo().esquiva.rapidez) * (1.0 - t_estado / dura) + empuje
	var v := quiere.limit_length(1.0) * andar * rapidez() + empuje
	if estado == "pega" or (estado == "prepara" and t_estado > dura * 0.7): v += rumbo * float(Pelea.tempo().golpes[golpe].avanza) * 0.5 * (0.0 if _encima() else 1.0)
	return v
func _encima() -> bool: var r := pelea.rival(self) if pelea else null; return r != null and r.pos.distance_to(pos) < 0.8

# --- lo que puede pedir quien lo controla ---
func pide(que: String, dir := Vector2.ZERO) -> bool:
	## rapido, fuerte, esquiva. Si aún no puede, se recuerda un cuarto de segundo.
	if not en_pie(): return false
	if dir: hacia = dir.normalized()
	_pide = que; _t_pide = 0.25; return _atiende()
func bloquea(si: bool) -> void:
	if si and estado == "libre": pon("bloquea")
	elif not si and estado == "bloquea": pon("libre")
func deja(como: String) -> void:
	## «fuera» (huye) o «rendido».
	if en_pie(): pon(como); pelea.suceso.emit("huye" if como == "fuera" else "se_rinde", {"de": self})

func _atiende() -> bool:
	if _pide == "" or not (estado in ["libre", "bloquea"]): return false
	var q := _pide; var coste: float = float(Pelea.tempo().esquiva.aliento) if q == "esquiva" else float(Pelea.tempo().golpes[q].aliento) * float(datos_arma().peso)
	if aliento < coste * 0.4: _pide = ""; return false                # sin resuello no sale
	_pide = ""; gasta(coste)
	if q == "esquiva":
		if hacia == Vector2.ZERO: hacia = -rumbo
		pon("esquiva", float(Pelea.tempo().esquiva.dura))
	else: golpe = q; serie += 1; _pegado = false; pon("prepara", float(Pelea.tempo().golpes[q].prepara) * lentitud() * float(datos_arma().peso)); pelea.suceso.emit("prepara", {"de": self, "golpe": q, "arma": arma})
	return true

func gasta(n: float) -> void: aliento = clampf(aliento - n, 0.0, aliento_max()); _espera = float(Pelea.tempo().aliento.espera)
func pon(e: String, cuanto := 0.0) -> void: estado = e; t_estado = 0.0; dura = cuanto
func aturdir(s: float) -> void: if en_pie() and estado != "derribado": pon("aturdido", s); _firme = s + float(Pelea.tempo().sin_aturdir)
func corta(ar: Dictionary, puntos: int) -> void: sangra = minf(sangra + puntos * float(ar.get("sangra", 0.0)), 4.0)
func duele(de: Vector2, g: String, n: int) -> void: dolor = de; t_dolor = 0.0; serie_dolor += 1; fuerte_dolor = g == "fuerte"; zona = "tripa" if n % 2 == 0 else "cara"; if g == "fuerte": zona = "cara"
func derriba(s: float) -> void: if en_pie(): pon("derribado", s); _firme = s + float(Pelea.tempo().derribo.firme)
func encaja(s: float, fuerte: bool) -> void:
	## Un golpe interrumpe lo que se estaba haciendo, salvo que uno acabe de recibir otro o vaya ya lanzado con todo el peso.
	if _firme > 0.0 or estado == "derribado" or (not fuerte and estado == "prepara" and golpe == "fuerte"): return
	aturdir(s)

func avanza(d: float) -> void:
	t_estado += d; t_dolor += d; _firme = maxf(0.0, _firme - d); _espera = maxf(0.0, _espera - d); empuje = empuje.move_toward(Vector2.ZERO, d * 14.0)
	if not en_pie(): return
	if sangra > 0.0:
		_pierde += sangra * d
		if _pierde >= 1.0: _pierde -= 1.0; pelea.desangra(self); if not en_pie(): return
	if _t_pide > 0.0: _t_pide -= d; if _t_pide <= 0.0: _pide = ""
	if _espera <= 0.0 and estado in ["libre", "bloquea", "aturdido", "derribado"]: aliento = minf(aliento_max(), aliento + d * float(Pelea.tempo().aliento.recupera) * (0.4 if estado == "bloquea" else 1.0))
	if dura > 0.0 and t_estado >= dura:
		var g: Dictionary = Pelea.tempo().golpes.get(golpe, {})
		match estado:
			"prepara": pon("pega", float(g.pega))
			"pega": pon("recupera", float(g.recupera) * lentitud())
			_: pon("libre")
	if estado == "pega" and not _pegado: _pegado = true; pelea.golpea(self)
	if _pide: _atiende()
