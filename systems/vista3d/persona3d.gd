class_name Persona3D
extends MeshInstance3D
## Una persona con volumen: malla y huesos de tools/gente3d.py, colores de su ficha. Mover a alguien es cambiar cuatro números.
static var _hechas := {}          # cuerpo -> {piezas sueltas, dibujo, huesos, anim}
static var _mallas := {}          # cuerpo y piezas -> WeakRef a la malla: se borra sola cuando nadie la lleva
static var _mats := {}            # cuerpo y colores -> WeakRef al material
const CARAS := 5                  # las de CARAS en tools/gente3d.py
const POR_SEGUNDO := {"quieto": 10.0, "hablar": 20.0, "discutir": 20.0, "telefono": 15.0, "esperar": 10.0}      # los demás van a 30
var viste := {}                   # el aspecto del que salió: si cambia, hay que hacerla otra vez
var gesto := "quieto"
var t := 0.0                      # en fotogramas
var bucle := true
var sin_cabeza := false
var talla := 1.0
var grosor := 0.0                 # de -0.02 a 0.05: lo que abulta de más el cuerpo
var piernas := ""                 # qué hacen las piernas por su cuenta; vacío, lo mismo que el resto
var t_piernas := 0.0
var _peso := 0.0                  # cuánto mandan: entran y salen poco a poco
var _vira := 0.0                  # lo torcidas que van respecto al cuerpo
var _fase := 0.0                  # en qué punto del paso va, en vueltas: no salta al cambiar de andar a correr
var _ando := 0.0                  # lo andado hasta la última vez
var aparta := false              # en guardia y en primera persona, tu hombro no tapa al otro
var solo := 0                    # 1 o 2: solo se ve el antebrazo izquierdo o el derecho. 3: todo menos el izquierdo, que está arriba con el reloj
var punyo := false               # peleando, las manos van cerradas
var apunta := -1.0               # en primera persona, a qué altura se ve la mano encima de la cosa; si no, la del objeto
var _accion: Gestos.Accion
var _reposo := [0.0, 0.0]         # cómo estaba antes del gesto: fila y momento
var _yo: Dictionary
var _cosas: Array = [null, null]  # lo que lleva en la mano izquierda y en la derecha
var _anim: Dictionary
var _antes := 0.0
var _mezcla := 0.0

static func _cuerpo(id: String) -> Dictionary:
	if _hechas.has(id): return _hechas[id]
	var f: Dictionary = Catalogo.leer_json("res://art/gente3d/%s.json" % id); var a := []; a.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedFloat32Array()
	for i in f.w.size():
		v.append(Vector3(f.v[i * 3], f.v[i * 3 + 1], f.v[i * 3 + 2])); n.append(Vector3(f.n[i * 3], f.n[i * 3 + 1], f.n[i * 3 + 2])); u.append(Vector2(f.uv[i * 2], f.uv[i * 2 + 1])); w.append_array([f.h[i * 2], f.h[i * 2 + 1], f.w[i], 0.0])
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_CUSTOM0] = w; a[Mesh.ARRAY_INDEX] = PackedInt32Array(f.t)
	var b := Image.create_from_data(int(f.huesos) * 3, int(f.filas), false, Image.FORMAT_RGBAF, FileAccess.get_file_as_bytes("res://art/gente3d/%s.bin" % id))
	_hechas[id] = {"datos": a, "piezas": f.piezas, "dibujo": load("res://art/gente3d/%s.png" % id), "huesos": ImageTexture.create_from_image(b), "anim": f.anim, "cadera": Vector3(f.cadera[0], f.cadera[1], f.cadera[2]), "manos": f.manos.map(func(q: Array) -> Transform3D: return Transform3D(Basis(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), Vector3(q[6], q[7], q[8])), Vector3(q[9], q[10], q[11]))), "cifras": b.get_data().to_float32_array()}
	return _hechas[id]

static func entero(a: Dictionary) -> Dictionary:
	## El aspecto de una ficha con todo lo que le falte puesto: las de antes solo traían peinado y colores.
	var r := {"cuerpo": "f" if a.get("pelo", "corto") in ["largo", "media", "mono", "coleta"] else "m", "cara": 0, "pelo": "corto", "torso": "abrigo", "piernas": "pantalon", "pies": "zapatos", "extras": [], "talla": 1.0, "grosor": 0.0,
		"piel": "#dfb096", "color_pelo": "#2b2024", "abrigo": "#3a3444", "camisa": "#8a1c2a", "pantalon": "#33384c", "zapatos": "#221f28", "claro": "#cfc7ba", "otro": "#6a3a3a"}
	r.merge(a, true)
	for k in ["col_gorro", "col_bufanda", "col_mochila", "col_bolso"]: if not r.has(k): r[k] = r.otro
	return r

