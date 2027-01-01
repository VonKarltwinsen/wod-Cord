class_name Modelos3D
extends RefCounted
## Cuerpos pensados para verse de cerca y desde cualquier lado. La ficha del mapa sigue diciendo solo qué objeto es y dónde está:
## aquí se decide cómo se levanta. Sirve también para mirarlo desde un balcón, así que nada es un cartón.
const COPA := {"cipres": Color("#2f5238"), "abeto": Color("#2a4f40")}
const TORNO := ["arbol", "bombona", "sombrilla", "bolardo", "bolardo_gris", "extintor", "deposito", "botellas"]      # se hacen girar sobre su eje
const PLANTA := {"maceta": 12, "aspidistra": 22}      # fila del dibujo donde empieza el tiesto; lo de arriba son hojas
const HIERRO := Color("#454c5e"); const HIERRO2 := Color("#77809a"); const MADERA := Color("#7a4c33"); const MADERA2 := Color("#94603f"); const CHAPA := Color("#cfd2cf"); const TELA := Color("#23242c")
var _de: WeakRef                       # sin fuerza: si los dos se sujetan el uno al otro, ninguno se borra nunca
var k: Constructor3D:
	get: return _de.get_ref()

func _init(obra: Constructor3D) -> void:
	_de = weakref(obra)

func p(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, c: Color) -> void:
	k.prisma(Vector3(minf(x0, x1), y0, minf(z0, z1)), Vector3(maxf(x0, x1), y1, maxf(z0, z1)), c)

func reja(x0: float, x1: float, z: float, h: float, paso: float, c: Color, c2: Color, desde := 0.1) -> void:
	p(x0, h - 0.07, z - 0.05, x1, h, z + 0.05, c2); p(x0, desde, z - 0.03, x1, desde + 0.05, z + 0.03, c)
	var n := maxi(1, roundi((x1 - x0) / paso))
	for i in n: var x := x0 + (i + 0.5) * (x1 - x0) / n; p(x - 0.018, desde, z - 0.018, x + 0.018, h - 0.07, z + 0.018, c)

func reja_lado(x: float, z0: float, z1: float, h: float, paso: float, c: Color, c2: Color, desde := 0.1) -> void:
	p(x - 0.05, h - 0.07, z0, x + 0.05, h, z1, c2); p(x - 0.03, desde, z0, x + 0.03, desde + 0.05, z1, c)
	var n := maxi(1, roundi((z1 - z0) / paso))
	for i in n: var z := z0 + (i + 0.5) * (z1 - z0) / n; p(x - 0.018, desde, z - 0.018, x + 0.018, h - 0.07, z + 0.018, c)

const TOLDOS := [["#c8433a", "#e8a23a", "#3f8a5a"], ["#3a6ea8", "#e0c03e", "#b0487e"]]      # como en tools/arte_mobiliario.py
func _parasol(t: String, x: float, z: float, h: float) -> void:
	## Sombrilla gigante: color por arriba, blanca por debajo, con su corona de lucecitas.
	var r := float(t.substr(7, 1)); var c := Color(TOLDOS[int(r) % 2][int(t.get_slice("_", 1))]); var bl := Color("#e9e7e0"); const N := 16
	p(x - 0.09, 0, z - 0.09, x + 0.09, h, z + 0.09, bl); p(x - 0.25, 0, z - 0.25, x + 0.25, 0.12, z + 0.25, Color("#b9bcc0"))
	var cima := Vector3(x, h + 0.55, z); var bajo := Vector3(x, h - 0.1, z); var liso := Constructor3D.LISO
	for i in N:
		var a := i * TAU / N; var b := a + TAU / N; var u := Vector3(x + cos(a) * r, h, z + sin(a) * r); var v := Vector3(x + cos(b) * r, h, z + sin(b) * r); var ca := Vector3(0, 0.22, 0)
		k._cuadro(cima, cima, v, u, liso, Vector3.ZERO, c * (1.0 if i % 2 else 0.93)); k._cuadro(u + ca * 0.0, v, v - ca, u - ca, liso, Vector3.ZERO, c * 0.8); k._cuadro(bajo, bajo, u - ca * 0.3, v - ca * 0.3, liso, Vector3.ZERO, bl)
		var m := Vector3(x + cos(a) * r * 0.62, h - 0.12, z + sin(a) * r * 0.62); p(m.x - 0.09, m.y - 0.05, m.z - 0.09, m.x + 0.09, m.y, m.z + 0.09, Color("#fff3cf"))

