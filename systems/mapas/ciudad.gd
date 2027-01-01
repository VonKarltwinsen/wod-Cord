class_name Ciudad
## Cómo encajan las zonas de la ciudad. Cada una es un mapa aparte, girado para que sus calles salgan rectas; el margen de cada mapa enseña
## lo que de verdad hay en las de al lado. Aquí están las cuentas para pasar de una a otra. La tabla la escribe tools/barrio.py.
const DENTRO := 2.0               # casillas que hay que meterse en la zona vecina para pasar a su mapa: así no se va y se viene en la raya
static var _zonas: Array = []
static var _por_mapa := {}

class Zona:
	var id := ""                    # como la llaman las herramientas
	var mapa := ""                  # su mapa en el juego; vacío si todavía no se puede pisar
	var nombre := ""
	var giro := 0.0
	var centro := Vector2.ZERO      # en metros
	var mide := Vector2.ZERO        # en casillas de datos
	var ejes: Array = []            # por cada eje, pares [dato, juego]
	var lugares: Array = []         # lo que enseña el móvil: [nombre, clase, x, y]
	var salidas: Array = []         # por dónde se sale andando: [mapa, x, y]
	func a_mundo(p: Vector2) -> Vector2:
		var u := (Vector2(_tramo(p.x, ejes[0], 1), _tramo(p.y, ejes[1], 1)) - mide / 2.0) * 0.8; var c := cos(giro); var s := sin(giro)
		return centro + Vector2(u.x * c + u.y * s, u.x * s - u.y * c)
	func datos(m: Vector2) -> Vector2:
		var q := m - centro; var c := cos(giro); var s := sin(giro)
		return Vector2(q.x * c + q.y * s, q.x * s - q.y * c) / 0.8 + mide / 2.0
	func de_mundo(m: Vector2) -> Vector2: var d := datos(m); return Vector2(_tramo(d.x, ejes[0], 0), _tramo(d.y, ejes[1], 0))
	func tiene(m: Vector2) -> bool: return Rect2(Vector2.ZERO, mide).has_point(datos(m))
	static func _tramo(v: float, eje: Array, de: int) -> float:
		var k := 1
		while k < eje.size() - 1 and v >= eje[k][de]: k += 1
		var a: Array = eje[k - 1]; var b: Array = eje[k]; return a[1 - de] + (v - a[de]) * (b[1 - de] - a[1 - de]) / (b[de] - a[de])

static func zonas() -> Array:
	if _zonas.is_empty():
		for f: Dictionary in Catalogo.ficha("reglas", "ciudad").zonas:
			var z := Zona.new(); z.id = f.zona; z.mapa = f.mapa; z.nombre = f.nombre; z.giro = deg_to_rad(f.giro); z.centro = Vector2(f.centro[0], f.centro[1]); z.mide = Vector2(f.ancho, f.alto); z.ejes = f.ejes; z.lugares = f.get("lugares", []); z.salidas = f.get("salidas", [])
			_zonas.append(z); if z.mapa: _por_mapa[z.mapa] = z
	return _zonas

static func de_mapa(mapa: String) -> Zona: zonas(); return _por_mapa.get(mapa)

static func plano(lugar: String) -> String:
	## El mapa de la calle que corresponde a un sitio: el suyo, o el de la calle del edificio.
	return lugar if de_mapa(lugar) else str(Catalogo.ficha("mapa", lugar).get("mirador", {}).get("mapa", "manzana"))

static func dueno(m: Vector2) -> Zona:
	## De qué zona es un punto del mundo. Donde dos se pisan, manda la primera.
	for z: Zona in zonas(): if z.tiene(m): return z
	return null

