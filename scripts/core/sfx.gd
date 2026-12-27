extends Node
## Pooled sound effects and cross-fading music.

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _music: Array[AudioStreamPlayer] = []
var _cur := 0
var _track := ""
var _unlocked := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.volume_db = -60
		add_child(m)
		_music.append(m)


func play(id: String, vol := 0.0, pitch := 1.0, vary := 0.06) -> void:
	if P.settings.sound <= 0.0 or G.test_mode:
		return
	var t := Time.get_ticks_msec()
	if t - int(_last.get(id, -999)) < 45:
		return
	_last[id] = t
	if not _streams.has(id):
		_streams[id] = load("res://assets/sfx/%s.wav" % id)
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _streams[id]
	p.volume_db = vol - 5.0 + linear_to_db(P.settings.sound)
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	p.play()


func music(id: String) -> void:
	if id == _track or G.test_mode:
		return
	_track = id
	_cur = 1 - _cur
	var m := _music[_cur]
	var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % id)
	s.loop = true
	m.stream = s
	m.volume_db = -50
	m.play()


func _process(d: float) -> void:
	var target := -13.0 + linear_to_db(maxf(P.settings.music, 0.0001))
	for i in 2:
		var m := _music[i]
		if not m.playing:
			continue
		if i == _cur:
			m.volume_db = move_toward(m.volume_db, target, d * 45.0)
		else:
			m.volume_db = move_toward(m.volume_db, -62.0, d * 30.0)
			if m.volume_db <= -61.0:
				m.stop()
