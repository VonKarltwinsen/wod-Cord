class_name Salud
## Heridas de cualquiera, según las reglas de Mundo de Tinieblas: siete niveles y tres clases de daño. Cada nivel son diez puntos, para que
## en una pelea en directo cada golpe cuente un poco. En la ficha solo se guardan tres cuentas, una fecha, si sangra y si lo ha visto un médico:
## lo demás se calcula al mirar. Cómo aguanta y cómo se cura cada criatura está en su ficha («danyo», «cura», «fin»), no aquí.
const PUNTOS := 10
const TOPE := 70
const NOMBRES := ["Sin un rasguño", "Magullado", "Lastimado", "Lesionado", "Herido", "Malherido", "Tullido", "Incapacitado"]
const PASO := [1.0, 1.0, 1.0, 0.85, 0.65, 0.42, 0.16, 0.0]         # lo que queda de tu paso
const CORRE := [1.0, 1.0, 1.0, 0.5, 0.0, 0.0, 0.0, 0.0]            # y de tu carrera
const TORPE := [0, 0, 1, 1, 2, 2, 5, 10]                           # dados que resta
const H := 60; const DIA := 1440
const CURA := {"contundente": [H, H, H, H, 3 * H, 6 * H, 12 * H], "letal": [DIA, 3 * DIA, 7 * DIA, 30 * DIA, 60 * DIA, 90 * DIA, 150 * DIA]}      # minutos por nivel
const SANO := {"contundente": 0, "letal": 0, "agravado": 0, "fecha": 0, "sangra": false, "medico": false}

static func de(f: Dictionary) -> Dictionary: return f.get("salud", SANO)

static func total(f: Dictionary) -> int: var s := de(f); return int(s.contundente) + int(s.letal) + int(s.agravado)

static func nivel(f: Dictionary) -> int: return mini(7, ceili(total(f) / float(PUNTOS)))

static func torpeza(f: Dictionary) -> int: return TORPE[nivel(f)]

static func recibir(f: Dictionary, clase: String, puntos: float, minuto: int) -> Dictionary:
	## Un golpe. Devuelve lo que ha entrado, los niveles de antes y de después, y si cae o muere.
	al_dia(f, minuto); var r: Dictionary = Catalogo.ficha("criatura", f.criatura).get("danyo", {}).get(clase, {}); var cuenta: String = r.get("como", clase)
	for a in r.get("aguanta", {}): puntos -= float(f.atributos.get(a, f.get("poderes", {}).get(a, 0))) * float(r.aguanta[a])
	var n := maxi(1, roundi(puntos * float(r.get("parte", 1.0)))); var antes := nivel(f)
	if not f.has("salud"): f.salud = SANO.duplicate()
	var s: Dictionary = f.salud; s.fecha = minuto; var cabe := mini(n, TOPE - total(f)); s[cuenta] = int(s[cuenta]) + cabe; var sobra := n - cabe
	if sobra > 0 and cuenta != "contundente": var q := mini(sobra, int(s.contundente)); s.contundente -= q; s[cuenta] += q; sobra -= q      # lo grave desplaza a lo leve
	elif sobra > 0: var q := mini(sobra, int(s.contundente)); s.contundente -= q; s.letal += q; sobra -= q                       # con el cuerpo lleno, una paliza también mata, pero despacio
	if cuenta == "letal" and nivel(f) >= 4: s.sangra = true; s.medico = false
	if sobra > 0: _acaba(f)
	return {"puntos": n, "clase": clase, "antes": antes, "nivel": nivel(f), "cae": nivel(f) == 7 and antes < 7, "muere": not f.get("vivo", true)}

static func _acaba(f: Dictionary) -> void:
	if Catalogo.ficha("criatura", f.criatura).get("fin", "muerte") == "muerte": f.vivo = false
	else: f["letargo"] = true

static func curar(f: Dictionary, medico := false) -> void:
	## Cortar la sangre; con médico, además, las heridas graves dejan de empeorar.
	if f.has("salud"): f.salud.sangra = false; f.salud.medico = medico or f.salud.medico

static func al_dia(f: Dictionary, minuto: int) -> void:
	## Lo que ha pasado desde la última vez que se miró: se desangra, empeora o se va curando.
	if not f.has("salud") or not f.get("vivo", true): return
	var s: Dictionary = f.salud; var queda := minuto - int(s.fecha)
	if queda <= 0 or Catalogo.ficha("criatura", f.criatura).get("cura", {}).get("modo", "tiempo") != "tiempo": return
	for _k in 200:
		var n := nivel(f)
		if n == 0: f.erase("salud"); return
		var grave := int(s.letal) + int(s.agravado)
		var mal: int = H / PUNTOS if s.sangra and n >= 4 else (DIA / PUNTOS if grave > 0 and n >= 6 and not s.medico else 0)      # cada punto que se pierde tarda esto
		if mal > 0:
			if queda < mal: break
			queda -= mal
			if total(f) < TOPE: s.letal += 1
			elif int(s.contundente) > 0: s.contundente -= 1; s.letal += 1
			else: f.vivo = false; break
			continue
		var clase: String = "contundente" if int(s.contundente) > 0 else ("letal" if int(s.letal) > 0 else "agravado")      # lo leve se cura antes
		var tarda: int = CURA.contundente[n - 1] / PUNTOS if clase == "contundente" else CURA.letal[n - 1] / PUNTOS
		if queda < tarda: break
		queda -= tarda; s[clase] -= 1
	s.fecha = minuto - queda

static func problemas(f: Dictionary) -> PackedStringArray:
	var r: PackedStringArray = []; var s := de(f)
	for k in ["contundente", "letal", "agravado"]: if int(s.get(k, -1)) < 0 or int(s.get(k, -1)) > TOPE: r.append("heridas imposibles: %s %s" % [k, s.get(k)])
	if r.is_empty() and total(f) > TOPE: r.append("más heridas de las que caben: %d" % total(f))
	return r