func pon(o: Dictionary, px: Rect2, x0: float, w: float, h: float) -> bool:
	## Devuelve false si ese objeto no tiene modelo propio.
	var x: float = o.x; var z: float = o.y; var xm := x0 + w / 2; var zm: float = z + 0.55 + o.get("dy", 0) / 16.0
	if COPA.has(o.t): k.torno(px, Vector3(xm, 0, zm), COPA[o.t]); return true
	if o.t in TORNO: k.torno(px, Vector3(xm, 0, zm)); return true
	if PLANTA.has(o.t):
		var f: int = PLANTA[o.t]; var tiesto := (px.size.y - f) / 16.0
		k.torno(Rect2(px.position + Vector2(0, f), Vector2(px.size.x, px.size.y - f)), Vector3(xm, 0, zm)); k.cruz(Rect2(px.position, Vector2(px.size.x, f + 1)), Vector3(xm, tiesto - 0.08, zm), 3); return true
	if o.t.begins_with("parasol"): _parasol(o.t, xm, zm, h); return true
	match o.t:
		"barandilla": reja(x, x + 1, z + 0.08, 1.25, 0.166, HIERRO, HIERRO2)
		"barandilla_lado":
			var lx := x + 0.08 if o.get("dx", 0) < 8 else x + 0.92
			reja_lado(lx, z - 0.92, z + 1, 1.25, 0.166, HIERRO, HIERRO2); p(lx - 0.06, 0, z - 0.98, lx + 0.06, 1.3, z - 0.86, HIERRO2)
		"valla": reja(x0, x0 + w, z + 0.9, h, 0.25, Color("#8f9aa8"), Color("#aab4c0")); p(xm - 0.55, h * 0.35, z + 0.86, xm + 0.55, h * 0.75, z + 0.93, Color("#33558a")); p(xm - 0.35, h * 0.52, z + 0.855, xm + 0.35, h * 0.58, z + 0.935, Color("#e6e2d6"))
		"valla_lado": reja_lado(x + 0.5, z + 1 - h, z + 1, 1.7, 0.25, Color("#8f9aa8"), Color("#aab4c0"))
		"valla_piscina": reja(x, x + 1, z + 0.9, 1.25, 0.25, Color("#b9c2c6"), Color("#dfe4e2"))
		"valla_piscina_v": reja_lado(x + 0.5, z, z + 1, 1.25, 0.25, Color("#b9c2c6"), Color("#dfe4e2"))
		"verja":
			var lad := Color("#b08d63"); var hie := Color("#4a2f26")
			for a: float in [x, x + 5.6]: p(a, 0, z + 0.2, a + 0.4, 3.4, z + 0.8, lad)
			p(x, 3.0, z + 0.15, x + 6, 3.4, z + 0.85, lad.lightened(0.1))
			for t in [[x + 0.4, x + 1.8], [x + 1.85, x + 2.98], [x + 3.02, x + 4.15], [x + 4.2, x + 5.6]]: reja(t[0], t[1], z + 0.5, 2.95, 0.17, hie, hie.lightened(0.12), 0.08); p(t[0], 1.4, z + 0.46, t[1], 1.48, z + 0.54, hie.lightened(0.08))
			p(x + 2.8, 1.15, z + 0.42, x + 3.2, 1.5, z + 0.58, Color("#9a8a5a"))
		"pretil": var zp := z + float(o.get("dy", 0)) / 16.0; p(x, 0, zp + 0.3, x + 1, 0.95, zp + 0.62, Color("#d8d2c2")); p(x, 0.95, zp + 0.24, x + 1, 1.06, zp + 0.68, Color("#a3603f"))      # en el borde, no dentro de la azotea
		"pergola": p(x0, 3.0, z + 0.4, x0 + w, 3.2, z + 0.6, Color("#cdb88e"))
		"farola":
			var e := bool(o.get("espejo", false)); var g := -1.0 if e else 1.0; var f := x0 + (w - 5.0 / 16 if e else 5.0 / 16)      # el brazo, siempre hacia la calzada
			p(f - 0.07, 0, zm - 0.07, f + 0.07, h - 0.25, zm + 0.07, Color("#5b6678")); p(f - 0.14, 0, zm - 0.14, f + 0.14, 0.5, zm + 0.14, Color("#454c5e"))
			for q in [[0.0, 0.95, -0.3, -0.2, 0.05, "#6d788c"], [0.85, 1.5, -0.3, -0.12, 0.14, "#7d879a"], [0.92, 1.44, -0.33, -0.3, 0.1, "#fff0c8"]]: p(minf(f + q[0] * g, f + q[1] * g), h + q[2], zm - q[4], maxf(f + q[0] * g, f + q[1] * g), h + q[3], zm + q[4], Color(q[5]))
		"farola_globos":
			p(xm - 0.05, 0, zm - 0.05, xm + 0.05, h - 0.5, zm + 0.05, Color("#333a4c")); p(xm - 0.16, 0, zm - 0.16, xm + 0.16, 0.35, zm + 0.16, Color("#333a4c")); p(xm - 0.55, h - 0.95, zm - 0.03, xm + 0.55, h - 0.88, zm + 0.03, Color("#333a4c")); p(xm - 0.03, h - 0.95, zm - 0.55, xm + 0.03, h - 0.88, zm + 0.55, Color("#333a4c"))
			for g in [Vector3(-0.55, 0, 0), Vector3(0.55, 0, 0), Vector3(0, 0, -0.55), Vector3(0, 0, 0.55), Vector3(0, 0.35, 0)]: k.bola(Vector3(xm, h - 0.68, zm) + g, 0.22, Color("#dfe0da"))
		"banco":
			for i in 3: p(x0 + 0.02, 0.5, zm - 0.3 + i * 0.2, x0 + w - 0.02, 0.57, zm - 0.14 + i * 0.2, MADERA2 if i % 2 else MADERA)
			for i in 2: p(x0 + 0.02, 0.75 + i * 0.24, zm - 0.42, x0 + w - 0.02, 0.92 + i * 0.24, zm - 0.36, MADERA2)
			for a: float in [x0 + 0.25, x0 + w - 0.33]: p(a, 0, zm - 0.4, a + 0.08, 1.16, zm - 0.34, HIERRO); p(a, 0, zm + 0.2, a + 0.08, 0.5, zm + 0.26, HIERRO); p(a, 0.42, zm - 0.4, a + 0.08, 0.5, zm + 0.26, HIERRO)
		"aire":
			p(x0, 0.12, z + 0.25, x0 + w, 1.1, z + 0.85, CHAPA); k.disco(Vector3(x0 + w * 0.38, 0.61, z + 0.86), 0.38, Color("#4a4f58")); k.disco(Vector3(x0 + w * 0.38, 0.61, z + 0.865), 0.1, CHAPA)
			for i in 4: p(x0 + w * 0.7, 0.3 + i * 0.18, z + 0.84, x0 + w * 0.94, 0.35 + i * 0.18, z + 0.87, Color("#9aa0a2"))
			for a: float in [x0 + 0.2, x0 + w - 0.35]: p(a, 0, z + 0.3, a + 0.15, 0.12, z + 0.8, TELA)
		"tendedero":
			var z0 := z + 0.1; var z1 := z + 0.9
			for a: float in [x0 + 0.25, x0 + w - 0.29]: p(a, 0, z0 + 0.1, a + 0.04, 1.3, z0 + 0.14, CHAPA); p(a, 0, z1 - 0.14, a + 0.04, 1.3, z1 - 0.1, CHAPA)
			for i in 5: var zz := z0 + i * 0.2; p(x0 + 0.05, 1.3, zz - 0.012, x0 + w - 0.05, 1.325, zz + 0.012, CHAPA)
			for r in [[0.15, 0.6, 0, 0.75, "#23242c"], [0.9, 1.25, 1, 0.55, "#8a1c2a"], [1.35, 1.8, 0, 0.6, "#cfc6b4"], [0.3, 0.75, 3, 0.7, "#3b4560"], [1.1, 1.75, 4, 0.9, "#2c2e38"]]: p(x0 + r[0], 1.31 - r[3], z0 + r[2] * 0.2 - 0.02, x0 + r[1], 1.33, z0 + r[2] * 0.2 + 0.02, Color(r[4]))
		"puerta_balcon":
			for a in [[x0 + 0.02, -1], [x0 + w - 0.07, 1]]: p(a[0] + 0.3 * -a[1] * 0, 0, z - 1.9, a[0] + 0.05, 2.6, z - 0.9, Color("#e6e2d6")); k.vidrio(a[0] - 0.01 * a[1], z - 1.8, z - 1.0, 0.25, 2.45)
			p(x0 + 0.5, 2.6, z - 1.95, x0 + w - 0.5, 2.75, z - 1.8, Color("#e6e2d6")); p(x0 + 0.5, 2.75, z - 1.95, x0 + w - 0.5, 3.0, z - 1.85, Color("#6a6184"))
		"sofa":                                            # mira a la tele: el respaldo, hacia ti
			var tela := Color("#454c5e"); var tela2 := Color("#565e73"); var manta := Color("#7a1f2e")
			p(x0 + 0.06, 0.06, z + 0.02, x0 + w - 0.06, 0.34, z + 1.0, tela.darkened(0.25)); p(x0 + 0.06, 0.3, z + 0.76, x0 + w - 0.06, 1.08, z + 1.0, tela)
			for a: float in [x0, x0 + w - 0.34]: p(a, 0.06, z, a + 0.34, 0.74, z + 0.98, tela2)
			for i in 2: var a := x0 + 0.36 + i * (w - 0.72) / 2; p(a, 0.34, z + 0.03, a + (w - 0.72) / 2 - 0.03, 0.52, z + 0.76, tela2); p(a, 0.52, z + 0.6, a + (w - 0.72) / 2 - 0.03, 1.0, z + 0.78, tela2)
			p(x0 + 0.5, 0.55, z + 0.58, x0 + 1.45, 1.11, z + 0.6, manta); p(x0 + 0.5, 1.08, z + 0.58, x0 + 1.45, 1.11, z + 1.02, manta); p(x0 + 0.5, 0.35, z + 1.0, x0 + 1.45, 1.11, z + 1.02, manta); p(x0 + 0.5, 0.52, z + 0.1, x0 + 1.45, 0.545, z + 0.6, manta)
			for fr: float in [0.5, 0.8]: p(x0 + 0.5, fr, z + 1.0, x0 + 1.45, fr + 0.05, z + 1.026, Color("#b0702c"))
			p(x0 + w - 0.9, 0.6, z + 0.995, x0 + w - 0.62, 0.64, z + 1.006, Color("#b8b2a4")); p(x0 + w - 0.9, 0.5, z + 0.995, x0 + w - 0.62, 0.54, z + 1.006, Color("#b8b2a4"))
		"cama":                                            # la cabecera, al norte
			var n := z - 2.0; var roja := Color("#7a1f2e"); var sab := Color("#cfc0a0")
			for a: float in [x0 + 0.04, x0 + w - 0.12]: p(a, 0, n + 0.02, a + 0.08, 1.5, n + 0.1, HIERRO2); p(a, 0, z + 0.86, a + 0.08, 0.72, z + 0.94, HIERRO2)
			reja(x0 + 0.1, x0 + w - 0.1, n + 0.06, 1.4, 0.24, HIERRO, HIERRO2, 0.5); reja(x0 + 0.1, x0 + w - 0.1, z + 0.9, 0.7, 0.3, HIERRO, HIERRO2, 0.2)
			p(x0 + 0.06, 0.2, n + 0.1, x0 + w - 0.06, 0.32, z + 0.88, HIERRO); p(x0 + 0.05, 0.32, n + 0.1, x0 + w - 0.05, 0.54, z + 0.86, sab)
			p(x0 + 0.02, 0.26, n + 1.0, x0 + w - 0.02, 0.59, z + 0.89, roja); p(x0 + 0.02, 0.585, n + 0.86, x0 + w - 0.02, 0.61, n + 1.16, sab.lightened(0.15)); p(x0 + 0.3, 0.54, n + 0.2, x0 + w - 0.3, 0.7, n + 0.72, sab.lightened(0.25))
			for i in 4: p(x0 + 0.03, 0.59, n + 1.5 + i * 0.4, x0 + w - 0.03, 0.597, n + 1.55 + i * 0.4, roja.darkened(0.25))
		"mesa_baja":                                       # los restos de anoche, cada uno con su bulto
			p(x0, 0.5, zm - 0.42, x0 + w, 0.58, zm + 0.42, MADERA2); p(x0 + 0.1, 0.18, zm - 0.34, x0 + w - 0.1, 0.22, zm + 0.34, MADERA)
			for a: float in [x0 + 0.03, x0 + w - 0.11]: for b: float in [zm - 0.39, zm + 0.31]: p(a, 0, b, a + 0.08, 0.5, b + 0.08, MADERA.darkened(0.2))
			var verde := Color("#2f5a45")
			for q in [[0.42, -0.16, 0.34], [0.66, -0.25, 0.3]]: var c := Vector3(x0 + q[0], 0.58, zm + q[1]); k.tapa(c + Vector3(0, q[2] * 0.68, 0), 0.06, q[2] * 0.68, verde); k.tapa(c + Vector3(0, q[2], 0), 0.025, q[2] * 0.34, verde.lightened(0.12)); k.tapa(c + Vector3(0, 0.17, 0), 0.063, 0.09, Color("#d8a24a"))
			k.tapa(Vector3(x0 + 1.02, 0.605, zm + 0.1), 0.19, 0.025, Color("#e6e0cf")); k.tapa(Vector3(x0 + 1.02, 0.615, zm + 0.1), 0.13, 0.012, Color("#cfc7b4"))
			for i in 7: k.bola(Vector3(x0 + 1.02 + cos(i * 0.9) * (0.03 + i * 0.011), 0.64, zm + 0.1 + sin(i * 0.9) * (0.03 + i * 0.011)), 0.024, Color("#8fae5a"), Constructor3D.LISO, 3, 5)      # las uvas que sobraron
			for q in [[1.36, -0.2], [1.52, 0.02]]: k.tapa(Vector3(x0 + q[0], 0.72, zm + q[1]), 0.05, 0.09, Color("#c9d6da")); k.tapa(Vector3(x0 + q[0], 0.64, zm + q[1]), 0.012, 0.06, Color("#c9d6da")); k.tapa(Vector3(x0 + q[0], 0.59, zm + q[1]), 0.04, 0.01, Color("#c9d6da"))
			k.tapa(Vector3(x0 + 0.3, 0.62, zm + 0.2), 0.1, 0.04, Color("#4a4f58")); p(x0 + 0.24, 0.62, zm + 0.19, x0 + 0.36, 0.635, zm + 0.205, Color("#e9e3d5"))
			p(x0 + 1.55, 0.58, zm + 0.16, x0 + 1.9, 0.62, zm + 0.26, TELA); p(x0 + 1.59, 0.62, zm + 0.19, x0 + 1.63, 0.626, zm + 0.23, Color("#d23c3e"))
		"plafon":                                            # encendido, da luz propia (alfa 0)
			var te := Constructor3D.TECHO; var on: bool = o.get("brilla", false); k.tapa(Vector3(x + 0.5, te - 0.0, z + 0.5), 0.34, 0.1, Color("#8d8a84"))
			for i in 6: var a := i * TAU / 6; var b := a + TAU / 12; var e := b + TAU / 12; var c := Vector3(x + 0.5, te - 0.11, z + 0.5); k._cuadro(c, c + Vector3(cos(a), 0, sin(a)) * 0.3, c + Vector3(cos(b), 0, sin(b)) * 0.3, c + Vector3(cos(e), 0, sin(e)) * 0.3, Constructor3D.LISO, Vector3.DOWN, Color(1.0, 0.95, 0.8, 0.0) if on else Color("#c9c5b8"))
		"papelera": p(xm - 0.03, 0, zm - 0.03, xm + 0.03, 0.55, zm + 0.03, HIERRO); k.caja_dibujo(Rect2(px.position, Vector2(px.size.x, 17)), Vector3(xm, 0.45, zm), 0.5)
		"silla", "mesa_bar":
			if o.t == "silla":
				p(xm - 0.28, 0.5, zm - 0.28, xm + 0.28, 0.58, zm + 0.28, Color("#7a2630")); p(xm - 0.28, 0.58, zm + 0.22, xm + 0.28, 1.25, zm + 0.28, MADERA) if o.get("alreves", false) else p(xm - 0.28, 0.58, zm - 0.28, xm + 0.28, 1.25, zm - 0.22, MADERA)
				for a: float in [-0.26, 0.2]: for b: float in [-0.26, 0.2]: p(xm + a, 0, zm + b, xm + a + 0.06, 0.5, zm + b + 0.06, MADERA)
			else:
				p(xm - 0.04, 0, zm - 0.04, xm + 0.04, 0.92, zm + 0.04, CHAPA); k.tapa(Vector3(xm, 0.95, zm), 0.5, 0.05, Color("#b9bdbd")); k.tapa(Vector3(xm, 0.03, zm), 0.28, 0.03, HIERRO)
				p(xm - 0.08, 1.0, zm - 0.05, xm + 0.02, 1.16, zm + 0.05, Color("#c08a3c"))
				for a: float in [-0.95, 0.95]:
					p(xm + a - 0.24, 0.55, zm - 0.24, xm + a + 0.24, 0.6, zm + 0.24, CHAPA); var b := a + 0.22 * signf(a); p(xm + b - 0.02, 0.6, zm - 0.24, xm + b + 0.02, 1.15, zm + 0.24, CHAPA.darkened(0.1))
					for q: float in [-0.22, 0.18]: for r: float in [-0.22, 0.18]: p(xm + a + q, 0, zm + r, xm + a + q + 0.04, 0.55, zm + r + 0.04, CHAPA.darkened(0.3))
		"columpio":
			for a: float in [x0 + 0.1, x0 + w - 0.2]: k.viga(Vector3(a, 0, zm - 0.7), Vector3(a, h, zm), 0.1, Color("#b5502f")); k.viga(Vector3(a, 0, zm + 0.7), Vector3(a, h, zm), 0.1, Color("#b5502f"))
			p(x0, h - 0.05, zm - 0.07, x0 + w, h + 0.1, zm + 0.07, Color("#3f6aa8"))
			for c: float in [0.33, 0.67]:
				for a: float in [-0.25, 0.25]: p(x0 + w * c + a - 0.012, 0.6, zm - 0.012, x0 + w * c + a + 0.012, h, zm + 0.012, HIERRO2)
				p(x0 + w * c - 0.3, 0.54, zm - 0.14, x0 + w * c + 0.3, 0.6, zm + 0.14, TELA)
		"naranjo":
			var az := absi(hash([x, z])); var q := Vector3(xm, 2.85, zm); var c := Color("#3d6b3a").lerp(Color("#4b7740"), az % 7 / 7.0)
			p(xm - 0.1, 0, zm - 0.1, xm + 0.1, 2.1, zm + 0.1, Color("#6b4a36")); k.bola(q, 0.98 + az % 4 * 0.03, c, Constructor3D.FRUTA, 7, 12)
			for i in 4: var a := i * TAU / 4 + az % 6; k.bola(q + Vector3(cos(a) * 0.55, -0.12 + 0.3 * (i % 2), sin(a) * 0.55), 0.58, c * (0.95 + 0.05 * i), Constructor3D.FRUTA, 5, 8)
		"palmera":
			for i in 10: var g := 0.17 - i * 0.005; p(xm - g, i * 0.42, zm - g, xm + g, (i + 1) * 0.42, zm + g, Color("#6b4a32") if i % 2 else Color("#5a3c28"))
			for i in 11:
				var a := i * TAU / 11; var q := Vector3(xm, 4.15, zm); var largo := 1.9 if i % 2 else 1.6; var d := Vector3(cos(a), 0, sin(a)); var c := Color("#3f6b42") if i % 3 else Color("#4f8048")
				k.hoja(q, q + d * largo * 0.55 + Vector3(0, 0.5 if i % 2 else 0.85, 0), 0.34, c); k.hoja(q + d * largo * 0.55 + Vector3(0, 0.5 if i % 2 else 0.85, 0), q + d * largo + Vector3(0, -0.35 if i % 2 else 0.3, 0), 0.26, c.darkened(0.12))
			k.bola(Vector3(xm, 4.1, zm), 0.24, Color("#a8692e"))
		"antena_tele":
			p(xm - 0.025, 0, zm - 0.025, xm + 0.025, h, zm + 0.025, HIERRO2); p(xm - 0.7, h - 0.2, zm - 0.02, xm + 0.7, h - 0.16, zm + 0.02, HIERRO2)
			for i in 7: var a := xm - 0.65 + i * 0.21; p(a - 0.012, h - 0.19, zm - 0.45 + i * 0.03, a + 0.012, h - 0.165, zm + 0.45 - i * 0.03, HIERRO2)
		"parabolica": p(xm - 0.03, 0, zm - 0.03, xm + 0.03, 0.8, zm + 0.03, HIERRO2); k.disco(Vector3(xm, 0.95, zm + 0.1), 0.5, CHAPA, 0.5); k.viga(Vector3(xm, 0.75, zm + 0.1), Vector3(xm, 1.15, zm + 0.5), 0.03, HIERRO)
		"chimenea": p(xm - 0.35, 0, zm - 0.3, xm + 0.35, h - 0.5, zm + 0.3, Color("#d8cba9")); p(xm - 0.45, h - 0.5, zm - 0.4, xm + 0.45, h - 0.38, zm + 0.4, Color("#a3603f")); p(xm - 0.18, h - 0.38, zm - 0.18, xm + 0.18, h - 0.1, zm + 0.18, TELA)
		"claraboya": p(x0, 0, z - 0.1, x0 + w, 0.35, z + 0.95, CHAPA); p(x0 + 0.08, 0.35, z, x0 + w - 0.08, 0.4, z + 0.85, Color("#3f5f86"))
		"ropa_tendida":
			for a: float in [x0, x0 + w - 0.06]: p(a, 0, zm - 0.03, a + 0.06, 1.95, zm + 0.03, HIERRO2)
			p(x0, 1.9, zm - 0.01, x0 + w, 1.92, zm + 0.01, CHAPA); k._de_pie(x0, zm, w, h, px, 1.95 - h)
		"senal_parking", "senal_peatones", "senal_prohibido": p(xm - 0.03, 0, zm - 0.03, xm + 0.03, h - 0.3, zm + 0.03, CHAPA); k.placa(Rect2(px.position, Vector2(px.size.x, 15)), Vector3(xm, h, zm + 0.05), CHAPA.darkened(0.3))
		"fuente_patio":
			var c := Vector3(x0 + w / 2, 0, z - 0.5); k.tapa(c + Vector3(0, 0.5, 0), 1.62, 0.5, Color("#b8b0a0")); k.tapa(c + Vector3(0, 0.51, 0), 1.4, 0.02, Color("#2f7480")); k.tapa(c + Vector3(0, 1.3, 0), 0.22, 1.3, Color("#c6bfae")); k.tapa(c + Vector3(0, 1.4, 0), 0.6, 0.14, Color("#d2cbba"))
		"hamaca": w = 2.0; p(x0, 0.35, z + 0.15, x0 + w * 0.7, 0.42, z + 0.85, Color("#e8e6de")); k.viga(Vector3(x0 + w * 0.68, 0.38, z + 0.5), Vector3(x0 + w, 0.95, z + 0.5), 0.08, Color("#e8e6de"), 0.7); p(x0 + 0.1, 0, z + 0.2, x0 + 0.16, 0.35, z + 0.8, CHAPA); p(x0 + w * 0.6, 0, z + 0.2, x0 + w * 0.6 + 0.06, 0.35, z + 0.8, CHAPA)
		"parada_bus":
			p(x0, 2.55, z - 0.1, x0 + w, 2.72, z + 0.95, Color("#3b4a58")); p(x0 + 0.9, 2.72, z + 0.2, x0 + 2.3, 2.95, z + 0.4, Color("#2f8a5a"))
			for a: float in [x0 + 0.08, x0 + w - 0.16]: p(a, 0, z + 0.04, a + 0.08, 2.55, z + 0.12, Color("#4a5866")); p(a, 0, z + 0.75, a + 0.08, 2.55, z + 0.83, Color("#4a5866"))
			for h0: float in [0.45, 2.3]: p(x0 + 0.1, h0, z + 0.05, x0 + w - 0.1, h0 + 0.05, z + 0.10, Color("#9fb6c0"))
			p(x0 + 0.3, 0.5, z + 0.14, x0 + w - 1.0, 0.58, z + 0.52, MADERA); p(x0 + 0.5, 0, z + 0.2, x0 + 0.58, 0.5, z + 0.4, HIERRO); p(x0 + w - 1.3, 0, z + 0.2, x0 + w - 1.22, 0.5, z + 0.4, HIERRO)
			p(x0 + w - 0.14, 0.4, z - 0.2, x0 + w - 0.04, 2.3, z + 0.7, Color("#e9e3d5")); p(x0 + w - 0.155, 0.6, z - 0.1, x0 + w - 0.025, 2.1, z + 0.6, Color("#7a3a5a"))
		"semaforo":
			p(xm - 0.05, 0, zm - 0.05, xm + 0.05, 2.7, zm + 0.05, Color("#3a3f4a")); p(xm - 0.2, 2.6, zm - 0.14, xm + 0.2, 3.75, zm + 0.14, Color("#1d2026"))
			for q in [[3.52, "#5a1f22"], [3.18, "#5a431c"], [2.84, "#1f4a34"]]: k.disco(Vector3(xm, q[0], zm + 0.15), 0.13, Color(q[1])); k.disco(Vector3(xm, q[0], zm - 0.15), 0.13, Color(q[1]))
		"platano":
			var az := absi(hash([x, z])); var c := Color("#8f8672"); var tr := Vector3(xm, 2.6, zm)
			p(xm - 0.2, 0, zm - 0.2, xm + 0.2, 2.7, zm + 0.2, c); p(xm - 0.24, 0.9, zm - 0.16, xm + 0.24, 1.7, zm + 0.16, Color("#a9a08a"))
			for i in 6:
				var a := i * TAU / 6 + az % 6; var q := tr + Vector3(cos(a) * 0.9, 1.3 + 0.4 * (i % 2), sin(a) * 0.9); k.viga(tr, q, 0.15, c)
				for e in 3: var b := a + (e - 1) * 0.75; var q2 := q + Vector3(cos(b) * 0.8, 0.9 + 0.25 * e, sin(b) * 0.8); k.viga(q, q2, 0.07, c.darkened(0.15)); k.viga(q2, q2 + Vector3(cos(b + 0.6) * 0.45, 0.55, sin(b + 0.6) * 0.45), 0.04, c.darkened(0.25))
		_: return false
	return true
