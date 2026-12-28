class_name Trial
extends Control
## Shrine tests. Trace, follow, pulse, guard, and the master trial that chains three of them.

signal finished(passed: bool, stars: int)

const TURN := 9.0             # shield turn speed, radians per second
const HALF := 0.40            # half the shield's width
const QUICK := {"frost": 2.5, "mend": 3.0, "star": 4.0, "tide": 4.0, "guardian": 4.5, "dragon": 4.5, "nova": 6.0, "grapple": 2.4, "prism": 2.4, "thunderbird": 5.5, "worldtree": 6.0, "phoenix": 4.5, "blacksun": 6.0}   # seconds for the last trace

const GUARD := 0.62            # shield radius, in shrine radii

var spell := ""
var kind := ""
var stages: Array = []         # each is {k, ...}
var si := 0
var lives := 3
var scores: Array = []
var phase := "intro"           # intro, run, gap, end
var t := 0.0
var limit := 8.0
var stroke := PackedVector2Array()
var down := false
var finger := Vector2.ZERO
var col := Color.WHITE
var msg := ""
var msg_col := Color.WHITE
var msg_t := 9.0
var path := PackedVector2Array()
var prog := 0.0
var off := 0.0
var close := 0.0
var held := 0.0
var nodes: Array = []
var clock := 0.0
var aim := 0.0                 # where the shield points
var leaks := 0
var hits := 0
var tot := 0
var bursts: Array = []
var passed := false
var stars := 0


func open(id: String) -> void:
	spell = id
	kind = DB.TRIALS[id].kind
	col = DB.SPELLS[id].color
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	match kind:
		"trace":
			stages = [{"k": "trace", "a": 0.95, "lim": 9.0}, {"k": "trace", "a": 0.4, "lim": 8.0}, {"k": "trace", "a": 0.4, "lim": QUICK.get(id, 4.0), "quick": true}]
		"follow":
			var hard: int = {"gale": 0, "serpent": 1, "void": 2}.get(id, DB.TRIALS[id].get("h", 0))
			stages = [{"k": "follow", "spd": 250.0 + hard * 35.0}, {"k": "follow", "spd": 340.0 + hard * 45.0, "turn": hard >= 1}]
			if hard == 2:
				stages.append({"k": "follow", "spd": 470.0, "turn": true})
		"pulse":
			var h: int = {"stone": 0, "storm": 1, "meteor": 2}.get(id, DB.TRIALS[id].get("h", 0))
			stages = [{"k": "pulse", "n": 8 + h * 3, "gap": [0.72, 0.52, 0.56][h], "lead": [1.15, 0.95, 0.95][h], "pair": h == 2},
				{"k": "pulse", "n": 10 + h * 4, "gap": [0.6, 0.42, 0.46][h], "lead": [1.0, 0.85, 0.85][h], "pair": h == 2}]
		"guard":
			var hours: bool = id == "time" or DB.TRIALS[id].get("h", 0) == 1
			for i in 3:
				stages.append({"k": "guard", "n": [9, 12, 15][i] + (2 if hours else 0), "gap": [0.86, 0.7, 0.58][i], "lead": [1.65, 1.45, 1.25][i],
					"gold": [3, 4, 5][i] if hours else 0, "leaks": 2})
		"master":
			var x: int = {"tide": 0, "guardian": 1, "dragon": 2, "nova": 3}.get(id, DB.TRIALS[id].get("h", 0))
			stages = [{"k": "trace", "a": 0.8, "lim": 9.0}, {"k": "trace", "a": 0.4, "lim": QUICK.get(id, 4.0), "quick": true}, {"k": "follow", "spd": 380.0 + x * 40.0, "turn": x > 0},
				{"k": "pulse", "n": 14 + x * 2, "gap": 0.44 - x * 0.02, "lead": 0.85, "pair": x > 1}]


func _c() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.54)


func _r() -> float:
	return minf(size.y * 0.32, 210.0)


func begin() -> void:
	phase = "run"
	_stage()


