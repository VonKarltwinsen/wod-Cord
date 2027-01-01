extends Node
## Efectos sueltos y ambientes en bucle con fundido.
var _voces: Array[AudioStreamPlayer] = []
var _bucles := {}
var _i := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in 8:
		var a := AudioStreamPlayer.new(); add_child(a); _voces.append(a)

func suena(n: String, db := 0.0, tono := 1.0) -> void:
	var v := _voces[_i]; _i = (_i + 1) % _voces.size()
	v.stream = load("res://audio/%s.wav" % n); v.volume_db = db; v.pitch_scale = tono; v.play()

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
	for n in _bucles:
		var b: Dictionary = _bucles[n]
		b.voz.volume_db = move_toward(b.voz.volume_db, b.db, d * 40.0)
		b.voz.stream_paused = b.voz.volume_db <= -59.0
