class_name Jugador
extends Node
## Convierte teclado o mando en pasos de un Actor.
var actor: Actor
var activo := true
var objetivo := {}               # lo que tengo delante
var _giro := 0.0

func _init(a: Actor) -> void:
	actor = a; actor.name = "Jugador"

func _process(d: float) -> void:
	_mirar_delante()
	if not activo or actor.moviendo: return
	var dir := ""
	for k in Actor.DIR:
		if Input.is_action_pressed(k): dir = k
		if Input.is_action_just_pressed(k): dir = k; break
	if dir == "": _giro = 0.0; return
	if dir != actor.mira and _giro == 0.0: actor.mirar(dir)     # un toque gira; mantener pulsado anda
	_giro += d
	if _giro < 0.07: return
	var f := Partida.personaje
	if actor.mover(dir, Input.is_action_pressed("correr") and Ficha.modulo(f).puede_correr(f, Tiempo.minuto)):
		Sonido.suena("paso", -20, randf_range(0.9, 1.1))

func _mirar_delante() -> void:
	var c: Vector2i = actor.casilla + Actor.DIR[actor.mira]
	objetivo = {}
	if actor.moviendo: return
	var v := actor.mapa.actor_en(c)
	if v and v.habla != "": objetivo = {"nombre": v.nombre, "habla": v.habla, "actor": v, "pos": v.position + Vector2(8, -38)}; return
	var o := actor.mapa.datos.objeto_en(c)
	if o.is_empty() or (o.has("si") and not Narrativa.cumple(o.si)): return
	objetivo = {"nombre": o.get("nombre", ""), "habla": o.habla, "pos": Vector2(c * 16) + Vector2(8, -6)}
