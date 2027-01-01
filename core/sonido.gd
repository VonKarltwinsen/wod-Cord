extends Node
## Efectos sueltos y ambientes en bucle con fundido.
var _voces: Array[AudioStreamPlayer] = []
var _bucles := {}
var _musica: Array = []          # el tema que suena y los que se van
var _tema := ""
var _i := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in 8:
		var a := AudioStreamPlayer.new(); add_child(a); _voces.append(a)

func suena(n: String, db := 0.0, tono := 1.0) -> void:
	var v := _voces[_i]; _i = (_i + 1) % _voces.size()
	v.stream = load("res://audio/%s.wav" % n); v.volume_db = db; v.pitch_scale = tono; v.play()

func musica(n: String) -> void:
	## Cambia de tema con fundido. "" la apaga.
	if n == _tema: return
	_tema = n
	for v in _musica: v.set_meta("sube", false)
	if n == "": return
	var a := AudioStreamPlayer.new(); var s: AudioStreamWAV = load("res://audio/musica/%s.wav" % n).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate)
	a.stream = s; a.volume_db = -50; a.set_meta("sube", true); add_child(a); a.play(); _musica.append(a)

func _mezcla(d: float) -> void:
	var tope := -14.0 + linear_to_db(maxf(Ajustes.valores.musica / 7.0, 0.001))
	for a in _musica.duplicate():
		a.volume_db = move_toward(a.volume_db, tope if a.get_meta("sube") else -60.0, d * 18.0)
		if a.volume_db <= -59.0 and not a.get_meta("sube"): _musica.erase(a); a.queue_free()

func ambiente(n: String, db: float) -> void:
	## db <= -60 lo apaga
	if not _bucles.has(n):
		if db <= -60: return
		var a := AudioStreamPlayer.new()
		var s: AudioStreamWAV = load("res://audio/%s.wav" % n).duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate)
		a.stream = s; a.volume_db = -60; add_child(a); a.play(); _bucles[n] = {"voz": a, "db": db}
	_bucles[n].db = db

func _process(d: float) -> void:
	_mezcla(d)
	for n in _bucles:
		var b: Dictionary = _bucles[n]
		b.voz.volume_db = move_toward(b.voz.volume_db, b.db, d * 40.0)
		b.voz.stream_paused = b.voz.volume_db <= -59.0
