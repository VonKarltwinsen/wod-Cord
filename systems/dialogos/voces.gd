class_name Voces
## Cómo es y cómo está quien habla: conducta, humor y lo que le pasa ahora. Todo se calcula de su ficha, la hora y la
## semilla de la partida: no se guarda nada. Las conductas son arquetipos de Mundo de Tinieblas (lore/14).
const CONDUCTAS := ["bufon", "hosco", "protector", "conformista", "confabulador", "bravucon", "vividor", "martir", "tradicionalista", "solitario", "rebelde", "pedagogo"]
const SUELEN := {      # las que más pegan a cada clase de vecino; el resto también salen, menos
	"mayor": ["tradicionalista", "hosco", "martir", "bufon", "protector", "confabulador"], "joven": ["rebelde", "bravucon", "vividor", "bufon", "conformista", "solitario"],
	"noche": ["solitario", "hosco", "protector", "bufon"], "trabajo": ["conformista", "martir", "vividor", "solitario", "pedagogo"], "recados": ["confabulador", "protector", "conformista", "martir", "vividor"]}
const HUMORES := ["mal", "regular", "bien"]
const PASA := ["prisa", "sueno", "hambre", "frio", "nada"]
const SIN_A := ["Belén", "Carmen", "Sole", "Soledad", "Mari", "Rafi", "Pilar", "Encarni", "Mati", "Araceli", "Yoli", "Salud", "Chari", "Merche", "Virtudes", "Nati", "Paqui", "Rocío", "Angustias", "Marisol", "Trini",
	"Dolores", "Luz", "Inés", "Irene", "Leonor", "Lourdes", "Mercedes", "Miriam", "Raquel", "Remedios", "Rosario", "Trinidad", "Valle", "Beatriz", "Toñi", "Olvido", "Amparo", "Consuelo"]

static func tipo(id: String) -> String:
	return str(Poblacion.ficha(id).get("dialogo", "")).get_slice("/", 1)

static func barrio(id: String) -> String:
	## La zona donde vive, con los nombres de content/reglas/ciudad.json. Sale de su id: los de casa no llevan barrio delante.
	var z := id.left(id.rfind("_")); return z if z != "" and Catalogo.gente_de.has(z) else "poniente"

static func sexo(id: String) -> String:
	var f := Poblacion.ficha(id)
	if f.has("sexo"): return f.sexo
	var n := str(f.nombre).get_slice(" ", 0)
	return "f" if n in SIN_A or n.ends_with("a") else "m"

static func conducta(id: String) -> String:
	var h := Hebras.de(id)
	if h.has("conducta"): return h.conducta
	var f := Poblacion.ficha(id)
	if f.has("conducta"): return f.conducta
	var l: Array = SUELEN.get(tipo(id), CONDUCTAS)
	return l[_azar([id, "conducta"], l.size())] if _azar([id, "raro"], 100) < 75 else CONDUCTAS[_azar([id, "otra"], CONDUCTAS.size())]

static func le_pasa(id: String, m := -1) -> String:
	## Lo que más le aprieta ahora mismo, según su rutina y la hora.
	if m < 0: m = Tiempo.minuto
	var b := Poblacion.donde(id, m); var h := Tiempo.hora(m); var t := tipo(id); var fiesta: bool = not (Tiempo.partes(m).weekday in [1, 2, 3, 4, 5])
	if b.get("de_paso", false) and t == "trabajo" and not fiesta and h < 10.0: return "prisa"
	if h < 6.5 and t != "joven" or (t == "noche" and h < 12.0) or (t == "trabajo" and h > 19.5): return "sueno"
	if (h >= 13.25 and h < 15.0) or (h >= 20.5 and h < 22.0): return "hambre" if _azar([id, m / 1440, "hambre"], 2) else "nada"
	return "frio" if Tiempo.estacion(m) == "invierno" and (h < 10.0 or h > 19.0) and _azar([id, m / 1440, "frio"], 3) == 0 else "nada"

static func humor(id: String, m := -1) -> String:
	## Cambia de un día para otro. Influyen la lluvia, el cansancio y lo bien que os llevéis.
	if m < 0: m = Tiempo.minuto
	var v := _azar([Partida.mundo.get("semilla", 0), id, m / 1440], 100) + Poblacion.relacion(id, Partida.personaje.id, "confianza") / 4
	if Tiempo.llueve(m): v -= 12
	if le_pasa(id, m) in ["sueno", "prisa"]: v -= 15
	return "mal" if v < 25 else ("regular" if v < 65 else "bien")

static func paciencia(id: String) -> int:
	## Cuántas preguntas aguanta antes de irse.
	var n := 2 + HUMORES.find(humor(id)) + Poblacion.relacion(id, Partida.personaje.id, "confianza") / 25
	if le_pasa(id) == "prisa": n -= 2
	if conducta(id) in ["hosco", "solitario"]: n -= 1
	if tipo(id) == "mayor": n += 1
	return clampi(n, 1, 6)

static func _azar(de: Array, n: int) -> int:
	return absi(hash(de)) % n
