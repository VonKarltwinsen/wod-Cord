class_name Salud
## Heridas de cualquiera, según las reglas de Mundo de Tinieblas: siete niveles y tres clases de daño. Cada nivel son diez puntos, para que
## en una pelea en directo cada golpe cuente un poco. En la ficha solo se guardan tres cuentas, una fecha, si sangra y si lo ha visto un médico:
## lo demás se calcula al mirar. Cómo aguanta y cómo se cura cada criatura está en su ficha («danyo», «cura», «sangre», «fin»), no aquí.
## La sangre va aparte: cada uno tiene sus puntos («falta» son los que ha perdido) y un corte abierto («sangra», puntos por minuto) los va gastando
## y se cierra poco a poco. Nada de esto se enseña con números a quien juega: se nota.
const PUNTOS := 10
const TOPE := 70
const NOMBRES := ["Sin un rasguño", "Magullado", "Lastimado", "Lesionado", "Herido", "Malherido", "Tullido", "Incapacitado"]
const PASO := [1.0, 1.0, 1.0, 0.85, 0.65, 0.42, 0.16, 0.0]         # lo que queda de tu paso
const CORRE := [1.0, 1.0, 1.0, 0.5, 0.0, 0.0, 0.0, 0.0]            # y de tu carrera
const TORPE := [0, 0, 1, 1, 2, 2, 5, 10]                           # dados que resta
const H := 60; const DIA := 1440
const CURA := {"contundente": [H, H, H, H, 3 * H, 6 * H, 12 * H], "letal": [DIA, 3 * DIA, 7 * DIA, 30 * DIA, 60 * DIA, 90 * DIA, 150 * DIA]}      # minutos por nivel
const SANO := {"contundente": 0, "letal": 0, "agravado": 0, "fecha": 0, "sangra": 0.0, "falta": 0.0, "pulso": 0, "medico": false}      # pulso: hasta cuándo está contada la sangre
const CIERRA := 0.02              # lo que se cierra un corte por minuto: de uno de 0.05 por minuto se acaban perdiendo 2.5 puntos
const CORTE := 0.0026             # lo que abre cada punto de daño
const CHORRO := 0.6               # un corte no sangra más que esto
const NOTA := [2.0, 3.2, 4.3]     # puntos perdidos con los que se marea, no puede correr y casi no se tiene
const MARCAS := 6                 # en la cara caben estas

static func de(f: Dictionary) -> Dictionary: return f.get("salud", SANO)

static func total(f: Dictionary) -> int: var s := de(f); return int(s.contundente) + int(s.letal) + int(s.agravado)

static func heridas(f: Dictionary) -> int: return mini(7, ceili(total(f) / float(PUNTOS)))

static func nivel(f: Dictionary) -> int: return maxi(heridas(f), sin_sangre(f))      # cómo está: lo peor de las heridas y de la sangre perdida

static func criatura(f: Dictionary) -> Dictionary: return Catalogo.ficha("criatura", f.criatura) if f.has("criatura") else {}      # unas heridas sueltas no son de nadie

static func venas(f: Dictionary) -> Dictionary: return Salud.criatura(f).get("sangre", {"puntos": 10, "desmayo": 5, "muerte": 8, "repone": DIA})

static func sin_sangre(f: Dictionary) -> int:
	var q := float(de(f).get("falta", 0.0)); if q < NOTA[0]: return 0
	var v := venas(f); return 7 if q >= float(v.desmayo) else 5 if q >= NOTA[2] else 3 if q >= NOTA[1] else 2

static func pierde(f: Dictionary, puntos: float) -> void:
	## Sangre que se va, por un corte o porque alguien se la bebe.
	if not f.has("salud"): f.salud = SANO.duplicate()
	var v := venas(f); f.salud.falta = clampf(float(f.salud.falta) + puntos, 0.0, float(v.puntos))
	if float(f.salud.falta) >= float(v.muerte): _acaba(f)

static func andares(f: Dictionary) -> String:
	## Cómo se anda estando así. Vacío, como siempre.
	var n := heridas(f); var s := sin_sangre(f); return "anda_rastra" if n >= 6 else "anda_herido" if s >= 3 or (n >= 4 and int(de(f).letal) > int(de(f).contundente)) else "anda_cojo" if n >= 4 else ""

static func torpeza(f: Dictionary) -> int: return TORPE[nivel(f)]