static func de(aspecto: Dictionary) -> Persona3D:
	var a := entero(aspecto)
	if "gorro" in a.extras: a.pelo = {"cresta": "rapado", "mono": "rapado", "rizado": "corto"}.get(a.pelo, a.pelo)      # lo que no cabe debajo
	if a.torso == "abrigo" and a.piernas == "falda": a.piernas = "medias"                                            # el abrigo la tapa
	var q := PackedStringArray(["cara_%d" % (int(a.cara) % CARAS), "pelo_" + str(a.pelo), "torso_" + str(a.torso), "piernas_" + str(a.piernas), "pies_" + str(a.pies)])
	for x in a.extras: q.append("extra_" + str(x))
	var p := Persona3D.new("ella" if a.cuerpo == "f" else "el", q, [a.piel, a.color_pelo, a.abrigo, a.camisa, a.pantalon, a.zapatos, a.claro, a.col_gorro, a.col_bufanda, a.col_mochila, a.col_bolso]); p.viste = aspecto; p.talla = float(a.talla); p.scale = Vector3.ONE * p.talla; p.grosor = float(a.grosor)
	if a.has("en_mano"): p.lleva({}, Equipo.nuevo(str(a.en_mano)))
	p._pon(); return p

static func _junta(id: String, piezas: PackedStringArray) -> ArrayMesh:
	## Una sola malla con las piezas que lleva puestas. Dos personas con lo mismo la comparten.
	var k := id + ",".join(piezas); var ya: ArrayMesh = (_mallas[k] as WeakRef).get_ref() if _mallas.has(k) else null
	if ya: return ya
	var c := _cuerpo(id); var o: Array = c.datos; var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedFloat32Array(); var t := PackedInt32Array()
	for q in piezas:
		if not c.piezas.has(q): push_warning("Persona sin pieza: " + q); continue
		var z: Array = c.piezas[q]; var i: int = z[0]; var j: int = z[1]; var mas := v.size() - i
		v.append_array(o[Mesh.ARRAY_VERTEX].slice(i, j)); n.append_array(o[Mesh.ARRAY_NORMAL].slice(i, j)); u.append_array(o[Mesh.ARRAY_TEX_UV].slice(i, j)); w.append_array(o[Mesh.ARRAY_CUSTOM0].slice(i * 4, j * 4))
		for x in range(int(z[2]), int(z[3])): t.append(o[Mesh.ARRAY_INDEX][x] + mas)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_CUSTOM0] = w; a[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 2.5, 2.4))
	_guarda(_mallas, k, m); return m

static func _guarda(donde: Dictionary, k: String, r: RefCounted) -> void:
	if donde.size() >= 600:       # solo quedan apuntes de gente que ya no está
		for x in donde.keys(): if (donde[x] as WeakRef).get_ref() == null: donde.erase(x)
	donde[k] = weakref(r)