static func cambio(mapa: String, p: Vector2) -> Array:
	## Si en ese punto del mapa ya se está en la zona vecina: [su mapa, el mismo punto allí, lo que gira la mirada]. Vacío si no.
	var z := de_mapa(mapa); if z == null: return []
	var m := z.a_mundo(p); var o := dueno(m)
	if o == null or o == z or o.mapa == "": return []
	for d in [Vector2(DENTRO, 0), Vector2(-DENTRO, 0), Vector2(0, DENTRO), Vector2(0, -DENTRO)]: if dueno(z.a_mundo(p + d)) != o: return []
	return [o.mapa, o.de_mundo(m), gira(z, o)]

static func gira(de: Zona, a: Zona) -> float: return angle_difference(a.giro, de.giro)

static func cerca(mapa: String, p: Vector2, lejos: float) -> Array:
	## Zonas a las que se llega pronto: [mapa, punto de entrada allí].
	var r := []; var z := de_mapa(mapa); if z == null: return r
	for k in 24:                                             # lejos, a medio camino y a unos pasos: que no se cuele una esquina
		var q: Vector2 = p + Vector2.from_angle((k % 8 + (k / 8) * 0.5) * TAU / 8) * lejos * [1.0, 0.45, 0.13][k / 8]; var m := z.a_mundo(q); var o := dueno(m)
		if o and o != z and o.mapa and not r.any(func(x: Array) -> bool: return x[0] == o.mapa): r.append([o.mapa, o.de_mundo(z.a_mundo(p))])
	return r

static var _red: AStar2D           # los pasos entre barrios y lo que se anda de unos a otros, en metros
static var _pasos := []            # número -> [mapa del que se sale, mapa en el que se entra, casilla de la raya]
static func _tejer() -> void:
	_red = AStar2D.new(); var por := {}                       # mapa -> pasos que lo tocan
	for z: Zona in zonas():
		var hacia := {}
		for s: Array in z.salidas: hacia.get_or_add(s[0], []).append(s)
		for m: String in hacia:
			var l: Array = hacia[m]; var cada := maxi(1, ceili(l.size() / 10.0))      # con unos cuantos por frontera sobra
			for k in range(0, l.size(), cada):
				var n := _pasos.size(); _pasos.append([z.mapa, m, Vector2i(int(l[k][1]), int(l[k][2]))]); _red.add_point(n, z.a_mundo(Vector2(l[k][1], l[k][2])))
				for a: String in [z.mapa, m]: por.get_or_add(a, []).append(n)
	for m in por: for a: int in por[m]: for b: int in por[m]: if a < b: _red.connect_points(a, b)

static func salida_a(de: String, p: Vector2, a: String, q: Vector2) -> Array:
	## Por dónde conviene salir para ir andando a un punto de otro barrio, pasando por los que haga falta: [casilla de la raya, casillas que quedarán].
	var z := de_mapa(de); var fin := de_mapa(a)
	if z == null or fin == null or z == fin: return []
	if _red == null: _tejer()
	var n := _pasos.size(); _red.add_point(n, z.a_mundo(p)); _red.add_point(n + 1, fin.a_mundo(q))
	for k in n:
		if _pasos[k][0] == de: _red.connect_points(n, k)
		if a in [_pasos[k][0], _pasos[k][1]]: _red.connect_points(k, n + 1)
	var l := _red.get_id_path(n, n + 1); var r := []
	if l.size() > 2:
		var t := 0.0
		for k in range(1, l.size() - 1): t += _red.get_point_position(l[k]).distance_to(_red.get_point_position(l[k + 1]))
		r = [_pasos[l[1]][2], t * 1.25 / 0.8]                  # las calles nunca van derechas
	_red.remove_point(n); _red.remove_point(n + 1); return r

static func paso_a(de: String, a: String) -> String:
	## Para ir de un mapa a otro, a cuál hay que pasar primero. Vacío si no hay manera.
	if de == a: return a
	var viene := {de: ""}; var cola := [de]
	while cola:
		var m: String = cola.pop_front()
		if m == a:
			while viene[m] != de: m = viene[m]
			return m
		for s in de_mapa(m).salidas: if not viene.has(s[0]): viene[s[0]] = m; cola.append(s[0])
	return ""