func _stage() -> void:
	t = 0.0
	stroke = PackedVector2Array()
	down = false
	var s: Dictionary = stages[si]
	match s.k:
		"trace":
			limit = s.lim
		"follow":
			path = PackedVector2Array()
			for p in Recognizer.resample(Recognizer.shape(spell), 160):
				path.append(_c() + p * _r() * Vector2(1.35, 1.0))
			prog = 0.0
			off = 0.0
			close = 0.0
			held = 0.0
		"pulse":
			nodes = []
			var pts := Recognizer.resample(Recognizer.shape(spell), int(s.n) + 1)
			var at := 0.9
			for i in int(s.n):
				var p := _c() + pts[i] * _r() * Vector2(1.45, 1.02)
				nodes.append({"p": p, "t": at + s.lead, "st": 0, "n": i + 1})
				if s.pair and i % 4 == 2:
					at += s.gap * 0.5
				else:
					at += s.gap
			clock = 0.0
			hits = 0
			tot = nodes.size()
		"guard":
			nodes = []
			clock = 0.0
			hits = 0
			leaks = 0
			tot = int(s.n)
			aim = -PI / 2
			var a := aim
			var golds := range(2, tot)
			golds.shuffle()
			golds = golds.slice(0, int(s.gold))
			for i in tot:
				# never further round than the shield can turn in time
				a += randf_range(0.6, minf(PI, TURN * s.gap * 0.45)) * (1.0 if randf() < 0.5 else -1.0)
				var at: float = 0.4 + s.lead + i * s.gap
				nodes.append({"a": a, "t": at, "st": 0, "gold": false})
				if i in golds:
					nodes.append({"a": a + randf_range(1.6, TAU - 1.6), "t": at, "st": 0, "gold": true})


func say(m: String, c: Color) -> void:
	msg = m
	msg_col = c
	msg_t = 0.0


func _win_stage(score: float) -> void:
	scores.append(score)
	si += 1
	Sfx.play("res%d" % clampi(si + 1, 1, 6), 0.0, 1.0, 0.0)
	if si >= stages.size():
		var a := 0.0
		for v in scores:
			a += v
		a /= scores.size()
		stars = 3 if a > 0.8 and lives == 3 else (2 if a > 0.62 and lives >= 2 else 1)
		passed = true
		phase = "end"
		finished.emit(true, stars)
	else:
		phase = "gap"
		t = 0.0
		say(["Steady", "Good", "Again", "Better"].pick_random(), UI.GOOD)


func _fail_stage(why: String) -> void:
	lives -= 1
	Sfx.play("fizzle")
	say(why, UI.BAD)
	if lives <= 0:
		phase = "end"
		passed = false
		finished.emit(false, 0)
	else:
		phase = "gap"
		t = 0.0


func press(p: Vector2) -> void:
	down = true
	finger = p
	if phase != "run":
		return
	var s: Dictionary = stages[si]
	if s.k == "trace":
		stroke = PackedVector2Array([p])
		if s.get("quick", false):
			t = 0.0   # the short clock starts when you do
	elif s.k == "pulse":
		var best = null
		for n in nodes:
			if n.st == 0 and n.p.distance_to(p) < 78.0 and absf(n.t - clock) < 0.42:
				if best == null or n.t < best.t:
					best = n
		if best:
			var err: float = absf(best.t - clock)
			if err < 0.10:
				best.st = 1
				hits += 2
				bursts.append([best.p, 0.0, col])
				Sfx.play("res%d" % (1 + (best.n - 1) % 6), 0.0, 1.0, 0.0)
				say("Perfect", col)
			elif err < 0.21:
				best.st = 1
				hits += 1
				bursts.append([best.p, 0.0, UI.TEXT])
				Sfx.play("beat")
				say("Early" if best.t > clock else "Late", UI.TEXT)
			else:
				best.st = 2
				say("Too early", UI.BAD)


func drag(p: Vector2) -> void:
	finger = p
	if phase == "run" and stages[si].k == "trace" and stroke.size() > 0 and stroke[-1].distance_to(p) > 4.0:
		stroke.append(p)


func release(p: Vector2) -> void:
	down = false
	if phase != "run":
		return
	var s: Dictionary = stages[si]
	if stroke.size() < 4:
		stroke = PackedVector2Array()
		return
	if s.k == "trace":
		var q := Recognizer.score(stroke, spell)
		if q >= 0.42:
			bursts.append([_c(), 0.0, col])
			_win_stage(q)
			say("%s  %d%%" % [Recognizer.grade(q), int(60 + q * 40)], UI.GOOD)
		else:
			_fail_stage("Not quite the shape")


func update(dt: float) -> void:
	msg_t += dt
	t += dt
	for b in bursts.duplicate():
		b[1] += dt
		if b[1] > 0.5:
			bursts.erase(b)
	if phase == "gap" and t > 0.9:
		phase = "run"
		_stage()
	if phase == "run":
		var s: Dictionary = stages[si]
		match s.k:
			"trace":
				if t > (limit if not s.get("quick", false) or stroke.size() > 0 else 12.0):
					_fail_stage("Too slow")
			"follow":
				_follow(s, dt)
			"pulse":
				clock += dt
				var open_n := 0
				for n in nodes:
					if n.st == 0:
						open_n += 1
						if clock > n.t + 0.24:
							n.st = 2
							Sfx.play("fizzle", -8.0)
				if open_n == 0 and clock > nodes[-1].t + 0.3:
					var a := hits / (tot * 2.0)
					if a >= 0.55:
						_win_stage(clampf(a + 0.05, 0.0, 1.0))
					else:
						_fail_stage("Too many missed")
			"guard":
				_guard(s, dt)
	queue_redraw()


