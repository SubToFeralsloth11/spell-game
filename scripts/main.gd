class_name Main
extends Node3D
## App shell: loading, camera, the game loop, casting, adaptive quality.

var state := "load"            # load, title, play, menu, trial, dead, cine
var cam: Camera3D
var time_scale := 1.0
var cast_no := 0
var stroke := PackedVector2Array()   # live stroke in screen space
var stroke_beat := false
var quality := 3
var fps := 60.0
var _stop := 0.0
var _stop_scale := 0.05
var _cam_pos := Vector3.ZERO
var _zoom := 1.0
var _save_t := 0.0
var _q_t := 0.0
var _q_frames := 0
var _q_slow := 0              # slow seconds in a row
var _q_late := 0              # late frames this second
var _q_hold := 0.0
var _scale_3d := 1.0
var _max_scale := 1.0
var _js_poll := 0.0
var _gaze := Vector3.ZERO      # something the camera leans toward for a moment
var _gaze_t := 0.0


func _ready() -> void:
	G.main = self
	process_mode = PROCESS_MODE_ALWAYS
	cam = Camera3D.new()
	cam.fov = 46.0
	cam.near = 0.5
	cam.far = 140.0
	add_child(cam)
	G.hud = Hud.new()
	add_child(G.hud)
	await get_tree().process_frame
	await get_tree().process_frame
	ModelLib.load_all()
	await get_tree().process_frame
	G.world = World.new()
	add_child(G.world)
	G.world.build()
	await get_tree().process_frame
	G.fx = Fx.new()
	add_child(G.fx)
	G.spells = Forms.new()
	add_child(G.spells)
	G.director = Wilds.new()
	add_child(G.director)
	G.cinema = Cinema.new()
	add_child(G.cinema)
	G.player = Player.new()
	add_child(G.player)
	G.player.position = Vector3(P.START.x, G.world.ground(P.START.x, P.START.z), P.START.z)
	apply_quality()
	Recognizer.read(PackedVector2Array([Vector2(0, 0), Vector2(50, 90), Vector2(100, 0)]), DB.SPELL_ORDER)
	_snap_cam()
	await Sfx.preload_all()
	await _warm_up()
	state = "title"
	G.hud.loaded()
	Sfx.music("title")


## Draws one of everything behind the loading screen so no shader compiles mid-fight.
func _warm_up() -> void:
	G.world.update(G.player.position, 0.016)
	var all := []
	for m in ["wizard_apprentice", "guardian", "slime", "boar", "spore", "keeper", "smith", "bramblemaw", "chest"]:
		var r := Rig.make(m)
		add_child(r)
		r.position = G.player.position + Vector3(all.size() * 2.0 - 4.0, 0, -4)
		r.set_fade(0.5)
		all.append(r)
	for k in 7:
		G.fx.p(k, G.player.position + Vector3(k - 3, 2, 0), Vector3.UP, 1.0, 0.5, 0.1, Color.WHITE)
	var marks := []
	for k in 5:
		marks.append(G.fx.tele(k, G.player.position + Vector3(k * 3 - 6, 0, 0), Vector3.FORWARD, Vector2(3, 3), Color.RED))
	G.fx.begin_orbs()
	G.fx.orb(G.player.position + Vector3.UP, Vector3.UP, Color.WHITE, 1.0)
	G.spells._spike(G.player.position + Vector3(2, 0, 0), Vector3.FORWARD)
	G.spells._update_spikes(0.05)
	var gl := G.director._glyph(self, "star", G.player.position + Vector3(0, 2, -2), 1.0, Color.WHITE)
	G.hud.warm = true
	G.hud.pad.queue_redraw()
	for i in 5:
		await get_tree().process_frame
	G.hud.warm = false
	for r in all:
		r.queue_free()
	for t in marks:
		G.fx.tele_free(t)
	gl.queue_free()
	G.spells._spike_data.clear()
	G.spells._spikes.multimesh.visible_instance_count = 0
	G.now += 5.0
	G.fx.end_orbs()
	G.fx.begin_orbs()
	G.fx.end_orbs()


func start(fresh: bool) -> void:
	if fresh:
		var s: Dictionary = P.settings
		P.reset()
		P.settings = s
		P.news = Menus.NEWS
	P.started = true
	G.director.reset()
	G.spells.clear()
	if P.tutorial >= 3:
		P.fill_contracts()
	else:
		P.tutorial = 0
	respawn()
	P.save_game()
	if P.news < Menus.NEWS and not G.test_mode:
		G.hud.open("news")
	elif fresh:
		G.cinema.opening()


func respawn() -> void:
	var home := P.home
	cross(P.world)
	P.home = home
	G.player.rig.dress(P.outfit)
	G.player.resize()
	G.player.alive = true
	G.player.rig.rotation = Vector3.ZERO
	G.player.surge = 0.0
	G.player.surge_t = 0.0
	G.player.reborn_t = 0.0
	G.player.chain = 0
	G.player.beat_t = -1.0
	G.player.inv = 1.5
	G.player.position = Vector3(P.home.x, 0, P.home.z)
	G.player.position.y = G.world.ground(P.home.x, P.home.z)
	G.player.refill()
	_snap_cam()
	state = "play"
	G.hud.show_play()


