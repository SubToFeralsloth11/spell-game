class_name Cinema
extends Node3D
## Cutscenes. Each one is a list of camera shots and timed beats; the game stands still while it runs, and a tap skips it.
## Shots keep to the south side of things where they can, because that is the side the ground is drawn for.

## How each ruler arrives, and how it goes.
const COMES := {"bramblemaw": "rise", "mother_mire": "rise", "rimewyrm": "worm", "colossus": "rise", "hollow_king": "fade", "unspoken": "fade", "roc_queen": "drop", "thunderlord": "drop",
	"glass_empress": "fade", "cinderjaw": "rise", "engine_nine": "drop", "vharax": "drop", "fold_wyrm": "worm", "archivist": "fade", "author": "fade"}
const GOES := {"bramblemaw": "burst", "mother_mire": "burst", "rimewyrm": "worm", "colossus": "crumble", "hollow_king": "fade", "unspoken": "burst", "roc_queen": "crash", "thunderlord": "crumble",
	"glass_empress": "crumble", "cinderjaw": "burst", "engine_nine": "crumble", "vharax": "crash", "fold_wyrm": "worm", "archivist": "fade", "author": "fade"}
const LAST_WORDS := {"bramblemaw": "The garden stops biting.", "mother_mire": "The water lies still.", "rimewyrm": "The long winter lets go.", "colossus": "Noon passes, at last.", "hollow_king": "The crown was always empty.",
	"unspoken": "The word is silent.", "roc_queen": "The wind is nobody's now.", "thunderlord": "The storm forgets its name.", "glass_empress": "She breaks, and it is beautiful.", "cinderjaw": "Three mouths, all quiet.",
	"engine_nine": "End of the line.", "vharax": "The mountain comes down.", "fold_wyrm": "It was only ever paper.", "archivist": "One book closes.", "author": "The pen drops."}

var on := false
var live := false              # tests set this to really play scenes
var t := 0.0
var dur := 0.0
var speed := 1.0               # of everything but the clock
var focus := Vector3.ZERO      # where the land is drawn around
var bars := 0.0
var white := 0.0
var black := 0.0
var title := ""
var sub := ""
var title_col := Color.WHITE
var title_t := 0.0
var caption := ""
var cap_t := 0.0
var _o := {}
var _beat := 0
var _props: Array = []


## o: dur, shots [{at, cam: func(k) -> [eye, look, fov]}], beats [[time, func]], tick: func(dt), end: func(), after: func().
## `end` always runs, skipped or not, and leaves the game exactly as it should be.
func play(o: Dictionary) -> void:
	if on:
		_finish()
	_o = o
	_o.beats = o.get("beats", [])
	_beat = 0
	t = 0.0
	dur = o.dur
	speed = 1.0
	title = ""
	caption = ""
	white = 0.0
	black = o.get("black", 0.0)
	on = true
	if not P.settings.cutscenes or G.main.state == "dead" or G.test_mode and not live:
		if G.test_mode:
			for b in _o.beats:
				b[1].call()
		_finish()
		return
	G.hud._release_all()
	G.hud.menus.close_all()
	G.fx.numbers.clear()
	G.fx.begin_orbs()
	G.fx.end_orbs()
	G.main.state = "cine"
	update(0.0)


func skip() -> void:
	if on and t > 0.5:
		_finish()


func _finish() -> void:
	on = false
	speed = 1.0
	if _o.has("end"):
		_o.end.call()
	for p in _props:
		if is_instance_valid(p):
			p.queue_free()
	_props.clear()
	G.main.cam.fov = 46.0
	if G.main.state == "cine":
		G.main.state = "play"
		G.main._snap_cam()
		G.player.inv = maxf(G.player.inv, 1.0)
	var f: Callable = _o.get("after", Callable())
	_o = {}
	if f.is_valid():
		f.call()


func update(real: float) -> void:
	t += real
	title_t += real
	cap_t += real
	bars = move_toward(bars, 1.0, real * 4.0)
	white = move_toward(white, 0.0, real * 1.8)
	black = move_toward(black, 1.0 if t > dur - 0.3 and not _o.get("cut", false) else 0.0, real * 3.0)
	while _beat < _o.beats.size() and t >= _o.beats[_beat][0]:
		var f: Callable = _o.beats[_beat][1]
		_beat += 1
		f.call()
	var dt := real * speed
	if _o.has("tick"):
		_o.tick.call(dt)
	G.director.remains.update(dt)
	_look(real)
	if t >= dur:
		_finish()


func _look(real: float) -> void:
	var shots: Array = _o.shots
	var i := shots.size() - 1
	while i > 0 and t < shots[i].at:
		i -= 1
	var till: float = shots[i + 1].at if i + 1 < shots.size() else dur
	var k := smoothstep(0.0, 1.0, clampf((t - shots[i].at) / (till - shots[i].at), 0.0, 1.0))
	var c: Array = shots[i].cam.call(k)
	var eye: Vector3 = c[0]
	eye.y = maxf(eye.y, G.world.ground(eye.x, eye.z) + 0.45)
	focus = shots[i].get("focus", Callable()).call(k) if shots[i].has("focus") else c[1]
	focus.y = maxf(G.world.ground(focus.x, focus.z), 0.0)
	var sh := G.fx.shake
	G.fx.shake = maxf(sh - real * 1.6, 0.0)
	var jig := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * sh * sh * 0.35
	G.main.cam.fov = c[2]
	G.main.cam.position = eye + jig
	G.main.cam.look_at(c[1] + jig * 0.5)


