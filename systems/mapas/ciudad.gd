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
	for k in 8:
		var q := p + Vector2.from_angle(k * TAU / 8) * lejos; var m := z.a_mundo(q); var o := dueno(m)
		if o and o != z and o.mapa and not r.any(func(x: Array) -> bool: return x[0] == o.mapa): r.append([o.mapa, o.de_mundo(z.a_mundo(p))])
	return r

static func salida_a(de: String, p: Vector2, a: String, q: Vector2) -> Array:
	## Por dónde conviene salir para ir andando a un punto de otro barrio, pasando por los que haga falta: [casilla de la raya, casillas que quedarán].
	var z := de_mapa(de); var fin := de_mapa(a)
	if z == null or fin == null or z == fin: return []
	const RODEO := 1.25          # las calles nunca van derechas
	var meta := fin.a_mundo(q); var abiertas := []; var hechas := {}      # [lo andado, mapa en el que se entra, dónde, por qué salida de la primera zona]
	for s: Array in z.salidas: var w := z.a_mundo(Vector2(s[1], s[2])); abiertas.append([w.distance_to(z.a_mundo(p)) * RODEO, s[0], w, Vector2i(int(s[1]), int(s[2]))])
	var mejor := 1e9; var r := []
	while abiertas:
		var k := 0
		for i in abiertas.size(): if abiertas[i][0] < abiertas[k][0]: k = i
		var n: Array = abiertas.pop_at(k); var clave := [n[1], n[2]]
		if n[0] >= mejor: break
		if hechas.has(clave): continue
		hechas[clave] = true
		if n[1] == a:
			var t: float = n[0] + n[2].distance_to(meta) * RODEO
			if t < mejor: mejor = t; r = [n[3], (t - z.a_mundo(Vector2(n[3])).distance_to(z.a_mundo(p)) * RODEO) / 0.8]
			continue
		var o := de_mapa(n[1])
		for s: Array in o.salidas:
			var w := o.a_mundo(Vector2(s[1], s[2])); var t: float = n[0] + w.distance_to(n[2]) * RODEO
			if t < mejor and not hechas.has([s[0], w]): abiertas.append([t, s[0], w, n[3]])
	return r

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
