class_name MiCuerpo
extends Node
## El cuerpo de quien juega mientras hace su vida: sangra, mancha el suelo, se marea, cae y vuelve en sí donde toque. Las cuentas son de Salud; aquí,
## lo que se nota y lo que pasa cuando ya no puede más. En una pelea no hace nada: de eso se ocupa Lid.
const GOTA := 30.0               # píxeles de calle entre gota y gota, sangrando mucho
var _vacio := 0.0
var _late := 0.0
var _anduvo := 0.0
var _donde := Vector2.ZERO
var arma := ""                   # con qué le han dado la última vez
var _j: Juego

func _init(j: Juego) -> void: _j = j; name = "MiCuerpo"; Tiempo.tramo.connect(_tramo)

func _tramo(ahora: int) -> void:
	## Durmiendo o esperando: si el cuerpo no puede más, el rato se acaba ahí.
	if Partida.en_juego and not Partida.suelta: Salud.al_dia(Partida.personaje, ahora); if mal(): Tiempo.cortar("cuerpo")

func minuto(ahora: int) -> void:
	## Antes que nada en cada minuto, y de un tirón si se ha dormido: así no se guarda nunca una partida de alguien que ya ha muerto.
	if not Partida.en_juego or Partida.suelta: return
	Salud.al_dia(Partida.personaje, ahora); if not Partida.personaje.has("salud"): arma = ""
	mira()

func mira() -> void:
	## Lo que se le ve por fuera: la ropa, la cara y cómo anda.
	if _j.jugador == null or _j.lid: return
	var a := _j.jugador.actor; a.senyales = Salud.aspecto(Partida.personaje, Tiempo.minuto); a.andares = Salud.andares(Partida.personaje)

func _process(d: float) -> void:
	var p := Partida.personaje; var hay := Partida.en_juego and _j.vista != null; var f: Dictionary = _j.lid.yo.ficha if _j.lid and _j.lid.yo else p
	var falta := float(Salud.de(f).get("falta", 0.0)) if hay else 0.0; var siente: Array = Salud.criatura(f).get("sintomas", ["palidez"]) if hay else []
	var meta := clampf((falta - 1.6) / 3.6, 0.0, 1.0) if "palidez" in siente else 0.0
	if not is_equal_approx(_vacio, meta): _vacio = move_toward(_vacio, meta, d * 0.4); _j.filtro.material.set_shader_parameter("vacio", _vacio)
	if not hay or _vacio < 0.35: _late = 0.0
	elif not _j.ocupado or _j.lid:
		_late -= d
		if _late <= 0.0: _late = lerpf(0.84, 0.52, _vacio); Sonido.suena("latido", lerpf(-26.0, -12.0, _vacio))
	if hay and not _j.ocupado and _j.lid == null: _gotea(p)

func _gotea(p: Dictionary) -> void:
	var r := float(Salud.de(p).get("sangra", 0.0)); var aqui := _j.jugador.actor.pies(); var paso := aqui.distance_to(_donde); _donde = aqui
	if r < 0.01 or paso > 40.0: return
	_anduvo += paso * clampf(r / 0.2, 0.12, 1.0)
	if _anduvo < GOTA: return
	_anduvo = 0.0; var l := _j.vista.manchas().duplicate(); l.append([aqui / 16.0 + Vector2(randf_range(-0.15, 0.15), randf_range(-0.1, 0.1)), randf_range(0.02, 0.05 + minf(r, 0.3) * 0.15)])
	_j.vista.manchar(l.slice(-120))

func mal() -> bool: return Partida.en_juego and not Partida.suelta and (not Partida.personaje.get("vivo", true) or Salud.nivel(Partida.personaje) >= 7)

func causa() -> String: return "navaja" if arma and Catalogo.ficha("arma", arma).danyo == "letal" else "sangre" if float(Salud.de(Partida.personaje).falta) >= float(Salud.venas(Partida.personaje).muerte) else "golpes"

func cae() -> void:
	## Ya no puede más. En la calle alguien llama, antes o después; en casa no entra nadie.
	var p := Partida.personaje; var a := _j.jugador.actor; _j.ocupado = true; _j.hud.objetivo = {}
	a.caido = "inconsciente" if p.get("vivo", true) else "muerto"; a.t_caida = 0.0; Sonido.suena("cae_cuerpo", -5, 0.9); await _j.fundido(1.0, 1.4)
	if not is_instance_valid(self) or not Partida.en_juego: return
	if not p.get("vivo", true): _j.morir(p.id, Charla.muerte(causa())); return
	var escena: String = await vuelve()
	if not p.get("vivo", true): _j.morir(p.id, Charla.muerte(causa())); return
	if escena == "escena/hospital": _j.ir_a("piso", "puerta")
	else: a.caido = ""; a.t_caida = 0.0
	mira(); _j.autoguardar(); await _j.conversar(escena)

static func vuelve() -> String:
	## Lo que pasa mientras no está. Devuelve la escena con la que vuelve en sí; si no vuelve, su ficha dice que ha muerto.
	var p := Partida.personaje; var s := Salud.de(p); var casa := Objetos.propio(p.lugar); var leve := int(s.letal) + int(s.agravado) < 30 and Salud.sin_sangre(p) < 7 and float(s.sangra) < 0.03
	if leve:                                             # una paliza: se pasa
		await _pasa(35 + absi(hash([Partida.mundo.semilla, Tiempo.minuto])) % 80); if p.vivo: Salud.alivia(p, 5)
		return "escena/suelo"
	if casa:
		for _k in 24 * 21: if p.vivo and Salud.nivel(p) >= 7: await _pasa(60)
		if p.vivo and Salud.nivel(p) >= 7: p.vivo = false
		return "escena/suelo_casa"
	await _pasa(Cuerpos._tardan(p.id, p.lugar))                # hasta que alguien pasa y llama
	if not p.vivo: return ""
	var dias := 2 if int(s.letal) + int(s.agravado) < 50 else 5
	Salud.curar(p, true); Salud.alivia(p, 4); await _pasa(dias * 1440); return "escena/hospital"

static func _pasa(n: int) -> void:
	## Estando así no te despierta nadie: lo que iba a interrumpirte pasa sin ti.
	var meta := Tiempo.minuto + n
	while Tiempo.minuto < meta and Partida.personaje.get("vivo", true):
		var q := meta - Tiempo.minuto if float(Salud.de(Partida.personaje).sangra) == 0.0 else 1      # desangrándose, minuto a minuto
		await Tiempo.saltar(q, true); Salud.al_dia(Partida.personaje, Tiempo.minuto)