func sigue(v: Actor, d: float) -> void:
	## Hace lo que hace esa persona en el mundo: se gira poco a poco y da los pasos al ritmo de lo que avanza.
	var hacia := Vector2(Actor.DIR[v.mira])
	_peso = move_toward(_peso, 1.0 if piernas else 0.0, d * 7.0); var va := v._trecho - _ando; _ando = v._trecho; if va < 0.0 or va > 40.0: va = 0.0
	senyala(v.senyales); punyo = v.lucha != null; aparta = punyo and sin_cabeza and v.lucha.estado not in ["caido", "derribado"]
	if v.lucha: _pelea(v, d); return
	if v.que.has("con"): hacia = v.frente if v.frente else hacia
	if v.accion: _gira_a(v, hacia, d); _anda(v, va); acciona(v.accion, d, v); return
	if _accion: acciona(null)
	piernas = ""
	if v.caido: haz("caida", false); rotation.y = atan2(hacia.x, hacia.y); t = minf(v.t_caida * 30.0, float(_anim.caida[1]) - 1.0); _mezcla = maxf(0.0, _mezcla - d * 8.0) if v.t_caida < 1.0 else 0.0; _pon(); return
	if v.moviendo and v != v.mapa.jugador: hacia = Vector2(v.destino - v.casilla) if v.destino != v.casilla else hacia
	elif v.quieto and v.mapa.jugador: hacia = v.mapa.jugador.pies() - v.pies()      # a quien le habla, lo mira
	var miraba := rotation.y; rotation.y = lerp_angle(rotation.y, atan2(hacia.x, hacia.y), minf(1.0, d * 9.0))
	var e := v.esfuerzo
	if e and (e.en_aire or e.aterriza > 0.0):
		if v._vel.length() > 60.0: haz("correr"); t = 4.0                       # en carrera, la zancada se queda abierta en el aire
		else: haz("salto"); t = lerpf(15.0, 27.0, e.por_donde_va()) if e.en_aire else lerpf(41.0, 27.0, e.aterriza / 0.22)
		_mezcla = maxf(0.0, _mezcla - d * 14.0); _pon(); return
	if v.moviendo and Tiempo.corre:
		haz(_paso(v)); _mezcla = maxf(0.0, _mezcla - d * 6.0); _anda(v, va); t = _fase * float(_anim[gesto][1])
		if sin_cabeza: _tuerce(v, miraba, d); piernas = gesto; t_piernas = t      # de lado o hacia atrás, las piernas van a donde vas
		_pon()
	else:
		var giro := absf(angle_difference(miraba, rotation.y)); _quieta = lerpf(_quieta, giro / maxf(d, 0.001), minf(1.0, d * 12.0))
		if _quieta > 1.1 and not sin_cabeza: piernas = "andar"; _vira = 0.0; _fase += giro * 0.22; t_piernas = _fase * float(_anim.andar[1])      # para darse la vuelta se mueven los pies
		haz("hablar" if v.quieto and fmod(Time.get_ticks_msec() / 1000.0, 7.0) < 3.7 else "quieto"); avanza(d if Tiempo.corre or v.quieto else 0.0)

var _quieta := 0.0
func _paso(v: Actor) -> String:
	var r := v._vel.length(); return "correr" if r > (100.0 if gesto == "correr" else 108.0) else "trote" if r > (74.0 if gesto == "trote" else 80.0) else v.andares if _anim.has(v.andares) else "andar"

func _anda(v: Actor, va: float) -> void:
	## El pie que apoya no resbala: el paso avanza justo lo que avanza el cuerpo.
	var g := piernas if piernas else _paso(v); if float(_anim[g][2]) > 1.0: _fase = fposmod(_fase + va / talla / float(_anim[g][2]), 64.0)

func _tuerce(v: Actor, mira: float, d: float) -> float:
	## Hacia dónde van las piernas si no se anda de frente. Devuelve 1, o -1 si se va de espaldas.
	var q := angle_difference(mira, atan2(v._vel.x, v._vel.y)) if v._vel.length() > 8.0 else 0.0; var s := 1.0
	if absf(q) > 1.9 or (_atras and absf(q) > 1.4): q = angle_difference(PI, q); s = -1.0
	_atras = s < 0.0; _vira = lerpf(_vira, clampf(q, -1.5, 1.5), minf(1.0, d * 10.0)); return s
var _atras := false

func _gira_a(v: Actor, hacia: Vector2, d: float) -> void:
	var a := v.accion; if a.hacia: hacia = Vector2(Actor.DIR[a.hacia])
	elif a.punto.x < 1e6 and not v.moviendo:
		var r := a.punto - v._pos - Vector2(8, -5); if r.length() > 3.0: hacia = r
	elif v.moviendo and v != v.mapa.jugador and v.destino != v.casilla: hacia = Vector2(v.destino - v.casilla)
	rotation.y = lerp_angle(rotation.y, atan2(hacia.x, hacia.y), minf(1.0, d * 12.0))