## Loads another world. Does nothing if you are already there.
func cross(w: int) -> void:
	if G.world.wid == w:
		return
	G.director.leave_world()
	G.spells.clear()
	P.stow_map()
	P.world = w
	P.fetch_map()
	G.world.load_world(w)
	G.fx.new_ground()
	G.hud.new_map()
	P.home = P.START if w == 0 else G.world.hub + Vector3(0, 0, 4)


## The title always shows the home village, wherever the wizard last slept.
func show_home() -> void:
	var w := P.world
	var home := P.home
	cross(0)
	P.world = w
	P.home = home
	P.fetch_map()
	G.player.position = Vector3(P.START.x, G.world.ground(P.START.x, P.START.z), P.START.z)
	G.player.vel = Vector3.ZERO
	G.player.rig.dress(P.outfit)
	G.player.ground_me()


## Steps through a gate and arrives at that world's landing.
func travel(w: int) -> void:
	cross(w)
	warp(P.home)
	if P.first_time("world%d" % w):
		G.cinema.arrival(w)
	else:
		G.hud.banner(DB.WORLDS[w].name, DB.WORLDS[w].desc, DB.WORLDS[w].col)
	P.save_game()


func warp(to: Vector3) -> void:
	G.player.position = Vector3(to.x, G.world.ground(to.x, to.z), to.z)
	G.player.vel = Vector3.ZERO
	G.player.ground_me()
	G.player.inv = 1.0
	G.director.region = -1
	_snap_cam()
	Sfx.play("warp")
	G.hud.fade_flash()
	G.fx.burst(G.player.position + Vector3(0, 1, 0), Color("b9c4ff"), 24, 8.0, 0.6, 0.9)


func player_died() -> void:
	state = "dead"
	P.stats.deaths += 1
	G.director.on_death()
	Sfx.play("die")
	hitstop(0.35, 0.2)
	G.fx.burst(G.player.position + Vector3(0, 1, 0), Color("ff6b5e"), 24, 8.0, 0.6, 1.0)
	G.hud.died()
	P.save_game()


func hitstop(t: float, s := 0.05) -> void:
	_stop = maxf(_stop, t)
	_stop_scale = s


# ---------------------------------------------------------------- casting
func stroke_begin() -> void:
	stroke_beat = G.player.on_beat()
	if stroke_beat:
		Sfx.play("beat")


func stroke_cancel() -> void:
	stroke = PackedVector2Array()


func stroke_end() -> void:
	var pts := stroke
	stroke = PackedVector2Array()
	if state != "play" or not G.player.alive:
		return
	var r := Recognizer.read(pts, P.deck)
	if r.is_empty():
		if Recognizer.path_len(pts) > 60.0:
			Sfx.play("fizzle")
			G.hud.stroke_failed(pts)
		return
	cast_sigil(r, pts)


func cast_sigil(r: Dictionary, pts := PackedVector2Array()) -> void:
	var id: String = r.id
	cast_no += 1
	G.director.puzzle_cast(id)
	var used := G.director.try_unlock(id)
	used = G.director.tear_cast(id) or used
	var why := G.spells.ready_state(id)
	if why != "":
		if used:
			G.hud.sigil(r, pts, "Seal")
			return
		Sfx.play("fizzle", -4.0)
		G.hud.stroke_failed(pts, {"cd": "Not ready", "hush": "Silenced"}.get(why, "Not enough mana"), id)
		return
	P.stats.casts += 1
	var grade := Recognizer.grade(r.q)
	if grade == "Perfect":
		P.stats.perfects += 1
		P.progress("perfect", 1)
	var pl := G.player
	var res := stroke_beat and pl.beat_t >= 0.0 or pl.surge_t > 0.0
	stroke_beat = false
	if res:
		pl.add_chain()
	elif pl.beat_t >= 0.0 and id != "ember":
		pl.drop_chain()
	G.spells.cast(id, r.q, r.dir, res)
	if G.director.in_combat() or res:
		if id != "ember" or res or pl.beat_t < 0.0:
			pl.beat_t = 0.0
	G.hud.sigil(r, pts, grade)


# ---------------------------------------------------------------- loop
func _process(real: float) -> void:
	_pace()
	_measure(real)
	if state == "load" or G.player == null:
		return
	real = minf(real, 0.05)
	var target := 1.0
	if stroke.size() > 1 and G.director.in_combat():
		target = [0.45, 0.34, 0.25][P.boon("focus")]
	time_scale = move_toward(time_scale, target, real * 9.0)
	var dt := real * time_scale
	if _stop > 0.0:
		_stop -= real
		dt = real * _stop_scale
	var running := state in ["play", "dead"]
	if running:
		G.dt = dt
		G.now += dt
		P.stats.time += real
		G.player.update(dt)
		G.director.update(dt)
		G.spells.update(dt)
		_save_t += real
		if _save_t > 20.0:
			_save_t = 0.0
			if state == "play" and G.director.boss == null:
				P.save_game()
		if P.pending_levels > 0 and state == "play" and not G.director.in_combat():
			G.hud.open("level")
		elif state == "play" and P.arcana_wait <= 0.0 and P.arcana_due() and not G.director.in_combat() and not G.director.rift_on and G.director.event.is_empty() and not G.test_mode:
			G.hud.open("arcana")
	elif state == "cine":
		G.now += real * G.cinema.speed
		G.cinema.update(real)
	elif state == "title":
		G.now += dt
		G.player.rig.update(dt, 0.0)
		G.player.rig.rotation.y = 0.5
	RenderingServer.global_shader_parameter_set("fx_time", G.now)
	if state != "cine":
		_camera(real)
	G.world.update(G.cinema.focus if state == "cine" else (G.player.position if state != "title" else _cam_pos), real)
	G.hud.update(real)


