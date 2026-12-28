class_name Recognizer
## Reads a finger stroke and says which sigil it is and how cleanly it was drawn.

const N := 32
const CLOSED := ["gale", "mend", "ward", "meteor", "time", "star", "guardian", "nova", "worldtree", "thunderbird"]
const FANCY := ["nova", "worldtree", "thunderbird", "blacksun"]   # many turns, so read them more kindly
static var _shapes := {}
static var _templates := {}


static func shape(id: String) -> PackedVector2Array:
	if _shapes.is_empty():
		_build()
	return _shapes[id]


static func _build() -> void:
	_shapes["ember"] = PackedVector2Array([Vector2(-1, 0.55), Vector2(1, -0.55)])
	_shapes["frost"] = PackedVector2Array([Vector2(-0.9, -0.9), Vector2(0, 0.95), Vector2(0.9, -0.9)])
	_shapes["stone"] = PackedVector2Array([Vector2(-0.9, 0.9), Vector2(0, -0.95), Vector2(0.9, 0.9)])
	_shapes["storm"] = PackedVector2Array([Vector2(-0.85, -0.9), Vector2(0.85, -0.9), Vector2(-0.85, 0.9), Vector2(0.85, 0.9)])
	_shapes["ward"] = PackedVector2Array([Vector2(-0.9, -0.9), Vector2(0.9, -0.9), Vector2(0.9, 0.9), Vector2(-0.9, 0.9), Vector2(-0.9, -0.9)])
	_shapes["meteor"] = PackedVector2Array([Vector2(0, -0.95), Vector2(0.95, 0.8), Vector2(-0.95, 0.8), Vector2(0, -0.95)])
	var c := PackedVector2Array()
	for i in 41:
		var a := i / 40.0 * TAU - PI / 2
		c.append(Vector2(cos(a), sin(a)) * 0.95)
	_shapes["gale"] = c
	var s := PackedVector2Array()
	for i in 41:
		var t := i / 40.0
		if t < 0.5:
			var a := lerpf(-0.35, -PI * 1.5, t * 2.0)
			s.append(Vector2(cos(a) * 0.62, -0.47 + sin(a) * 0.47))
		else:
			var a := lerpf(-PI / 2, PI - 0.35, (t - 0.5) * 2.0)
			s.append(Vector2(cos(a) * 0.62, 0.47 + sin(a) * 0.47))
	_shapes["serpent"] = s
	var h := PackedVector2Array()
	for i in 49:
		var t := i / 48.0 * TAU
		h.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)) - 2.5) / 16.5)
	_shapes["mend"] = h
	var e := PackedVector2Array()
	for i in 49:
		var t := i / 48.0 * TAU
		e.append(Vector2(sin(t), sin(t) * cos(t) * 1.1))
	_shapes["time"] = e
	var v := PackedVector2Array()
	for i in 61:
		var t := i / 60.0
		var a := t * TAU * 2.4 - PI / 2
		v.append(Vector2(cos(a), sin(a)) * (0.08 + 0.92 * t))
	_shapes["void"] = v
	var p := PackedVector2Array()
	for i in 6:
		var a := -PI / 2 + i * TAU * 2.0 / 5.0
		p.append(Vector2(cos(a), sin(a)))
	_shapes["star"] = p
	_shapes["dragon"] = PackedVector2Array([Vector2(-1, -0.85), Vector2(-0.5, 0.85), Vector2(0, -0.45), Vector2(0.5, 0.85), Vector2(1, -0.85)])
	_shapes["guardian"] = PackedVector2Array([Vector2(-0.8, -0.95), Vector2(0.8, -0.95), Vector2(-0.8, 0.95), Vector2(0.8, 0.95), Vector2(-0.8, -0.95)])
	var f := PackedVector2Array()
	for i in 49:
		var t := lerpf(-1.28, 1.28, i / 48.0)
		var y := t * (t * t - 1.0)
		f.append(Vector2((t * t - 1.0 + 0.18) / 0.82, signf(y) * pow(absf(y), 0.75) / 0.86))
	_shapes["tide"] = f
	var w := PackedVector2Array()
	for i in 8:
		var a := -PI / 2 + i * TAU * 3.0 / 7.0
		w.append(Vector2(cos(a), sin(a)))
	_shapes["nova"] = w
	_shapes["blink"] = PackedVector2Array([Vector2(-0.75, -0.95), Vector2(0.8, 0), Vector2(-0.75, 0.95)])
	_shapes["recall"] = PackedVector2Array([Vector2(0.75, -0.95), Vector2(-0.8, 0), Vector2(0.75, 0.95)])
	_shapes["leap"] = PackedVector2Array([Vector2(-1, 1), Vector2(-1, 0.33), Vector2(-0.33, 0.33), Vector2(-0.33, -0.33), Vector2(0.33, -0.33), Vector2(0.33, -1), Vector2(1, -1)])
	_shapes["grapple"] = PackedVector2Array([Vector2(-0.85, -0.95), Vector2(-0.85, 0.9), Vector2(0.9, 0.9)])
	_shapes["prism"] = PackedVector2Array([Vector2(-0.9, -0.9), Vector2(0.85, -0.9), Vector2(0.85, 0.95)])
	_shapes["haste"] = PackedVector2Array([Vector2(-0.85, 0.95), Vector2(-0.85, -0.95), Vector2(0.85, 0.95), Vector2(0.85, -0.95)])
	_shapes["phoenix"] = PackedVector2Array([Vector2(-1, 0.9), Vector2(-0.5, -0.9), Vector2(0, 0.45), Vector2(0.5, -0.9), Vector2(1, 0.9)])
	_shapes["quake"] = PackedVector2Array([Vector2(-1, 0.9), Vector2(-0.67, -0.9), Vector2(-0.33, 0.9), Vector2(0, -0.9), Vector2(0.33, 0.9), Vector2(0.67, -0.9), Vector2(1, 0.9)])
	var loop := PackedVector2Array()
	for i in 49:
		var t := lerpf(-PI, PI, i / 48.0)
		loop.append(Vector2(t * 0.31 - 0.72 * sin(t), -cos(t) * 0.95))
	_shapes["flight"] = loop
	var coil := PackedVector2Array()
	for i in 97:
		var t := lerpf(-PI * 3.0, PI * 3.0, i / 96.0)
		coil.append(Vector2((t * 0.10 - 0.3 * sin(t)) / 0.95, -cos(t) * 0.7))
	_shapes["blacksun"] = coil
	var three := PackedVector2Array()
	for i in 41:
		var t := i / 40.0
		if t < 0.5:
			var a := lerpf(-PI * 0.86, PI * 0.5, t * 2.0)
			three.append(Vector2(-0.12 + cos(a) * 0.72, -0.48 + sin(a) * 0.47))
		else:
			var a := lerpf(-PI * 0.5, PI * 0.86, (t - 0.5) * 2.0)
			three.append(Vector2(-0.12 + cos(a) * 0.72, 0.48 + sin(a) * 0.47))
	_shapes["blades"] = three
	var omega := PackedVector2Array([Vector2(-1, 0.9), Vector2(-0.42, 0.9)])
	for i in 33:
		var a := lerpf(PI * 0.68, PI * 2.32, i / 32.0)
		omega.append(Vector2(cos(a) * 0.85, -0.12 + sin(a) * 0.8))
	omega.append_array([Vector2(0.42, 0.9), Vector2(1, 0.9)])
	_shapes["mirror"] = omega
	var wave := PackedVector2Array()
	for i in 41:
		var t := i / 40.0
		wave.append(Vector2(t * 2.0 - 1.0, -sin(t * TAU) * 0.55))
	_shapes["venom"] = wave
	var nine := PackedVector2Array()
	for i in 33:
		var a := -i / 32.0 * TAU
		nine.append(Vector2(cos(a) * 0.62, -0.4 + sin(a) * 0.55))
	nine.append(Vector2(0.55, 1))
	_shapes["mines"] = nine
	for g in [["worldtree", 2.0, TAU], ["thunderbird", 3.0, PI]]:
		var rose := PackedVector2Array()
		for i in 97:
			var t: float = i / 96.0 * g[2] + (PI / 4 if g[1] == 2.0 else PI / 6)
			var rr := cos(g[1] * t) if g[1] == 2.0 else sin(g[1] * (t - PI / 6) + PI / 2)
			rose.append(Vector2(cos(t), sin(t)) * rr)
		_shapes[g[0]] = rose
	for id in _shapes:
		if id == "ember":
			continue
		var list := []
		var base := normalize(resample(_shapes[id], N))
		var rev := base.duplicate()
		rev.reverse()
		for pts in [base, rev]:
			list.append(pts)
			if id == "void": # spirals wind either way
				var mir := PackedVector2Array()
				for q: Vector2 in pts:
					mir.append(Vector2(-q.x, q.y))
				list.append(mir)
			if id in CLOSED:
				var open: PackedVector2Array = _shapes[id].duplicate()
				if pts == rev:
					open.reverse()
				for k in range(1, 12):
					list.append(normalize(resample(_shift(open, k / 12.0), N)))
		_templates[id] = list