const ALTURAS := [0.156, 0.5, 0.875, 1.25, 1.625, 2.0]      # dónde queda la mano en cada fila de «alcanza» y «manos»
func acciona(a: Gestos.Accion, d := 0.0, v: Actor = null) -> void:
	## Pone el cuerpo en el gesto. Con null, lo deja como estaba.
	if a != _accion:
		if a and _accion == null: _reposo = [_fila(0), t] if gesto == "quieto" else [float(_anim.quieto[0]), 0.0]
		if a == null or a.cosa or (_accion and _accion.cosa):
			var mia: Dictionary = Equipo.nuevo(str(viste.en_mano)) if viste.get("en_mano", "") else {}; lleva({}, a.cosa if a and a.cosa else mia)
		_accion = a
	if a and a.encima and a.k() >= 0.99: _brazos(a); return
	if _encima: _encima = null; lleva({}, a.cosa if a and a.cosa else {})
	if a == null: piernas = ""; _peso = 0.0; gesto = "quieto"; t = _reposo[1]; bucle = true; _mezcla = 0.0; _pon(); return
	gesto = a.f.pose; bucle = false; _antes = _reposo[0]; _mezcla = 1.0 - a.k(); var ultima := float(_anim[gesto][1]) - 1.0
	if gesto in ["alcanza", "manos"]:
		var h := ((apunta if apunta >= 0.0 else a.alto) + a.meneo()) / talla; var i := 0
		while i < 4 and h > ALTURAS[i + 1]: i += 1
		t = clampf(i + (h - ALTURAS[i]) / (ALTURAS[i + 1] - ALTURAS[i]), 0.0, ultima - 0.001)
	elif gesto == "boca": t = clampf(ultima * (1.0 if not a.f.has("vaiven") else 0.62 + 0.38 * a.meneo()), 0.0, ultima - 0.001)
	elif gesto == "hablar": t = fmod(a.t * 30.0, ultima)
	else: t = 0.0
	piernas = ""
	if v and v.moviendo and Tiempo.corre:
		piernas = _paso(v); _vira = 0.0; t_piernas = _fase * float(_anim[piernas][1])
	_pon()

var _encima: Gestos.Accion
func _brazos(a: Gestos.Accion) -> void:
	## Sentado, los brazos van a lo suyo y las piernas se quedan como estaban.
	var u := a.encima; if u != _encima: _encima = u; lleva({}, u.cosa)
	gesto = u.f.pose; bucle = gesto == "hablar"; _antes = float(_anim[a.f.pose][0]); _mezcla = 1.0 - u.k(); var ultima := float(_anim[gesto][1]) - 1.0
	t = fmod(u.t * 30.0, ultima) if bucle else clampf(ultima * (1.0 if not u.f.has("vaiven") else 0.62 + 0.38 * u.meneo()), 0.0, ultima - 0.001) if gesto == "boca" else 0.0
	piernas = a.f.pose; t_piernas = 0.0; _peso = 1.0; _vira = 0.0; _pon()

var _serie := 0
var _vaiven := 0.0               # se respira más deprisa cuanto menos aire queda
const MIOS := {"rapido": [["directo", 6.0], ["directo", 6.0], ["derecho", 9.0]], "fuerte": [["croche", 10.0], ["derecho", 9.0]]}      # los puños propios en primera persona
const GOLPES := {"punos": {"rapido": [["jab", 6.0], ["cuerpo", 6.0]], "fuerte": [["cruzado", 13.0], ["gancho", 14.0]]},      # gesto y fotograma en el que llega: se van turnando
	"navaja": {"rapido": [["punyal", 6.0]], "fuerte": [["tajo", 9.0], ["punyal", 6.0]]}, "palo": {"rapido": [["tajo", 9.0]], "fuerte": [["porrazo", 10.0]]}}