func _name(big: String, small := "", col := Color.WHITE) -> void:
	title = big
	sub = small
	title_col = col
	title_t = 0.0


func _say(line: String) -> void:
	caption = line
	cap_t = 0.0


func _on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, G.world.ground(p.x, p.z), p.z)


## Puts the wizard on a mark, facing a direction.
func _stand(p: Vector3, face: Vector3) -> void:
	var pl := G.player
	pl.ground_me()
	pl.position = _on_ground(G.world.slide(p, p, 0.45))
	pl.vel = Vector3.ZERO
	pl.face = face
	pl.rig.rotation.y = atan2(face.x, face.z)
	pl.riding = false
	pl.broom.visible = false


func _pose(what: String, long: float) -> void:
	G.player.rig.play(what)
	G.player.rig.act_dur = long


func _prop(n: Node3D) -> Node3D:
	add_child(n)
	_props.append(n)
	return n


## Rising sparks around a point.
func _motes(p: Vector3, r: float, col: Color, up := 3.0) -> void:
	var a := randf() * TAU
	G.fx.p(Fx.GLOW if randf() < 0.6 else Fx.STAR, p + Vector3(cos(a), 0.05, sin(a)) * r * sqrt(randf()), Vector3(0, up * randf_range(0.5, 1.2), 0), randf_range(0.25, 0.6), 0.0, 1.3, col)


# ---------------------------------------------------------------- rulers arrive
func boss_intro(b: Boss, full: bool) -> void:
	var c := b.position
	var h: float = b.height
	var col: Color = b.def.col
	var far := maxf(8.5, b.radius * 2.0 + 5.0)
	var me := c + Vector3(0, 0, far)
	var how: String = COMES[b.bid] if full else ""
	var face_y := h * (0.42 if b.def.has("worm") else 0.68)
	_stand(me, Vector3(0, 0, -1))
	b.face = Vector3(0, 0, 1)
	b.rig.rotation.y = 0.0
	var roar := func():
		b.rig.attack = 1.0
		Sfx.play("roar", 3.0, 0.8)
		G.fx.add_shake(1.0)
		for i in 3:
			G.fx.ring(c + Vector3(0, face_y, 0.5), col, 0.5, 7.0 + i * 4.0, 0.6 + i * 0.15)
		G.fx.burst(c + Vector3(0, 0.3, 0), Color(0.85, 0.8, 0.75, 0.5), 24, 13.0, 1.6, 0.9, Fx.SMOKE, -1.0, 0.0)
	var close := func(k: float) -> Array:
		return [c + Vector3(lerpf(2.2, 1.0, k), h * 0.30, lerpf(h * 1.5 + 4.5, h * 1.25 + 3.4, k)), c + Vector3(0, face_y, 0), lerpf(44.0, 40.0, k)]
	var end := func():
		b.rig.position = Vector3.ZERO
		b.rig.rotation = Vector3.ZERO
		b.rig.windup = 0.0
		b.rig.set_fade(0.0)
		b.position = _on_ground(c)
		b.cd = 1.2
		if b.def.has("worm"):
			b.trail.clear()
			for j in 50:
				b.trail.append(_on_ground(c + Vector3(-j * 0.32, 0, -0.012 * j * j)))
	if not full:
		play({"dur": 2.0, "end": end, "cut": true, "shots": [{"at": 0.0, "cam": close}],
			"beats": [[0.1, func(): _name(b.def.name, b.def.title, col)], [0.45, roar]],
			"tick": func(dt: float):
				b.rig.windup = clampf(t / 0.45, 0.0, 1.0) if t < 0.45 else 0.0
				_act_boss(b, dt)
				G.player.rig.update(dt, 0.0)})
		return
	var landed := [false]
	var tick := func(dt: float):
		var k := clampf((t - 1.3) / 1.5, 0.0, 1.0)
		match how:
			"rise":
				b.rig.position.y = -h * 1.15 * (1.0 - smoothstep(0.0, 1.0, k))
				if k < 1.0:
					G.fx.add_shake(0.35)
					for i in 2:
						var a := randf() * TAU
						G.fx.p(Fx.SHARD, c + Vector3(cos(a), 0.1, sin(a)) * b.radius * 1.2, Vector3(cos(a) * 3.0, randf_range(4, 9), sin(a) * 3.0), 0.7, 0.2, 0.9, Color("7a6248"), 18.0, 0.0, 0.0)
						G.fx.p(Fx.SMOKE, c + Vector3(cos(a), 0.1, sin(a)) * b.radius * 1.3, Vector3(cos(a), 1.2, sin(a)), 1.0, 3.0, 1.0, Color(0.6, 0.52, 0.42, 0.5), 0.0, 0.6, 0.0)
			"drop":
				b.rig.position.y = 30.0 * (1.0 - k) * (1.0 - k)
				if k < 1.0:
					G.fx.p(Fx.SMOKE, c + Vector3(0, b.rig.position.y + h * 0.5, 0), Vector3(0, 2, 0), b.radius, b.radius * 2.5, 0.7, Color(col.darkened(0.5), 0.5), 0.0, 0.0, 0.0)
				elif not landed[0]:
					landed[0] = true
					G.fx.explosion(c, col, 6.0)
					G.fx.add_shake(1.0)
					Sfx.play("boom", 2.0, 0.8)
			"fade":
				b.rig.set_fade(1.0 - k)
				b.rig.position.y = 2.0 * (1.0 - k)
				if k < 1.0:
					for i in 3:
						var a := randf() * TAU
						var o := Vector3(cos(a), randf_range(-0.2, 0.6), sin(a)) * 6.0
						G.fx.p(Fx.STREAK, c + Vector3(0, h * 0.5, 0) + o, -o * 1.7 + Vector3(-sin(a), 0, cos(a)) * 4.0, 0.3, 0.03, 0.55, col, 0.0, 0.0, 1.0, 6.0)
			"worm":
				_worm_path(b, c, k)
		b.rig.windup = clampf((t - 3.2) / 0.5, 0.0, 1.0) if t < 3.7 else 0.0
		if how != "worm" or k >= 1.0:
			_act_boss(b, dt)
		G.player.rig.update(dt, 0.0)
	tick.call(0.0)
	play({"dur": 6.0, "end": end, "tick": tick, "shots": [
		{"at": 0.0, "cam": func(k: float): return [me + Vector3(lerpf(1.7, 1.1, k), lerpf(1.7, 1.3, k), lerpf(3.8, 2.9, k)), c + Vector3(0, h * 0.35, 0), 46.0]},
		{"at": 1.6, "cam": func(k: float): return [c + Vector3(lerpf(-6.5, -3.5, k), lerpf(1.0, 1.6, k), lerpf(h + 6.0, h + 4.5, k)), c + Vector3(0, h * lerpf(0.35, 0.55, k), 0), 50.0]},
		{"at": 3.3, "cam": close}],
		"beats": [
			[0.3, func():
				Sfx.play("roar", -8.0, 0.6)
				G.fx.add_shake(0.5)
				_pose("cross", 1.2)],
			[1.3, func(): Sfx.play("quake", -2.0, 0.8)],
			[3.7, func():
				roar.call()
				_name(b.def.name, b.def.title, col)]]})


