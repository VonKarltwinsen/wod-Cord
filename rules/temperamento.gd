class_name Temperamento
## De qué pasta está hecha una persona cuando se lía: si aguanta, si busca pelea y si sabe pegar. Sale siempre igual de su ficha y su manera de ser;
## quien lo tenga escrito en la ficha, manda la ficha.
const GENIO := {"bravucon": 2, "hosco": 1, "rebelde": 1, "protector": 0, "conformista": -1, "martir": -1, "pedagogo": -1}
const TEMPLE := {"bravucon": 0, "hosco": 1, "protector": 1, "martir": 1, "tradicionalista": 1, "conformista": -1, "bufon": -1, "vividor": -1}

static func _h(id: String, k: String, n: int) -> int: return absi(hash(id + k)) % n

static func de(f: Dictionary, conducta: String, tipo: String) -> Dictionary:
	var id := str(f.id); var edad := -1 if tipo == "mayor" else 0
	var r := {"temple": clampi(roundi(float(f.get("voluntad", 5)) / 2.0) + int(TEMPLE.get(conducta, 0)) + edad + _h(id, "temple", 3) - 1, 1, 5),
		"genio": clampi(2 + int(GENIO.get(conducta, 0)) + edad + int(tipo == "joven") + _h(id, "genio", 3) - 1, 1, 5)}
	var sabe := func(k: String) -> int: var n := _h(id, k, 100); return maxi(0, (0 if n < 58 else 1 if n < 86 else 2 if n < 97 else 3) + int(k == "pelea" and conducta == "bravucon") + edad)
	r.habilidades = {"pelea": sabe.call("pelea"), "atletismo": sabe.call("atletismo"), "armas": sabe.call("armas")}
	for k in r: if f.has(k): r[k] = f[k]
	return r

static func ante(f: Dictionary, su_arma_mata: bool, armado: bool, tipo: String, azar: float) -> String:
	## Lo primero que hace cuando alguien le levanta la mano: pelea, huye o suplica. azar: de 0 a 1.
	var n := int(f.temple) + int(f.genio) + (int(f.atributos.fuerza) + int(f.atributos.resistencia) - 4) * 0.5 + int(f.habilidades.pelea) * 0.5 + (azar - 0.5) * 2.0
	if su_arma_mata and not armado: n -= 3.5
	if armado: n += 1.5
	if tipo == "mayor": n -= 1.0
	n -= Salud.torpeza(f)
	return "pelea" if n >= 5.5 else "huye" if n >= 3.0 or (azar < 0.5 and tipo != "mayor") else "suplica"

static func testigo(f: Dictionary, lazo: String, grave: bool, tipo: String, azar: float) -> String:
	## Y lo que hace quien lo ve. lazo: «suyo» (conoce a la víctima), «tuyo» (te aprecia) o nada.
	var n := int(f.temple) + int(f.genio)
	if lazo == "tuyo": return "para"
	if lazo == "suyo": return "defiende" if n >= (7 if grave else 5) and tipo != "mayor" else "grita" if azar < 0.5 else "llama"
	if grave and azar < 0.55: return "huye"
	if azar < 0.28: return "llama"
	if azar < 0.48: return "grita" if n >= 5 or tipo == "mayor" else "huye"
	if azar < 0.78: return "graba" if tipo in ["joven", "noche"] else "mira"
	return "huye"