static func recibir(f: Dictionary, clase: String, puntos: float, minuto: int) -> Dictionary:
	## Un golpe. Devuelve lo que ha entrado, los niveles de antes y de después, y si cae o muere.
	al_dia(f, minuto); var r: Dictionary = Catalogo.ficha("criatura", f.criatura).get("danyo", {}).get(clase, {}); var cuenta: String = r.get("como", clase)
	for a in r.get("aguanta", {}): puntos -= float(f.atributos.get(a, f.get("poderes", {}).get(a, 0))) * float(r.aguanta[a])
	var n := maxi(1, roundi(puntos * float(r.get("parte", 1.0)))); var antes := nivel(f)
	if not f.has("salud"): f.salud = SANO.duplicate()
	var s: Dictionary = f.salud; s.fecha = minuto; s.pulso = minuto; var cabe := mini(n, TOPE - total(f)); s[cuenta] = int(s[cuenta]) + cabe; var sobra := n - cabe
	if sobra > 0 and cuenta != "contundente": var q := mini(sobra, int(s.contundente)); s.contundente -= q; s[cuenta] += q; sobra -= q      # lo grave desplaza a lo leve
	elif sobra > 0: var q := mini(sobra, int(s.contundente)); s.contundente -= q; s.letal += q; sobra -= q                       # con el cuerpo lleno, una paliza también mata, pero despacio
	if cuenta == "letal": s.sangra = minf(CHORRO, float(s.sangra) + n * CORTE); s.medico = false
	if sobra > 0: _acaba(f)
	return {"puntos": n, "clase": clase, "antes": antes, "nivel": nivel(f), "cae": nivel(f) == 7 and antes < 7, "muere": not f.get("vivo", true)}

static func _acaba(f: Dictionary) -> void:
	if Catalogo.ficha("criatura", f.criatura).get("fin", "muerte") == "muerte": f.vivo = false
	else: f["letargo"] = true

static func curar(f: Dictionary, medico := false) -> void:
	## Cortar la sangre; con médico, además, las heridas graves dejan de empeorar.
	if f.has("salud"): f.salud.sangra = 0.0; f.salud.medico = medico or f.salud.medico; if medico: f.salud.falta = minf(float(f.salud.falta), 2.5)      # y le ponen sangre

static func venda(f: Dictionary, cuanto: float) -> void:
	## Apretar y tapar. Unas vendas de verdad lo cortan; un trapo, a medias.
	if not f.has("salud"): return
	var q := float(f.salud.sangra) * (1.0 - clampf(cuanto, 0.0, 1.0)); f.salud.sangra = q if q > 0.002 else 0.0

static func alivia(f: Dictionary, niveles: int) -> void:
	## Como mucho, así de mal: lo que hace un hospital, o volver en sí después de una paliza. Primero se va lo leve.
	if not f.has("salud"): return
	var de_mas := total(f) - niveles * PUNTOS
	for k: String in ["contundente", "letal", "agravado"]: var q := clampi(de_mas, 0, int(f.salud[k])); f.salud[k] = int(f.salud[k]) - q; de_mas -= q

static func al_dia(f: Dictionary, minuto: int) -> void:
	## Lo que ha pasado desde la última vez que se miró: se desangra, empeora o se va curando.
	if not f.has("salud") or not f.get("vivo", true): return
	_sangra(f, minuto); if not f.get("vivo", true): return
	var s: Dictionary = f.salud; var queda := minuto - int(s.fecha); _borra_marcas(s, minuto)
	if queda <= 0 or Catalogo.ficha("criatura", f.criatura).get("cura", {}).get("modo", "tiempo") != "tiempo": return
	for _k in 200:
		var n := heridas(f)
		if n == 0:
			if float(s.sangra) == 0.0 and float(s.falta) < 0.01 and not s.has("marcas"): f.erase("salud"); return
			queda = 0; break
		var grave := int(s.letal) + int(s.agravado)
		var mal: int = DIA / PUNTOS if grave > 0 and n >= 6 and not s.medico else 0      # cada punto que se pierde tarda esto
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