func _pelea(v: Actor, d: float) -> void:
	## En una pelea: los brazos hacen lo que diga el combate y las piernas, lo que se ande.
	var c := v.lucha; rotation.y = lerp_angle(rotation.y, atan2(c.rumbo.x, c.rumbo.y), minf(1.0, d * 14.0)); _mezcla = maxf(0.0, _mezcla - d * 11.0)
	var anda := v._vel.length(); var inclina := Vector2.ZERO; piernas = ""
	if c.serie != _serie: _serie = c.serie; if gesto != "guardia" and not sin_cabeza: _antes = _fila(0); _mezcla = 1.0; gesto = ""      # dos golpes seguidos: el segundo sale de donde acabó el primero
	match c.estado:
		"caido": haz("caida", false); t = minf(c.t_estado * 30.0, float(_anim.caida[1]) - 1.0)
		"rendido": haz("rendido"); t = 0.0
		"fuera": haz("correr"); t += d * 30.0
		"prepara", "pega", "recupera":
			var l: Array = MIOS[c.golpe] if sin_cabeza and c.arma == "punos" else GOLPES[c.arma if GOLPES.has(c.arma) else "palo"][c.golpe]; var g: Array = l[c.serie % l.size()]; haz(g[0], false); var n := float(_anim[g[0]][1]) - 1.0; var k := clampf(c.t_estado / maxf(c.dura, 0.01), 0.0, 1.0)
			if c.estado == "prepara": t = g[1] * (k * 0.45 if k < 0.6 else 0.27 + (k - 0.6) / 0.4 * 0.73)      # carga despacio y suelta de golpe
			else: t = float(g[1]) if c.estado == "pega" else lerpf(g[1], n, k)
		"bloquea": haz("bloqueo"); t = 0.0
		"aturdido":
			if c.t_estado < c.dura * 0.62: haz("acusa_" + c.zona, false); t = float(c.serie_dolor % 2)      # se queda un momento encajado y luego se recompone
			else: haz("guardia"); t += d * 20.0
		"derribado":
			var s := c.t_estado / maxf(c.dura, 0.01)
			if s < 0.46: haz("caida", false); t = minf(5.0 + c.t_estado * 78.0, float(_anim.caida[1]) - 1.0)
			else: haz("levanta", false); t = lerpf(6.0, float(_anim.levanta[1]) - 1.0, (s - 0.46) / 0.54)
		_:
			if sin_cabeza:                               # tu guardia es la que precede al golpe: los puños, donde los ves
				var g: Array = MIOS.rapido[0]; haz(g[0], false); _vaiven += d * (2.6 + 3.0 * (1.0 - c.aliento / c.aliento_max())); t = g[1] * (0.30 + 0.07 * sin(_vaiven))
			else: haz("guardia"); t += d * 20.0
			if c.estado == "esquiva": inclina = c.hacia * 0.35 * sin(PI * clampf(c.t_estado / maxf(c.dura, 0.01), 0.0, 1.0))
	if anda > 12.0 and c.estado in ["libre", "bloquea", "esquiva", "prepara"]: piernas = (v.andares if v.andares in ["anda_cojo", "anda_rastra", "anda_herido"] else "andar") if anda < 90.0 else "trote"; _fase = fposmod(_fase + d * anda / talla / float(_anim[piernas][2]) * _tuerce(v, rotation.y, d), 64.0); t_piernas = _fase * float(_anim[piernas][1])
	if c.t_dolor < 0.3 and c.estado not in ["derribado", "caido"]: inclina -= c.dolor * (0.30 if c.fuerte_dolor else 0.16) * sin(PI * sqrt(c.t_dolor / 0.3))      # aunque no pare lo que hacía, el cuerpo lo acusa
	rotation.x = 0.0; rotation.z = 0.0
	if inclina: rotate(Vector3(inclina.y, 0, -inclina.x).normalized(), inclina.length())
	_pon()

func _init(id: String, piezas: PackedStringArray, colores: Array) -> void:
	## colores: piel, pelo, abrigo, camisa, pantalón, zapato, claro, gorro, bufanda, mochila, bolso.
	var c := _cuerpo(id); mesh = _junta(id, piezas); _yo = c; _anim = c.anim; var k := id + str(colores); var m: ShaderMaterial = (_mats[k] as WeakRef).get_ref() if _mats.has(k) else null
	if m == null:
		m = ShaderMaterial.new(); m.shader = load("res://systems/vista3d/persona3d.gdshader"); var l := PackedVector3Array([Vector3.ONE])
		for q in colores: var h := Color(q); l.append(Vector3(h.r, h.g, h.b))
		while l.size() < 12: l.append(Vector3(0.4, 0.3, 0.3))
		var z: Array = c.piezas.cara_0; var alto := Vector2(9, 0)
		for x in range(int(z[0]), int(z[1])): var y: float = c.datos[Mesh.ARRAY_VERTEX][x].y; alto = Vector2(minf(alto.x, y), maxf(alto.y, y))
		m.set_shader_parameter("rostro", alto); m.set_shader_parameter("dibujo", c.dibujo); m.set_shader_parameter("huesos", c.huesos); m.set_shader_parameter("tinte", l); m.set_shader_parameter("cadera", c.cadera); m.set_shader_parameter("munyeca", c.manos[1].origin); m.set_shader_parameter("antebrazo", c.manos[1].basis.y); _guarda(_mats, k, m)
	material_override = m; _pon()

var _senyales := []
func senyala(l: Array) -> void:
	## Golpes en la cara, palidez y ropa manchada: lo que da Salud.aspecto. Vacío, nada.
	if l == _senyales: return
	_senyales = l; var q := l if l else [Vector4.ZERO, Vector4.ZERO, Vector2.ZERO]
	for k in 3: set_instance_shader_parameter(["golpes", "cara", "sangrado"][k], q[k])