## Out of the ground, over the wizard's head, and down onto its mark, with the body following the head.
func _worm_path(b: Boss, c: Vector3, k: float) -> void:
	var at := func(u: float) -> Vector3:
		return c + Vector3(-15.0 * (1.0 - u), sin(clampf(u, -0.3, 1.0) * PI) * 6.5 - 3.5 * (1.0 - u), -2.5 * (1.0 - u))
	b.position = at.call(k)
	var d: Vector3 = at.call(k + 0.02) - at.call(k - 0.02)
	b.rig.rotation = Vector3(-atan2(d.y, Vector2(d.x, d.z).length()), atan2(d.x, d.z), 0) if k < 1.0 else Vector3.ZERO
	for i in b.segs.size():
		var s: Rig = b.segs[i]
		var u := k - 0.062 * (i + 1)
		s.position = at.call(u)
		var e: Vector3 = at.call(u + 0.02) - at.call(u - 0.02)
		s.rotation = Vector3(-atan2(e.y, Vector2(e.x, e.z).length()), atan2(e.x, e.z), 0)
	if k < 0.9:
		G.fx.p(Fx.SHARD, _on_ground(c + Vector3(-13, 0, -2)), Vector3(randf_range(-4, 4), randf_range(5, 11), randf_range(-4, 4)), 0.8, 0.2, 0.9, b.def.col, 18.0, 0.0, 0.2)
		G.fx.add_shake(0.3)
	elif k >= 1.0:
		b.trail.clear()
		for j in 50:
			b.trail.append(_on_ground(c + Vector3(-j * 0.32, 0, -0.012 * j * j)))


func _act_boss(b: Boss, dt: float) -> void:
	b.rig.animate(b.def.anim, dt, 0.0)
	if b.def.has("worm"):
		b._worm(dt)
		for s: Rig in b.segs:
			s.rotation.x = lerp_angle(s.rotation.x, 0.0, minf(dt * 8.0, 1.0))