static func _shift(loop: PackedVector2Array, f: float) -> PackedVector2Array:
	var dense := resample(loop, 121)
	var k := int(f * 120)
	var out := PackedVector2Array()
	for i in 121:
		out.append(dense[(i + k) % 120])
	return out


static func path_len(p: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, p.size()):
		l += p[i].distance_to(p[i - 1])
	return l


static func resample(p: PackedVector2Array, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var total := path_len(p)
	if p.size() < 2 or total < 0.0001:
		for i in n:
			out.append(p[0] if p.size() > 0 else Vector2.ZERO)
		return out
	var step := total / (n - 1)
	var acc := 0.0
	var want := 0.0
	for i in range(1, p.size()):
		var seg := p[i].distance_to(p[i - 1])
		while want <= acc + seg + 0.00001 and out.size() < n:
			out.append(p[i - 1].lerp(p[i], (want - acc) / seg if seg > 0.0 else 0.0))
			want += step
		acc += seg
	while out.size() < n:
		out.append(p[p.size() - 1])
	return out


static func bounds(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	return r


static func normalize(p: PackedVector2Array) -> PackedVector2Array:
	var r := bounds(p)
	var c := r.get_center()
	var s := r.size / 2.0
	# Let people draw squashed shapes, but not turn a line into a square.
	var m := maxf(s.x, s.y)
	s.x = maxf(s.x, m * 0.4)
	s.y = maxf(s.y, m * 0.4)
	var out := PackedVector2Array()
	for q in p:
		out.append((q - c) / s)
	return out


static func straightness(p: PackedVector2Array) -> float:
	var l := path_len(p)
	return p[0].distance_to(p[p.size() - 1]) / l if l > 0.0 else 0.0


static func _best(pts: PackedVector2Array, id: String) -> Dictionary:
	var best := 9.0
	var arg: PackedVector2Array
	for t: PackedVector2Array in _templates[id]:
		var d := 0.0
		for i in range(0, N, 2):
			d += pts[i].distance_to(t[i])
			if d > best * 16.0:
				break
		d /= 16.0
		if d < best:
			best = d
			arg = t
	return {"d": best, "t": arg}


static func _cornered(pts: PackedVector2Array) -> bool:
	var far := [0.0, 0.0, 0.0, 0.0]
	for p in pts:
		var q := int(p.x > 0.0) + 2 * int(p.y > 0.0)
		far[q] = maxf(far[q], p.length())
	return (far[0] + far[1] + far[2] + far[3]) / 4.0 > 1.17


static func quality_of(d: float) -> float:
	return clampf(1.0 - (d - 0.07) / 0.42, 0.0, 1.0)


## Returns {id, q (0..1), dir, ideal (points on the stroke's own box)} or {} if nothing fits.
static func read(stroke: PackedVector2Array, known: Array) -> Dictionary:
	if _shapes.is_empty():
		_build()
	if stroke.size() < 2 or path_len(stroke) < 34.0:
		return {}
	var chord := stroke[stroke.size() - 1] - stroke[0]
	var st := straightness(stroke)
	if st > 0.9 and "ember" in known:
		var ideal := PackedVector2Array()
		for i in N:
			ideal.append(stroke[0].lerp(stroke[stroke.size() - 1], i / float(N - 1)))
		return {"id": "ember", "q": clampf((st - 0.9) / 0.085, 0.0, 1.0), "dir": chord.normalized(), "ideal": ideal}
	var rs := resample(stroke, N)
	var pts := normalize(rs)
	var best := 9.0
	var id := ""
	var tpl: PackedVector2Array
	for k in known:
		if k == "ember":
			continue
		var r := _best(pts, k)
		if r.d < best:
			best = r.d
			id = k
			tpl = r.t
	# Circles and sloppy squares score alike, so let the corners decide.
	if id in ["gale", "ward"] and "gale" in known and "ward" in known:
		var want := "ward" if _cornered(pts) else "gale"
		if want != id:
			id = want
			var r := _best(pts, id)
			best = r.d
			tpl = r.t
	if id == "" or best > (0.56 if id in FANCY else 0.47):
		return {}
	return {"id": id, "q": quality_of(best), "dir": chord.normalized(), "ideal": _place(rs, tpl), "from": rs}


## Scores a stroke against one wanted sigil only (used by shrine trials).
static func score(stroke: PackedVector2Array, id: String) -> float:
	if _shapes.is_empty():
		_build()
	if stroke.size() < 2 or path_len(stroke) < 34.0:
		return 0.0
	if id == "ember":
		return clampf((straightness(stroke) - 0.9) / 0.085, 0.0, 1.0)
	return quality_of(_best(normalize(resample(stroke, N)), id).d)


static func _place(rs: PackedVector2Array, tpl: PackedVector2Array) -> PackedVector2Array:
	var r := bounds(rs)
	var out := PackedVector2Array()
	for q in tpl:
		out.append(r.get_center() + q * r.size / 2.0)
	return out


static func grade(q: float) -> String:
	if q >= 0.84: return "Perfect"
	if q >= 0.64: return "Great"
	if q >= 0.38: return "Good"
	return "Rough"