func haz(g: String, en_bucle := true) -> void:
	if g == gesto and bucle == en_bucle: return      # aunque no se repita: si no, cada imagen volvería a empezar y el cuerpo se quedaría clavado
	if _mezcla < 0.6: _antes = _fila(0)      # si aún venía de otro gesto, sigue viniendo de él: así no pega un salto
	_mezcla = 1.0; gesto = g; t = 0.0; bucle = en_bucle

func _fila(mas: int) -> float:
	var a: Array = _anim[gesto]; var i := int(t) + mas; return float(a[0]) + float(i % int(a[1]) if bucle else mini(i, int(a[1]) - 1))

func avanza(d: float, ritmo := 1.0) -> void:
	t += d * POR_SEGUNDO.get(gesto, 30.0) * ritmo; _mezcla = maxf(0.0, _mezcla - d * 8.0)
	if not bucle and t >= _anim[gesto][1] - 1 and gesto not in ["caida"]: haz("quieto" if gesto in ["levanta", "salto"] else "guardia")
	_pon()

func _hueso(f: float, h: int) -> Transform3D:
	var q: PackedFloat32Array = _yo.cifras; var i := (int(f) * 45 + h * 3) * 4; return Transform3D(Basis(Vector3(q[i], q[i + 4], q[i + 8]), Vector3(q[i + 1], q[i + 5], q[i + 9]), Vector3(q[i + 2], q[i + 6], q[i + 10])), Vector3(q[i + 3], q[i + 7], q[i + 11]))

func _pose(h: int) -> Transform3D:
	## Lo mismo que calcula el sombreador, para colgar cosas de un hueso.
	var m := _hueso(_fila(0), h).interpolate_with(_hueso(_fila(1), h), t - floorf(t)); return m.interpolate_with(_hueso(_antes, h), _mezcla) if _mezcla > 0.0 else m

func posa(g: String) -> void:
	## Quieta en un gesto, sin venir de ningún otro.
	gesto = g; t = float(_anim[g][1]) - 1.001; bucle = false; _mezcla = 0.0; piernas = ""; _peso = 0.0; _pon()

func munyeca() -> Transform3D: return _pose(4) * (_yo.manos[0] as Transform3D)      # la izquierda, pegada al antebrazo

func mano(k: int) -> Transform3D:
	var m := _pose(5 if k == 0 else 8)
	if _peso > 0.0: var c: Vector3 = _yo.cadera; m.origin += (_hueso(_zanca.x, 0).interpolate_with(_hueso(_zanca.y, 0), _zanca.z) * c - _pose(0) * c) * _peso
	return m * (_yo.manos[k] as Transform3D)

func lleva(izq: Dictionary, der: Dictionary) -> void:
	## Lo que se le ve en las manos.
	for k in 2:
		var c := izq if k == 0 else der
		if _cosas[k]: _cosas[k].queue_free(); _cosas[k] = null
		if c: var n := MeshInstance3D.new(); n.mesh = Cosa3D.malla(c, true); n.material_override = Cosa3D.material(); add_child(n); _cosas[k] = n
	_cuelga()

func _cuelga() -> void: for k in 2: if _cosas[k]: _cosas[k].transform = mano(k)

func _gesto(g: String, q: float) -> Vector3:
	var a: Array = _anim[g]; var n := int(a[1]); return Vector3(float(a[0]) + posmod(int(floorf(q)), n), float(a[0]) + posmod(int(floorf(q)) + 1, n), q - floorf(q))

var _zanca := Vector3.ZERO
func _pon() -> void:
	if piernas: _zanca = _gesto(piernas, t_piernas)
	set_instance_shader_parameter("piernas", Vector4(_zanca.x, _zanca.y, _zanca.z, _peso)); set_instance_shader_parameter("vira", _vira if _peso > 0.0 else 0.0)
	_cuelga()
	set_instance_shader_parameter("cuadro", Vector4(_fila(0), _fila(1), t - floorf(t), _mezcla)); set_instance_shader_parameter("antes", Vector3(_antes, (1.0 if sin_cabeza else 0.0) + (2.0 if punyo else 0.0) + (4.0 if aparta else 0.0) + [0.0, 8.0, 16.0, 32.0][solo], grosor))