# ---------------------------------------------------------------- and leave
## The last blow, the fall, and the wizard walking away from it. Frees the ruler when it is done.
func boss_down(b: Boss, full: bool, after: Callable) -> void:
	var c := _on_ground(b.position)
	var h: float = b.height
	var col: Color = b.def.col
	var how: String = GOES[b.bid]
	var sc := 1.0 if full else 0.62
	var boom := 3.5 * sc
	var me := c + Vector3(0, 0, b.radius + 5.5)
	var rig := b.rig
	var keys := rig.parts.keys()
	keys.erase("body")
	keys.shuffle()
	var st := {"torn": 0, "gone": false, "popped": 0, "crack": 0.0}
	_stand(me, Vector3(0, 0, -1))
	b.position = c
	b.hidden = false
	rig.set_fade(0.0)
	rig.set_tint(Color.WHITE)
	rig.windup = 0.0
	rig.rotation = Vector3.ZERO
	var tick := func(dt: float):
		G.player.rig.update(dt, 3.0 if t > boom + 0.1 and t < boom + 1.1 and full else 0.0)
		if t > boom and full and t < boom + 1.1:
			G.player.position = _on_ground(G.player.position + Vector3(0, 0, 1.6 * dt))
		if t > boom:
			for i in 2:
				_motes(c, 5.0, col.lightened(0.3), 4.5)
		if st.gone:
			return
		_act_boss(b, dt)
		if t < 1.0 * sc:
			rig.pose.rotation.x -= 0.22
			return
		# light breaking out through the skin
		st.crack -= dt
		if st.crack <= 0.0:
			st.crack = lerpf(0.24, 0.07, clampf(t / boom, 0.0, 1.0))
			var d := Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-0.2, 1)).normalized()
			var p := c + Vector3(0, rig.position.y + h * 0.5, 0) + d * b.radius * 0.7
			G.fx.beam(p, p + d * randf_range(4.0, 9.0), col.lightened(0.5), 0.7, 0.35)
			G.fx.impact(p, col, 1.6)
			G.fx.add_shake(0.3)
			Sfx.play("hit", -4.0, randf_range(0.6, 0.9))
			rig.hit_flash(Color.WHITE, 0.9)
		var k := clampf((t - 1.3 * sc) / (boom - 1.3 * sc), 0.0, 1.0)
		rig.position.x = sin(t * 60.0) * 0.08
		match how:
			"burst":
				rig.scale = Vector3.ONE * b.def.s * (1.0 + 0.32 * k * k + sin(t * 24.0) * 0.05 * k)
			"crumble":
				rig.position.y = -h * 0.12 * k
				rig.rotation.x = 0.16 * k
				while st.torn < keys.size() - 1 and k > (st.torn + 1.0) / keys.size():
					G.director.remains.throw(rig, keys[st.torn], c + Vector3(0, h * 0.5, 0), 6.0, 2.6)
					G.fx.burst(c + Vector3(0, h * 0.5, 0), col.darkened(0.3), 14, 8.0, 0.6, 0.7, Fx.SHARD, 14.0, 0.0)
					Sfx.play("stone", -2.0, 0.8)
					st.torn += 1
			"fade":
				rig.position.y = 2.6 * smoothstep(0.0, 1.0, k)
				rig.rotation.y = k * k * TAU
				rig.set_fade(k * 0.85)
				for i in 2:
					_motes(c + Vector3(0, rig.position.y + h * randf() * 0.8, 0), b.radius, col, 6.0)
			"crash":
				var up := 9.0 * sin(clampf(k / 0.62, 0.0, 1.0) * PI * 0.5)
				rig.position.y = up if k < 0.62 else 9.0 * (1.0 - pow((k - 0.62) / 0.38, 2.0))
				rig.rotation.z = k * 2.4
				G.fx.p(Fx.SMOKE, c + Vector3(0, rig.position.y + 1.5, 0), Vector3(0, 1, 0), 1.6, 3.4, 0.9, Color(0.15, 0.1, 0.12, 0.6), 0.0, 0.0, 0.0)
				G.fx.p(Fx.GLOW, c + Vector3(randf_range(-1, 1), rig.position.y + 1.5, 0), Vector3(0, 3, 0), 1.6, 0.2, 0.5, col)
			"worm":
				rig.position.y = 2.2 * smoothstep(0.0, 0.3, k)
				rig.rotation.x = -0.55 * smoothstep(0.0, 0.3, k)
				var n := b.segs.size()
				while st.popped < n and k > (st.popped + 1.0) / (n + 1.0):
					var s: Rig = b.segs[n - 1 - st.popped]
					G.fx.explosion(s.position + Vector3(0, 0.8, 0), col, 2.6)
					Sfx.play("boom", -8.0, 1.3)
					s.visible = false
					st.popped += 1
	var blast := func():
		st.gone = true
		white = 1.0
		speed = 0.45
		G.fx.add_shake(1.0)
		Sfx.play("boom", 4.0, 0.6)
		Sfx.play("die", 0.0, 0.8)
		var mid := c + Vector3(0, h * 0.45, 0)
		G.fx.explosion(mid, col, 11.0)
		G.fx.explosion(mid, Color.WHITE, 6.0)
		for i in 4:
			G.fx.ring(c + Vector3(0, 0.5 + i * 0.4, 0), [Color.WHITE, col, col.lightened(0.4), Color("ffd98a")][i], 1.0, 12.0 + i * 6.0, 0.8 + i * 0.25)
		G.fx.burst(mid, col.lightened(0.3), 60, 26.0, 0.7, 1.2, Fx.STREAK, 8.0)
		if how == "fade" or b.def.has("worm"):
			rig.visible = false
		else:
			G.director.remains.shatter(rig, c, 11.0, 1.7, false)
	var shots := [
		{"at": 0.0, "cam": func(k: float): return [c + Vector3(lerpf(5.0, 4.2, k), 1.5, h + lerpf(6.0, 4.6, k)), c + Vector3(0, h * 0.5, 0), lerpf(42.0, 36.0, k)]},
		{"at": 1.1 * sc, "cam": func(k: float):
			var a := lerpf(0.75, -0.5, k)
			var r := h * 1.15 + 6.5
			return [c + Vector3(sin(a) * r, lerpf(1.4, h * 0.6, k), cos(a) * r), c + Vector3(0, h * 0.5 + rig_y(rig) * 0.7, 0), 48.0]}]
	var beats := [
		[0.0, func():
			white = 0.8
			speed = 0.2
			G.fx.add_shake(0.8)
			_pose("strike", 0.25)
			G.fx.impact(c + Vector3(0, h * 0.5, b.radius), Color.WHITE, 3.0)
			Sfx.play("crit", 4.0, 0.6)],
		[0.9 * sc, func(): speed = 1.0],
		[boom, blast]]
	if full:
		shots.append({"at": boom + 0.35, "cam": func(k: float):
			var w := G.player.position
			return [w + Vector3(lerpf(-1.6, 0.9, k), lerpf(0.7, 1.25, k), lerpf(5.6, 4.9, k)), w + Vector3(0, 1.75, 0), 44.0]})
		beats.append([boom + 0.3, func():
			speed = 0.8
			_stand(c + Vector3(0, 0, b.radius + 5.0), Vector3(0, 0, 1))
			_name(b.def.name, LAST_WORDS[b.bid], col)])
		beats.append([boom + 1.3, func():
			speed = 1.0
			_pose("raise", 2.2)
			Sfx.play("learn", 0.0, 0.9)
			G.fx.ring(G.player.position + Vector3(0, 0.4, 0), DB.STAVES[P.staff].col, 0.5, 6.0, 0.8)
			G.fx.p(Fx.STAR, G.player.position + Vector3(0.3, 2.9, 0), Vector3.ZERO, 0.5, 3.5, 1.2, DB.STAVES[P.staff].col)])
	play({"dur": boom + (3.7 if full else 0.75), "shots": shots, "beats": beats, "tick": tick, "after": after, "cut": not full,
		"end": func():
			b.free_parts()
			b.queue_free()
			if is_instance_valid(rig) and rig.get_parent() == b:
				rig.visible = false})