static func _sangra(f: Dictionary, minuto: int) -> void:
	## La cuenta exacta de un corte que se va cerrando solo: da igual mirarlo cada minuto que al cabo de un mes.
	var s: Dictionary = f.salud; var d := minuto - int(s.get("pulso", s.fecha)); if d <= 0 or Catalogo.ficha("criatura", f.criatura).get("cura", {}).get("modo", "tiempo") != "tiempo": return
	s.pulso = minuto; var r := float(s.sangra)
	if r > 0.0:
		var q := exp(-CIERRA * d); pierde(f, r * (1.0 - q) / CIERRA); s.sangra = r * q if r * q > 0.002 else 0.0
	else: s.falta = maxf(0.0, float(s.falta) - float(d) / float(venas(f).repone))

# --- lo que se ve en la cara ---
const SITIOS := ["ojo_i", "ojo_d", "pomulo_i", "pomulo_d", "boca", "nariz", "ceja_i", "ceja_d"]
const TARDA := [360, 3 * DIA, 7 * DIA, 11 * DIA]      # hinchado y rojo, morado, verdoso, amarillo; después, nada
static func marca(f: Dictionary, sitio: String, fuerza: float, minuto: int) -> void:
	## Un golpe fuerte en la cara deja señal. Otro en el mismo sitio la empeora.
	if not f.has("salud") or sitio not in SITIOS: return
	var l: Array = f.salud.get("marcas", []); fuerza = clampf(fuerza, 0.1, 1.0)
	for m in l: if m[0] == sitio: m[1] = snappedf(minf(1.0, float(m[1]) * 0.6 + fuerza), 0.01); m[2] = minuto; return
	l.append([sitio, snappedf(fuerza, 0.01), minuto])
	if l.size() > MARCAS: l.pop_front()
	f.salud.marcas = l

static func _borra_marcas(s: Dictionary, minuto: int) -> void:
	if not s.has("marcas"): return
	s.marcas = s.marcas.filter(func(m: Array) -> bool: return minuto - int(m[2]) < _dura(m)); if s.marcas.is_empty(): s.erase("marcas")
static func _dura(m: Array) -> int: return int(TARDA[3] * (0.35 + 0.65 * float(m[1])))      # un roce se va antes

static func aspecto(f: Dictionary, minuto: int) -> Array:
	## Lo que se le nota, para pintarlo: [ojos y pómulos, lo demás de la cara, el cuerpo]. En cada número, la parte entera es lo viejo que es el golpe (0 a 3) y la decimal, lo fuerte.
	if not f.has("salud"): return []
	var s: Dictionary = f.salud; var v := {}
	for m in s.get("marcas", []):
		var e := float(minuto - int(m[2])) / (0.35 + 0.65 * float(m[1])); if e >= TARDA[3]: continue
		var k := 0; while e >= TARDA[k]: k += 1
		v[m[0]] = k + 0.05 + 0.9 * float(m[1])
	var falta := float(s.get("falta", 0.0)); var tela := clampf(falta / 4.0 + float(s.get("sangra", 0.0)) * 1.5, 0.0, 1.0)
	if v.is_empty() and tela < 0.02: return []
	return [Vector4(v.get("ojo_i", 0.0), v.get("ojo_d", 0.0), v.get("pomulo_i", 0.0), v.get("pomulo_d", 0.0)), Vector4(v.get("boca", 0.0), v.get("nariz", 0.0), v.get("ceja_i", 0.0), v.get("ceja_d", 0.0)), Vector2(clampf((falta - 1.0) / 4.0, 0.0, 1.0), tela)]

static func problemas(f: Dictionary) -> PackedStringArray:
	var r: PackedStringArray = []; var s := de(f)
	for k in ["contundente", "letal", "agravado"]: if int(s.get(k, -1)) < 0 or int(s.get(k, -1)) > TOPE: r.append("heridas imposibles: %s %s" % [k, s.get(k)])
	if r.is_empty() and total(f) > TOPE: r.append("más heridas de las que caben: %d" % total(f))
	var n := float(s.get("falta", 0.0)); if is_nan(n) or n < 0.0 or n > float(venas(f).puntos): r.append("sangre imposible: le falta %s" % n)
	n = float(s.get("sangra", 0.0)); if is_nan(n) or n < 0.0 or n > CHORRO + 0.001: r.append("sangra a un ritmo imposible: %s" % n)
	if s.get("marcas", []).size() > MARCAS or s.get("marcas", []).any(func(m: Variant) -> bool: return not m is Array or m.size() != 3 or m[0] not in SITIOS): r.append("marcas imposibles: %s" % [s.marcas])
	return r