func _snap_cam() -> void:
	_cam_pos = G.player.position


## Turns the camera toward something for a moment, without stopping the fight.
func glance(at: Vector3, time := 1.2) -> void:
	_gaze = at
	_gaze_t = time


func _camera(dt: float) -> void:
	if state == "title":
		var t := Time.get_ticks_msec() / 1000.0
		_cam_pos = G.player.position
		var look := G.player.position + Vector3(2.6, 1.7, 0)
		cam.position = G.player.position + Vector3(sin(t * 0.12) * 1.2 + 1.2, 2.4 + sin(t * 0.2) * 0.15, 7.2)
		cam.look_at(look)
		return
	var pl := G.player
	var focus := pl.position + Vector3(pl.vel.x, 0, pl.vel.z) * 0.14
	var want := 1.0
	if G.director.boss:
		focus = focus.lerp(G.director.boss.position, 0.28)
		want = 1.22
	elif G.director.rift_on:
		want = 1.12
	elif pl.riding or pl.fly_t > 0.0:
		want = 1.16
	if _gaze_t > 0.0:
		_gaze_t -= dt
		focus = focus.lerp(_gaze, 0.6)
		want = 0.82
	_cam_pos = _cam_pos.lerp(focus, 1.0 - exp(-dt * 7.0))
	_zoom = lerpf(_zoom, want, 1.0 - exp(-dt * 2.0))
	var off := Vector3(0, 12.6, 11.3) * _zoom
	var sh := G.fx.shake
	G.fx.shake = maxf(sh - dt * 2.4, 0.0)
	var jig := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * sh * sh * 0.45
	cam.position = _cam_pos + off + jig
	cam.look_at(_cam_pos + Vector3(0, 0.8, -0.8) + jig * 0.6)


# ---------------------------------------------------------------- quality
func apply_quality() -> void:
	var q: String = P.settings.quality
	var touch := DisplayServer.is_touchscreen_available()
	quality = {"low": 0, "medium": 1, "high": 3, "auto": 2}[q]
	var px := DisplayServer.window_get_size()
	# Phones report 3x density. Rendering all of it costs heat, not beauty.
	var cap := 1500.0 if touch else 2100.0
	_max_scale = clampf(cap / maxf(maxf(px.x, px.y), 1.0), 0.4, 1.0)
	if q == "low":
		_max_scale = minf(_max_scale, 0.55)
	_scale_3d = _max_scale
	_q_hold = 0.0
	_set_quality()


func _set_quality() -> void:
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = _scale_3d
	vp.msaa_3d = Viewport.MSAA_2X if quality >= 2 else Viewport.MSAA_DISABLED
	G.world.set_detail(quality)
	G.fx.density = [0.45, 0.7, 1.0, 1.0][quality]


## Saves battery: never faster than 60, and half that while nothing is being fought.
func _pace() -> void:
	var want := 30 if state in ["title", "menu"] else 60
	if Engine.max_fps == want:
		return
	Engine.max_fps = want
	_q_t = 0.0
	_q_frames = 0
	_q_late = 0
	_q_slow = 0


## Keeps the frame rate up by trading 3D pixels first, then shadows and grass. The interface stays sharp.
func _measure(real: float) -> void:
	_q_t += real
	_q_frames += 1
	if real > 0.0215:
		_q_late += 1
	if _q_t < 1.0:
		return
	fps = _q_frames / _q_t
	# One hitch is not a slow device. Most frames have to be late, three seconds running.
	_q_slow = _q_slow + 1 if _q_late > _q_frames * 0.4 else 0
	_q_late = 0
	_q_t = 0.0
	_q_frames = 0
	if Engine.max_fps < 60 or state == "load" or P.settings.quality != "auto" or G.test_mode:
		return
	_q_hold = maxf(_q_hold - 1.0, 0.0)
	if _q_slow >= 3 and _q_hold <= 0.0:
		_q_hold = 3.0
		_q_slow = 0
		if _scale_3d > _max_scale * 0.72:
			_scale_3d = maxf(_scale_3d * 0.85, _max_scale * 0.7)
		elif quality > 0:
			quality -= 1
		elif _scale_3d > 0.34:
			_scale_3d *= 0.85
		_set_quality()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if state in ["play", "menu"]:
			P.save_game()