func rig_y(rig) -> float:
	return rig.position.y if is_instance_valid(rig) else 0.0


# ---------------------------------------------------------------- a new staff
func new_staff(id: String, after: Callable) -> void:
	var d: Dictionary = DB.STAVES[id]
	var q := G.world.poi("smith")
	if q.is_empty():
		after.call()
		return
	var s := _on_ground(Vector3(q.x, 0, q.z))
	var anvil := s + Vector3(1.5, 0, 0.7)
	var smith: Rig = null
	if G.director._poi_nodes.has(q.id):
		smith = G.director._poi_nodes[q.id].get_node("rig")
	var me := anvil + Vector3(1.9, 0, 1.0)
	_stand(me, Vector3(-0.8, 0, 0.6))
	var hero := G.player.rig
	hero.staff.visible = false
	var m := MeshInstance3D.new()
	m.mesh = ModelLib.mesh("staff_" + id)
	m.material_override = G.spells._spikes.material_override
	m.visible = false
	_prop(m)
	var top := anvil + Vector3(0, 1.05, 0)
	var strike := func():
		if smith:
			smith.attack = 1.0
		Sfx.play("parry", 2.0, 0.7)
		G.fx.add_shake(0.35)
		G.fx.impact(top, Color("ffb43a"), 1.2)
		G.fx.burst(top, Color("ffd98a"), 22, 9.0, 0.22, 0.6, Fx.STREAK, 14.0)
	play({"dur": 7.0,
		"shots": [
			{"at": 0.0, "cam": func(k: float): return [anvil + Vector3(lerpf(1.3, 0.5, k), lerpf(1.7, 1.4, k), lerpf(3.4, 2.5, k)), top + Vector3(-0.35, 0.15, 0), 44.0]},
			{"at": 2.0, "cam": func(k: float): return [anvil + Vector3(lerpf(0.9, -0.7, k), lerpf(1.4, 2.4, k), lerpf(4.6, 3.9, k)), m.position + Vector3(0, 0.45, 0), 42.0]},
			{"at": 4.5, "cam": func(k: float): return [me + Vector3(lerpf(-1.6, 0.9, k), lerpf(0.7, 1.2, k), lerpf(5.6, 4.9, k)), me + Vector3(0, 1.85, 0), 46.0]}],
		"beats": [[0.4, strike], [0.95, strike], [1.5, strike],
			[2.0, func():
				white = 0.7
				m.visible = true
				Sfx.play("learn", 0.0, 0.8)
				G.fx.explosion(top, d.col, 3.5)],
			[2.7, func(): _name(d.name, d.desc, d.col)],
			[4.5, func():
				white = 0.5
				m.visible = false
				hero.staff.visible = true
				G.player.hold_staff()
				G.player.face = Vector3(0, 0, 1)
				hero.rotation.y = 0.0
				_pose("raise", 2.3)
				Sfx.play("level", 0.0, 0.8)
				G.fx.add_shake(0.5)
				for i in 3:
					G.fx.ring(me + Vector3(0, 0.4, 0), d.col.lightened(0.2 * i), 0.5, 4.0 + i * 3.0, 0.6 + i * 0.2)
				G.fx.burst(me + Vector3(0, 1.0, 0), d.col, 40, 12.0, 0.5, 0.9, Fx.STAR)]],
		"tick": func(dt: float):
			if smith:
				smith.rotation.y = 1.1
				var to_hit := fmod(t - 0.4 + 0.55, 0.55) / 0.55
				smith.windup = to_hit if t < 1.5 else 0.0
				smith.animate("biped", dt, 0.0)
			var k := smoothstep(2.0, 3.6, t)
			m.position = top + Vector3(0, lerpf(0.1, 1.25, k) + sin(t * 2.0) * 0.05, 0)
			m.rotation = Vector3(0, t * 3.2, lerpf(1.5, 0.12, k))
			if t < 2.0:
				G.fx.p(Fx.GLOW, top, Vector3(0, 0.6, 0), 0.7, 0.2, 0.3, Color("ff8a3d"))
			elif t < 4.5:
				var a := t * 7.0
				G.fx.p(Fx.GLOW, m.position + Vector3(cos(a) * 0.7, sin(t * 3.0) * 0.8, sin(a) * 0.7), Vector3.ZERO, 0.5, 0.0, 0.7, d.col)
				_motes(anvil, 1.6, d.col, 2.5)
			else:
				_motes(me, 1.8, d.col, 4.0)
			hero.update(dt, 0.0),
		"end": func():
			hero.staff.visible = true
			G.player.hold_staff()
			if smith:
				smith.rotation.y = 0.0
				smith.windup = 0.0,
		"after": after})