## Turn the shield to meet each spark. Gold ones have to get past it.
func _guard(s: Dictionary, dt: float) -> void:
	clock += dt
	var d := finger - _c()
	if down and d.length() > 24.0:
		aim = rotate_toward(aim, d.angle(), TURN * dt)
	for n in nodes:
		if n.st != 0 or clock < n.t:
			continue
		var met := absf(angle_difference(aim, n.a)) < HALF
		var good: bool = met != n.gold
		n.st = 1 if good else 2
		if good:
			hits += 1
			bursts.append([_c() + Vector2.from_angle(n.a) * _r() * (GUARD if met else 0.15), 0.0, UI.GOLD if n.gold else col])
			Sfx.play("res%d" % (1 + hits % 6), 0.0, 1.0, 0.0)
		else:
			leaks += 1
			Sfx.play("fizzle", -4.0)
			say("Let the gold in" if n.gold else "One got through", UI.BAD)
	if leaks > s.leaks:
		_fail_stage("The seal broke")
	elif clock > nodes[-1].t + 0.35:
		_win_stage(hits / float(nodes.size()))


func _at(k: float) -> Vector2:
	var f := clampf(k, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(f), path.size() - 2)
	return path[i].lerp(path[i + 1], f - i)


func _follow(s: Dictionary, dt: float) -> void:
	var w := _at(_eased(s))
	var d := finger.distance_to(w)
	if prog <= 0.0:
		if down and d < 62.0:
			prog = 0.0001
		return
	var len := Recognizer.path_len(path)
	prog += dt * s.spd * (1.0 + 0.35 * sin(t * 2.3)) / len / (1.5 if s.get("turn", false) else 1.0)
	held += dt
	if down and d < 74.0:
		off = maxf(off - dt * 0.7, 0.0)
		if d < 44.0:
			close += dt
	else:
		off += dt * (1.0 if down else 1.8)
	if off > 0.55:
		_fail_stage("The wisp slipped away")
	elif prog >= 1.0:
		_win_stage(clampf(close / maxf(held, 0.1) + 0.12, 0.0, 1.0))


## A wisp that changes its mind doubles back for a moment in the middle.
func _eased(s: Dictionary) -> float:
	if not s.get("turn", false):
		return prog
	var x := prog
	if x < 0.4: return x * 1.375
	if x < 0.6: return 0.55 - (x - 0.4) * 1.0
	return 0.35 + (x - 0.6) * 1.625