# ---------------------------------------------------------------- a new spell, outfit or friend
func new_spell(id: String) -> void:
	var s: Dictionary = DB.SPELLS[id]
	var grand := id in DB.GRAND
	var me := G.player.position
	_stand(me, Vector3(0, 0, 1))
	me = G.player.position
	var g := G.director._glyph(self, id, me + Vector3(0, 3.4, -1.2), 1.0, s.color.lightened(0.2))
	_props.append(g)
	var long := 4.6 if grand else 2.9
	var beats := [
		[0.1, func(): _pose("raise", long * 0.75)],
		[0.5, func():
			white = 0.35
			Sfx.play("learn", 0.0, 0.9)
			_name(s.name, "Grand spell" if grand else s.draw, s.color)
			G.fx.ring(me + Vector3(0, 0.3, 0), s.color, 0.5, 5.0, 0.7)
			G.fx.burst(me + Vector3(0, 3.0, -1.0), s.color, 30, 9.0, 0.4, 0.8, Fx.STAR)]]
	if grand:
		beats.append([2.3, func():
			white = 0.6
			G.fx.add_shake(0.8)
			Sfx.play("boom", -2.0, 0.9)
			for i in 4:
				G.fx.ring(me + Vector3(0, 0.4, 0), s.color.lightened(0.15 * i), 0.5, 6.0 + i * 5.0, 0.7 + i * 0.2)
			for i in 6:
				var o := Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0)) * 5.0
				G.fx.beam(me + o + Vector3(0, 14, 0), me + o, s.color, 1.2, 0.7)])
	play({"dur": long, "beats": beats,
		"shots": [{"at": 0.0, "cam": func(k: float):
			var a := lerpf(-0.6, 0.45, k)
			var r := lerpf(5.2, 6.4 if not grand else 8.0, k)
			return [me + Vector3(sin(a) * r, lerpf(0.8, 1.2, k), cos(a) * r), me + Vector3(0, lerpf(1.4, 2.5, k), 0), 48.0]}],
		"tick": func(dt: float):
			var k := smoothstep(0.3, 0.9, t)
			g.scale = Vector3.ONE * maxf(k, 0.01) * (2.0 if not grand else 2.0 + 1.6 * smoothstep(2.1, 2.5, t))
			g.position.y = me.y + 3.6 + sin(t * 2.0) * 0.08 + (0.9 if grand else 0.0) * smoothstep(2.1, 2.5, t)
			_motes(me, 2.4, s.color, 4.0)
			G.player.rig.update(dt, 0.0)})


func new_outfit(id: String, after: Callable) -> void:
	var d: Dictionary = DB.OUTFITS[id]
	var me := G.player.position
	_stand(me, Vector3(0, 0, 1))
	me = G.player.position
	play({"dur": 3.0, "after": after,
		"beats": [[0.0, func(): _pose("spin", 1.0)],
			[0.55, func():
				white = 0.6
				G.player.rig.dress(id)
				G.player.hold_staff()
				G.fx.burst(me + Vector3(0, 1, 0), d.col, 36, 9.0, 0.45, 0.8, Fx.STAR)
				G.fx.ring(me + Vector3(0, 0.4, 0), d.col, 0.5, 4.0, 0.6)
				Sfx.play("learn", -2.0, 1.2)
				_name(d.name, d.desc, d.col)],
			[1.3, func(): _pose("cross", 1.4)]],
		"shots": [{"at": 0.0, "cam": func(k: float): return [me + Vector3(lerpf(-1.2, 0.8, k), lerpf(0.7, 1.2, k), lerpf(4.2, 3.5, k)), me + Vector3(0, 1.35, 0), 46.0]}],
		"tick": func(dt: float):
			_motes(me, 1.5, d.col, 3.0)
			G.player.rig.update(dt, 0.0),
		"end": func(): G.player.rig.dress(id)})


func hatch(at: Vector3, id: String, after: Callable) -> void:
	var d: Dictionary = DB.PETS[id]
	at = _on_ground(at)
	_stand(at + Vector3(1.7, 0, 0.7), Vector3(-0.9, 0, 0.45))
	var egg := MeshInstance3D.new()
	egg.mesh = ModelLib.mesh("nest")
	egg.material_override = G.spells._spikes.material_override
	_prop(egg)
	egg.position = at
	var pet := _prop(Rig.make(id)) as Rig
	pet.position = at
	pet.visible = false
	play({"dur": 4.2, "after": after,
		"beats": [[0.5, func(): Sfx.play("ward_tap", 0.0, 1.4)], [0.95, func(): Sfx.play("ward_tap", 0.0, 1.6)], [1.35, func(): Sfx.play("ward_tap", 2.0, 1.8)],
			[1.7, func():
				white = 0.7
				egg.visible = false
				pet.visible = true
				Sfx.play("crit", -2.0, 1.6)
				Sfx.play("learn", -2.0, 1.4)
				G.fx.explosion(at + Vector3(0, 0.6, 0), d.col, 3.0)
				G.fx.burst(at + Vector3(0, 0.7, 0), Color("fff6dc"), 26, 8.0, 0.4, 0.9, Fx.SHARD, 14.0, 0.2)
				_name(d.name, d.desc, d.col)]],
		"shots": [{"at": 0.0, "cam": func(k: float): return [at + Vector3(lerpf(-0.8, -0.3, k), lerpf(1.3, 0.9, k), lerpf(3.2, 2.3, k)), at + Vector3(0, 0.6, 0), 42.0]},
			{"at": 1.7, "cam": func(k: float): return [at + Vector3(lerpf(-1.4, 0.3, k), 1.0, lerpf(4.4, 4.0, k)), at + Vector3(0.4, 1.1, 0), 44.0]}],
		"tick": func(dt: float):
			var k := clampf(t / 1.7, 0.0, 1.0)
			egg.rotation.z = sin(t * 38.0) * 0.10 * k * float(fmod(t, 0.45) < 0.22)
			var b := smoothstep(1.7, 2.1, t)
			pet.scale = Vector3.ONE * maxf(b * (1.0 + 0.35 * sin(b * PI)), 0.01) * 1.5
			pet.position.y = at.y + absf(sin((t - 1.7) * 5.0)) * 0.35 * (1.0 - smoothstep(1.7, 3.6, t))
			pet.animate(d.anim, dt, 1.0)
			_motes(at, 1.4, d.col, 2.0)
			G.player.rig.update(dt, 0.0)})


# ---------------------------------------------------------------- the big ones
## Flies in over a land the first time you see it.
func arrival(w: int) -> void:
	var d: Dictionary = DB.WORLDS[w]
	var home := G.world.hub
	var b := {}
	var bd := 1e9
	for q: Dictionary in G.world.pois:
		var r := Vector2(q.x - home.x, q.z - home.z).length()
		if q.kind == "boss" and r < bd:
			bd = r
			b = q
	var from := home + G.dir_to(home, Vector3(b.x, 0, b.z)) * minf(bd, 150.0)
	_stand(home + Vector3(0, 0, 4), Vector3(0, 0, 1))
	var way := func(k: float) -> Vector3: return _on_ground(from.lerp(home, k))
	play({"dur": 7.0, "black": 1.0,
		"beats": [[1.2, func():
				_name(d.name, d.desc, d.col)
				Sfx.play("level", 0.0, 0.7)],
			[5.4, func(): _pose("cross", 1.4)]],
		"shots": [{"at": 0.0, "cam": func(k: float):
				var p: Vector3 = way.call(k)
				p.y = maxf(p.y, 0.0)
				return [p + Vector3(lerpf(9.0, 0.0, k), lerpf(17.0, 9.0, k), lerpf(20.0, 14.0, k)), p + Vector3(0, 1.0, -4.0), 56.0]},
			{"at": 4.8, "cam": func(k: float):
				var p := G.player.position
				return [p + Vector3(lerpf(1.4, 0.4, k), lerpf(0.8, 1.3, k), lerpf(4.8, 4.0, k)), p + Vector3(0, 1.4, 0), 46.0]}],
		"tick": func(dt: float): G.player.rig.update(dt, 0.0)})