func _text(p: Vector2, s: String, sz: int, c: Color, f: Font = null, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	f = f if f else UI.heavy
	var w := 900.0
	draw_string_outline(f, p - Vector2(w / 2, 0), s, align, w, sz, 8, Color(UI.INK, 0.8))
	draw_string(f, p - Vector2(w / 2, 0), s, align, w, sz, c)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.09, 0.12, 0.86))
	var c := _c()
	var r := _r()
	draw_arc(c, r * 1.62, 0, TAU, 96, Color(col, 0.13), 2.0, true)
	for i in 24:
		var a := i * TAU / 24.0 + Time.get_ticks_msec() * 0.00006
		draw_line(c + Vector2(cos(a), sin(a)) * r * 1.62, c + Vector2(cos(a), sin(a)) * r * (1.68 if i % 3 else 1.76), Color(col, 0.3), 2.0, true)
	if phase == "intro":
		UI.sigil(self, spell, c, r * 0.62, Color(col, 0.85), 9.0)
		return
	if phase == "end":
		return
	for i in 3:
		var p := Vector2(size.x * 0.5 - 34 + i * 34, 34)
		draw_circle(p, 9.0, col if i < lives else Color(1, 1, 1, 0.13))
	for i in stages.size():
		draw_rect(Rect2(size.x * 0.5 - stages.size() * 22 + i * 44, 54, 36, 5), UI.GOLD if i < si else (UI.TEXT if i == si else Color(1, 1, 1, 0.18)))
	var s: Dictionary = stages[mini(si, stages.size() - 1)]
	if phase == "run":
		match s.k:
			"trace":
				UI.sigil(self, spell, c, r, Color(col, 0.16 * s.a), 34.0)
				UI.sigil(self, spell, c, r, Color(col, 0.75 * s.a), 5.0)
				var pts := Recognizer.resample(Recognizer.shape(spell), 60)
				var k := fmod(t * 0.45, 1.0) * 59
				draw_circle(c + pts[int(k)] * r, 11.0, Color(1, 1, 1, s.a))
				draw_circle(c + pts[0] * r, 14.0, Color(1, 1, 1, 0.45 * s.a))
				var wait: bool = s.get("quick", false) and stroke.is_empty()
				if wait:
					_text(Vector2(c.x, size.y - 40), "Quick! %.1f seconds once you touch" % limit, 26, UI.GOLD)
				draw_rect(Rect2(c.x - 160, size.y - 26, 320 * (1.0 if wait else 1.0 - t / limit), 6), col)
			"follow":
				draw_polyline(path, Color(1, 1, 1, 0.07), 26.0, true)
				var w := _at(_eased(s))
				for i in 12:
					var q := _at(maxf(_eased(s) - i * 0.008, 0.0))
					draw_circle(q, 26.0 - i * 1.9, Color(col, 0.10))
				draw_circle(w, 74.0, Color(col, 0.07 + (0.1 if off > 0.0 else 0.0)))
				draw_arc(w, 44.0, 0, TAU, 40, Color(UI.BAD if off > 0.05 else col, 0.8), 3.0, true)
				draw_circle(w, 15.0, Color.WHITE)
				if prog <= 0.0:
					_text(w + Vector2(0, -58), "Hold here", 26, UI.TEXT)
				if off > 0.02:
					draw_arc(w, 82.0, -PI / 2, -PI / 2 + TAU * off / 0.55, 40, UI.BAD, 6.0, true)
			"pulse":
				UI.sigil(self, spell, c, r, Color(col, 0.07), 6.0)
				for i in range(nodes.size() - 1, -1, -1):
					var n: Dictionary = nodes[i]
					var left: float = n.t - clock
					if n.st != 0 or left > s.lead:
						if n.st == 2 and left > -0.7:
							_text(n.p + Vector2(0, 10), "miss", 22, Color(UI.BAD, 0.7))
						continue
					var a := clampf((s.lead - left) * 4.0, 0.0, 1.0)
					draw_circle(n.p, 38.0, Color(col.darkened(0.45), 0.92 * a))
					draw_arc(n.p, 38.0, 0, TAU, 36, Color(1, 1, 1, a), 4.0, true)
					draw_arc(n.p, 38.0 + maxf(left, 0.0) / s.lead * 88.0, 0, TAU, 44, Color(col, a), 5.0, true)
					_text(n.p + Vector2(0, 9), str(n.n), 26, Color(1, 1, 1, a))
			"guard":
				var hurt: float = leaks / float(s.leaks + 1)
				UI.sigil(self, spell, c, r * 0.26, col.lerp(UI.BAD, hurt), 7.0)
				for i in int(s.leaks) + 1:
					var from: float = -PI / 2 + i * TAU / (s.leaks + 1) + 0.12
					draw_arc(c, r * 0.42, from, from + TAU / (s.leaks + 1) - 0.24, 20, Color(1, 1, 1, 0.12) if i < leaks else Color(col, 0.7), 5.0, true)
				draw_arc(c, r * GUARD, 0, TAU, 72, Color(1, 1, 1, 0.1), 3.0, true)
				for n in nodes:
					var left: float = n.t - clock
					if n.st != 0 or left > s.lead:
						continue
					var u := left / float(s.lead)
					if s.gold > 0:
						u += 0.1 * sin(u * TAU)   # lost hours drag, then rush
					var dir := Vector2.from_angle(n.a)
					var q := c + dir * r * (GUARD + u * 0.9)
					var nc: Color = UI.GOLD if n.gold else Color.WHITE
					var a := clampf((s.lead - left) * 5.0, 0.0, 1.0)
					draw_line(q, q + dir * 44.0, Color(nc, 0.35 * a), 9.0, true)
					if n.gold:
						draw_arc(q, 15.0, 0, TAU, 28, Color(nc, a), 6.0, true)
					else:
						draw_circle(q, 19.0, Color(col, 0.45 * a))
						draw_circle(q, 11.0, Color(nc, a))
				draw_arc(c, r * GUARD, aim - HALF, aim + HALF, 28, Color(col, 0.3), 28.0, true)
				draw_arc(c, r * GUARD, aim - HALF, aim + HALF, 28, Color.WHITE, 11.0, true)
				if clock < 2.2 and si == 0:
					_text(Vector2(c.x, size.y - 14), "Block white, let gold in" if s.gold > 0 else "Drag around the circle to turn the shield", 26, UI.TEXT)
	if stroke.size() > 1:
		draw_polyline(stroke, Color(col, 0.3), 20.0, true)
		draw_polyline(stroke, Color.WHITE, 7.0, true)
	for b in bursts:
		draw_arc(b[0], 40.0 + b[1] * 240.0, 0, TAU, 48, Color(b[2], 1.0 - b[1] * 2.0), 7.0, true)
	if msg_t < 1.0:
		_text(Vector2(c.x, size.y * 0.24 - msg_t * 14.0), msg, 34, Color(msg_col, 1.0 - maxf(msg_t - 0.6, 0.0) * 2.5), UI.display)