## How it all began. Plays once, for a new wizard.
func opening() -> void:
	var a := G.world.poi("arena")
	var q := G.world.poi("boss", "colossus")
	var eye := _on_ground(Vector3(a.x, 0, a.z))
	var sun := _on_ground(Vector3(q.x, 0, q.z))
	var word := _prop(Rig.make("unspoken")) as Rig
	word.position = eye
	var ruler := _prop(Rig.make("colossus")) as Rig
	ruler.position = sun
	var home := G.player.position
	G.player.face = Vector3(0, 0, 1)
	G.player.rig.rotation.y = 0.0
	G.world._wind = 0.0
	play({"dur": 14.0, "black": 1.0,
		"beats": [
			[0.6, func():
				_say("One word was spoken that was never meant to be.")
				Sfx.play("void", 0.0, 0.7)],
			[3.6, func():
				black = 1.0
				G.world._wind = 0.0
				_say("It woke the rulers, and they locked the island's magic away.")
				Sfx.play("roar", -2.0, 0.7)
				ruler.windup = 1.0],
			[5.2, func():
				ruler.windup = 0.0
				ruler.attack = 1.0
				G.fx.add_shake(1.0)
				Sfx.play("boom", 0.0, 0.7)
				G.fx.explosion(sun + Vector3(0, 0, 3), Color("ffb347"), 6.0)],
			[7.0, func():
				black = 1.0
				G.world._wind = 0.0
				_say("Nobody is left to stop them.")],
			[9.4, func(): _say("Nobody but you. You have a stick.")],
			[10.6, func():
				_pose("raise", 2.4)
				Sfx.play("learn", 0.0, 0.9)
				G.fx.burst(home + Vector3(0.3, 2.9, 0), Color("ffd166"), 30, 8.0, 0.4, 0.9, Fx.STAR)],
			[11.2, func(): _name("Sigilwild", "Draw the sigil. Keep the beat.", Color("ffd98a"))]],
		"shots": [
			{"at": 0.0, "cam": func(k: float): return [eye + Vector3(lerpf(4.0, 0.0, k), lerpf(1.2, 3.0, k), lerpf(13.0, 7.0, k)), eye + Vector3(0, 3.3, 0), 46.0]},
			{"at": 3.6, "cam": func(k: float): return [sun + Vector3(lerpf(-3.5, 1.0, k), 0.9, lerpf(12.0, 9.0, k)), sun + Vector3(0, 3.6, 0), 48.0]},
			{"at": 7.0, "cam": func(k: float):
				var p := home + Vector3(lerpf(-40.0, 0.0, k), 0, lerpf(26.0, 0.0, k))
				return [p + Vector3(0, lerpf(15.0, 3.5, k), lerpf(18.0, 8.0, k)), p + Vector3(0, 1.4, 0), 50.0]},
			{"at": 9.4, "cam": func(k: float): return [home + Vector3(lerpf(-1.3, 0.8, k), lerpf(0.8, 1.2, k), lerpf(5.0, 3.7, k)), home + Vector3(0, 1.5, 0), 46.0]}],
		"tick": func(dt: float):
			word.animate("float", dt, 0.0)
			ruler.animate("biped", dt, 0.0)
			if t < 3.6:
				_motes(eye, 7.0, Color("ff3f7f"), 5.0)
			G.player.rig.update(dt, 0.0)})


## After The Unspoken and The Author: one last look over the land.
func epilogue(id: String, after: Callable) -> void:
	var lines: Array = {"unspoken": ["The island breathes out.", "Every sigil you ever drew is still glowing somewhere.", "But it wasn't the only word."],
		"author": ["The page is blank.", "For the first time, nobody knows what happens next.", "So. What will you draw?"]}[id]
	var c := G.player.position
	var col: Color = DB.BOSSES[id].col
	var gl := []
	for i in 9:
		var g := G.director._glyph(self, DB.SPELL_ORDER[1 + i * 3], c + Vector3((i - 4) * 3.4, 5.0 + 2.2 * cos(i * 1.7), -9.0 - 2.0 * (i % 3)), 2.2, DB.SPELLS[DB.SPELL_ORDER[1 + i * 3]].color)
		_props.append(g)
		gl.append(g)
	_stand(c, Vector3(0, 0, -1))
	play({"dur": 9.6, "black": 1.0, "after": after,
		"beats": [[0.4, func():
				_say(lines[0])
				Sfx.play("learn", -2.0, 0.7)], [3.4, func(): _say(lines[1])], [6.6, func():
				_say(lines[2])
				_pose("raise", 2.6)
				G.fx.burst(c + Vector3(0, 5, -8), col, 40, 14.0, 0.5, 1.2, Fx.STAR)]],
		"shots": [{"at": 0.0, "cam": func(k: float): return [c + Vector3(lerpf(-4.0, 0.0, k), lerpf(1.0, 3.2, k), lerpf(5.0, 13.0, k)), c + Vector3(0, lerpf(2.0, 4.2, k), -4.0), 50.0]}],
		"tick": func(dt: float):
			for i in gl.size():
				gl[i].scale = Vector3.ONE * maxf(smoothstep(0.5 + i * 0.35, 1.2 + i * 0.35, t), 0.01)
				gl[i].position.y += sin(t * 1.5 + i) * dt * 0.25
			_motes(c + Vector3(0, 0, -5), 11.0, Color("ffe9b0"), 4.0)
			G.player.rig.update(dt, 0.0)})
