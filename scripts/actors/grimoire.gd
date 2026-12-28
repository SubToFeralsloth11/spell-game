class_name Grimoire
extends Spells
## The later spells: movement, blades, rays, mirror images, mines, the last four Grand Spells, and duets.

const RAINBOW := [Color("ff5a6a"), Color("ffb04a"), Color("fff06a"), Color("6af09a"), Color("6ab8ff"), Color("c98bff")]


func _zone(kind: String, pos: Vector3, r: float, dur: float, dmg: float) -> Zone:
	var z := Zone.new()
	z.kind = kind
	z.pos = pos
	z.r = r
	z.dur = dur
	z.dmg = dmg
	zones.append(z)
	return z


func _model(name_id: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ModelLib.mesh(name_id)
	mi.material_override = _spikes.material_override
	add_child(mi)
	return mi


## The furthest standable spot along a line, gaps and all.
func _reach(from: Vector3, dir: Vector3, far: float) -> Vector3:
	var d := far
	while d > 1.0:
		var p := from + dir * d
		if absf(p.x) < 372.0 and absf(p.z) < 372.0 and G.world.height(p.x, p.z) > -0.4 and not G.world.blocked(p.x, p.z):
			return Vector3(p.x, G.world.ground(p.x, p.z), p.z)
		d -= 0.75
	return from


## Movement spells go where the thumb points, or where you face.
func _heading() -> Vector3:
	var m := G.player.move
	return Vector3(m.x, 0, m.y).normalized() if m.length() > 0.15 else G.player.face


# ---------------------------------------------------------------- movement
func _c_blink(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var pl := G.player
	var from := pl.position
	var dir := _heading()
	var to := _reach(from, dir, 9.5 if lv < 2 else 13.0)
	var up := Vector3(0, 1.0, 0)
	G.fx.burst(from + up, Color("9fe0ff"), 18, 7.0, 0.6, 0.5)
	for i in 5:
		G.fx.p(Fx.SMOKE, from.lerp(to, i / 5.0) + up, Vector3(0, 0.5, 0), 1.3, 0.3, 0.45, Color(0.6, 0.88, 1.0, 0.4), 0.0, 1.0, 0.5)
	G.fx.beam(from + up, to + up, Color("9fe0ff"), 0.9, 0.3)
	var span := G.dist(from, to)
	for e: Enemy in G.director.enemies.duplicate():
		var rel := G.flat(e.position - from)
		var along := rel.dot(dir)
		if not e.dead and along > -1.0 and along < span + 1.0 and (rel - dir * along).length() < 1.5 + e.radius:
			e.damage(32.0 * m, "blink", {"stun": 0.3})
	pl.position = to
	pl.vel = dir * 6.0
	pl.inv = maxf(pl.inv, 0.35)
	pl.face = dir
	pl.ground_me()
	G.fx.explosion(to + Vector3(0, 0.4, 0), Color("bfeaff"), 1.8)
	if lv >= 3:
		later(0.12, func():
			G.fx.explosion(from, Color("9fe0ff"), 3.4)
			area(from, 3.6, 34.0 * m, "blink", {"push": 7.0}))
	if lv >= 4:
		pl.blink_up = true


func _c_haste(_m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	G.player.haste_t = 6.0 + (2.0 if lv >= 2 else 0.0) + (2.0 if lv >= 4 else 0.0)
	var z := _zone("afterimage", G.player.position, 1.3, G.player.haste_t, 9.0 * _m)
	z.dir = G.player.position
	G.fx.explosion(G.player.position, Color("fff27a"), 2.6)


func _c_grapple(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var pl := G.player
	var far := 15.0 if lv < 2 else 20.0
	var hit := []
	for i in (3 if lv >= 4 else 1):
		var e := nearest(pl.position, far, hit)
		if e:
			hit.append(e)
	pl.rig.play("pull")
	if hit.is_empty():
		# nothing to hook, so hook the ground ahead
		var to := _reach(pl.position, _heading(), far * 0.7)
		_vine(pl.position, to)
		pl.launch(to, 0.32, 0.8, "dash", func(): G.fx.ribbon_dust(pl.position))
		return
	for i in hit.size():
		var e: Enemy = hit[i]
		_vine(pl.position, e.position)
		var heavy := e.is_boss() or e.elite or e.radius > 0.9
		e.damage(26.0 * m, "grapple", {"stun": 1.0 if lv >= 3 else 0.35})
		if e.dead:
			continue
		if heavy and i == 0:
			var stop := e.position - G.dir_to(pl.position, e.position) * (e.radius + 1.6)
			var land := G.world.slide(stop, stop, 0.45)
			pl.launch(land, 0.30, 0.9, "dash", func():
				G.fx.explosion(pl.position, Color("8fdc6a"), 2.4)
				if lv >= 5:
					area(pl.position, 4.0, 40.0 * m, "grapple", {"push": 5.0, "stun": 0.6})
					G.fx.add_shake(0.4))
		elif not heavy:
			var z := _zone("hooked", e.position, 0.0, 0.34, 0.0)
			z.dir = e.position
			z.hurt = {"e": e, "off": Vector3(1.5, 0, 0).rotated(Vector3.UP, i * 2.0)}


func _vine(a: Vector3, b: Vector3) -> void:
	var up := Vector3(0, 1.1, 0)
	for i in 8:
		var p := (a + up).lerp(b + up, i / 7.0) + Vector3(0, sin(i / 7.0 * PI) * 0.7, 0)
		G.fx.p(Fx.SHARD, p, Vector3(0, 0.3, 0), 0.5, 0.1, 0.4, Color("7cc84c"), 1.0, 0.0, 0.1)
	G.fx.beam(a + up, b + up, Color("8fdc6a"), 0.35, 0.3, 0.25)
	var h := _model("vinehook")
	h.position = a + up
	h.rotation.y = atan2(b.x - a.x, b.z - a.z)
	var tw := create_tween()
	tw.tween_property(h, "position", b + up, 0.12)
	tw.tween_property(h, "position", a + up, 0.24)
	tw.tween_callback(h.queue_free)


func _c_leap(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var pl := G.player
	var far := 11.0 if lv < 3 else 15.0
	var foe := nearest(pl.position, far)
	var to: Vector3
	if foe and pl.move.length() < 0.15:
		to = _reach(pl.position, G.dir_to(pl.position, foe.position), minf(G.dist(pl.position, foe.position), far))
	else:
		to = _reach(pl.position, _heading(), far)
	var r := 4.4 if lv < 2 else 6.0
	G.fx.burst(pl.position, Color("ffc98a"), 14, 7.0, 0.5, 0.5, Fx.SMOKE, -1.0, 0.1)
	var mark := G.fx.tele(4, to, Vector3.FORWARD, Vector2.ONE * r * 2.0, Color("ffc98a"))
	pl.launch(to, 0.72, 5.0, "leap", func():
		pl.rig.play("slam")
		pl.rig.act_t = 0.36
		G.fx.explosion(pl.position, Color("ffc98a"), r)
		G.fx.burst(pl.position, Color("b8935f"), 18, 11.0, 0.5, 0.8, Fx.SHARD, 18.0, 0.0)
		G.fx.add_shake(0.8)
		G.main.hitstop(0.06)
		Sfx.play("boom")
		area(pl.position, r, 58.0 * m, "leap", {"push": 9.0, "stun": 1.0 if lv >= 4 else 0.2})
		if lv >= 5:
			_spike_ring(pl.position, r + 1.0, 14, 30.0 * m, "leap")
		if _drop_storm > 0.0:
			_crown(pl.position, _drop_storm)
			_drop_storm = 0.0, mark)


var _drop_storm := 0.0


func _spike_ring(p: Vector3, r: float, n: int, dmg: float, spell: String, o := {}) -> void:
	for i in n:
		var a := i * TAU / n
		_spike(p + Vector3(cos(a), 0, sin(a)) * r, Vector3(cos(a), 0, sin(a)))
	area(p, r + 1.0, dmg, spell, o)


func _c_recall(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var pl := G.player
	if pl.echo_t <= 0.0:
		pl.echo_at = pl.position
		pl.echo_hp = pl.hp
		pl.echo_t = 9.0 if lv < 2 else 14.0
		cds["recall"] = 0.0
		var z := _zone("echo", pl.position, 1.0, pl.echo_t, 15.0 * m)
		var h := Hero.wear(P.outfit)
		h.set_tint(Color(0.75, 0.65, 1.5))
		h.set_fade(0.5)
		add_child(h)
		h.position = pl.position
		h.rotation.y = atan2(pl.face.x, pl.face.z)
		z.node = h
		return
	var from := pl.position
	var up := Vector3(0, 1.0, 0)
	G.fx.beam(from + up, pl.echo_at + up, Color("b9a4ff"), 1.0, 0.4, 0.3)
	G.fx.burst(from + up, Color("b9a4ff"), 16, 6.0, 0.6, 0.6)
	var back := pl.echo_at
	var hp := pl.echo_hp
	for z: Zone in zones:
		if z.kind == "echo":
			z.t = z.dur
	pl.position = back
	pl.ground_me()
	pl.inv = maxf(pl.inv, 0.5)
	if hp > pl.hp:
		pl.heal(hp - pl.hp)
	if lv >= 3:
		G.fx.explosion(back, Color("b9a4ff"), 5.0)
		area(back, 5.0, 60.0 * m, "recall", {"push": 8.0})
	if lv >= 4:
		pl.mana = minf(pl.mana + 40.0, P.max_mana())
	cds["recall"] = cooldown("recall")


func echo_faded() -> void:
	G.player.echo_at = Vector3.INF
	cds["recall"] = cooldown("recall") * 0.5


func _c_flight(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var pl := G.player
	pl.fly(5.0 + (1.5 if lv >= 2 else 0.0) + (1.5 if lv >= 4 else 0.0), 1.0 if lv < 3 else 1.2)
	pl.vel = _heading() * 10.0
	var z := _zone("wings", pl.position, 2.4, pl.fly_t + 0.1, 13.0 * m)
	for sd in [-1.0, 1.0]:
		var w := Rig.make("phoenix")
		w.set_fade(0.0)
		w.scale = Vector3.ONE * 0.62
		add_child(w)
		z.nodes.append(w)
		break   # one bird on your back is enough
	G.fx.explosion(pl.position, Color("ffb05a"), 3.0)


func landed_flight() -> void:
	if P.spell_lv("flight") >= 5:
		G.fx.explosion(G.player.position, Color("ff8a3d"), 5.0)
		area(G.player.position, 5.0, 70.0 * P.power(), "flight", {"push": 9.0})
		G.fx.add_shake(0.5)


# ---------------------------------------------------------------- fighting
func _c_blades(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	_blades(m, 3 + (1 if lv >= 2 else 0) + (2 if lv >= 4 else 0), 7.0 if lv < 3 else 10.0, 1.0)


func _blades(m: float, n: int, dur: float, quick: float) -> void:
	for z: Zone in zones:
		if z.kind == "blades":
			z.t = z.dur
			z.n = -1
	var z := _zone("blades", me(), 2.7, dur, 13.0 * m)
	z.q = quick
	for i in n:
		z.nodes.append(_model("spiritblade"))


func _c_prism(m: float, _q: float, aim: Vector3, lv: int) -> void:
	for k in (3 if lv >= 4 else 1):
		var z := _zone("prism", me(), 15.0 if lv < 2 else 19.0, 2.2 if lv < 3 else 3.2, 12.0 * m * (1.0 if lv < 4 else 0.6))
		z.dir = aim.rotated(Vector3.UP, [0.0, 0.5, -0.5][k])
		z.fell = [0.0, 0.5, -0.5][k]


func _c_mirror(_m: float, _q: float, aim: Vector3, lv: int) -> void:
	for k in (2 if lv >= 5 else 1):
		var side := aim.rotated(Vector3.UP, PI / 2 if k == 0 else -PI / 2)
		var z := _zone("mirror", G.world.slide(me(), me() + side * 2.4, 0.4), 1.0, 12.0 if lv < 2 else 17.0, 0.0)
		z.dir = side
		var h := Hero.wear(P.outfit)
		h.set_tint(Color(0.8, 0.95, 1.45))
		h.set_fade(0.35)
		add_child(h)
		h.position = z.pos
		z.node = h
		G.fx.burst(z.pos + Vector3(0, 1, 0), Color("dfe8ff"), 20, 7.0, 0.5, 0.6, Fx.SHARD, 6.0, 0.6)


func _c_venom(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var c := crowd(17.0, 5.0)
	for k in (3 if lv >= 5 else 1):
		var to := c + (Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * 4.0 if k > 0 else Vector3.ZERO)
		var from := me() + Vector3(0, 1.8, 0)
		var land := Vector3(to.x, G.world.ground(to.x, to.z), to.z)
		var t := 0.5 + k * 0.1
		var v := (land - from) / t
		v.y += 0.5 * 16.0 * t
		G.fx.p(Fx.GLOW, from, v, 1.3, 1.1, t, Color("b6e04a"), 16.0)
		G.fx.p(Fx.SHARD, from, v, 0.7, 0.7, t, Color("eaffb0"), 16.0)
		later(t, func():
			G.fx.explosion(land, Color("b6e04a"), 3.0)
			Sfx.play("ward_tap", -2.0, 0.6)
			var r := 4.0 if lv < 2 else 5.4
			area(land, r, 24.0 * m, "venom")
			_zone("venom", land, r, 5.0 if lv < 3 else 7.5, 4.0 * m))


func _c_mines(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	_mines(m, 4 + (1 if lv >= 2 else 0) + (2 if lv >= 4 else 0), 4.2)


func _mines(m: float, n: int, spread: float) -> void:
	var live := zones.filter(func(z): return z.kind == "mine")
	for i in maxi(live.size() + n - 14, 0):
		live[i].t = live[i].dur
	var c := me().lerp(crowd(14.0, 5.0), 0.6)
	for i in n:
		var a := i * TAU / n + randf() * 0.5
		var p := c + Vector3(cos(a), 0, sin(a)) * randf_range(1.2, spread)
		if G.world.height(p.x, p.z) < 0.0:
			continue
		var z := _zone("mine", p, 3.0 if P.spell_lv("mines") < 3 else 4.0, 22.0, 50.0 * m)
		z.node = _model("runemine")
		z.node.scale = Vector3.ONE * 0.1
		z.node.position = Vector3(p.x, G.world.ground(p.x, p.z) + 0.05, p.z)
		create_tween().tween_property(z.node, "scale", Vector3.ONE * 1.3, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pop(z: Zone) -> void:
	z.t = z.dur
	z.kind = "spent"
	var p := Vector3(z.pos.x, G.world.ground(z.pos.x, z.pos.z), z.pos.z)
	G.fx.explosion(p, Color("d08bff"), z.r)
	G.fx.add_shake(0.3)
	Sfx.play("boom", -4.0, 1.4)
	area(z.pos, z.r, z.dmg, "mines", {"push": 6.0, "stun": 0.3})
	if P.spell_lv("mines") >= 5:
		for o: Zone in zones:
			if o.kind == "mine" and G.dist(o.pos, z.pos) < z.r + 3.0:
				o.dmg = maxf(o.dmg, minf(z.dmg * 1.2, o.dmg * 2.0))
				later(0.14, func():
					if o.kind == "mine":
						_pop(o))


func _c_quake(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var c := me()
	var n := 4 if lv >= 4 else 3
	for i in n:
		later(0.22 + i * 0.38, func():
			var r := (3.6 + i * 3.0) * (1.0 if lv < 2 else 1.2)
			var last := i == n - 1 and lv >= 5
			_spike_ring(c, r * 0.85, 9 + i * 5, 38.0 * m * (2.0 if last else 1.0), "quake", {"push": 4.0, "stun": 0.7 if lv >= 3 else 0.0, "poise": 14.0})
			G.fx.ring(Vector3(c.x, G.world.ground(c.x, c.z) + 0.4, c.z), Color("ff8f6b"), r * 0.3, r * 1.2, 0.4)
			G.fx.add_shake(0.45 + i * 0.12)
			Sfx.play("stone", 0.0, 0.9 - i * 0.12))


# ---------------------------------------------------------------- grand
func _c_thunderbird(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var z := _zone("thunderbird", me(), 5.5, 10.0 + (4.0 if lv >= 2 else 0.0) + (4.0 if lv >= 4 else 0.0), 42.0 * m)
	var r := Rig.make("thunderbird")
	r.scale = Vector3.ONE * 1.15
	add_child(r)
	r.position = me() + Vector3(0, 14, -10)
	z.node = r
	G.world.storm = maxf(G.world.storm, 0.35)
	later(z.dur, func(): if G.director.boss == null: G.world.storm = 0.0)


func _c_worldtree(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	for o: Zone in zones:
		if o.kind == "tree":
			o.t = o.dur
	var z := _zone("tree", G.world.slide(me(), me() + G.player.face * 2.5, 0.8), 8.0 if lv < 4 else 11.0, 11.0 if lv < 2 else 15.0, 30.0 * m)
	z.node = _model("worldtree")
	z.node.position = Vector3(z.pos.x, G.world.ground(z.pos.x, z.pos.z), z.pos.z)
	z.node.scale = Vector3.ONE * 0.02
	create_tween().tween_property(z.node, "scale", Vector3.ONE * 1.15, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	z.tele = G.fx.tele(4, z.pos, Vector3.FORWARD, Vector2.ONE * z.r * 2.0, Color("9dfc9a"))
	G.fx.explosion(z.node.position, Color("9dfc9a"), 6.0)
	area(z.pos, z.r * 0.6, 50.0 * m, "worldtree", {"push": 5.0})


func _c_phoenix(m: float, _q: float, aim: Vector3, lv: int) -> void:
	G.player.reborn_t = 20.0 if lv < 5 else 40.0
	for k in (2 if lv >= 4 else 1):
		later(k * 1.3, func():
			var d := aim if k == 0 else -aim
			var z := _zone("phoenix", me() - d * 14.0, 4.2 if lv < 2 else 5.8, 1.5, 135.0 * m)
			z.dir = d
			var r := Rig.make("phoenix")
			r.scale = Vector3.ONE * (1.7 if lv < 2 else 2.2)
			add_child(r)
			r.position = z.pos + Vector3(0, 6, 0)
			r.rotation.y = atan2(d.x, d.z)
			z.node = r
			Sfx.play("roar", -2.0, 1.6))


func _c_blacksun(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var z := _zone("blacksun", crowd(20.0, 8.0), 9.0 if lv < 2 else 12.0, 4.6, 17.0 * m)
	z.tele = G.fx.tele(4, z.pos, Vector3.FORWARD, Vector2.ONE * z.r * 2.0, Color("ff6ad5"))
	z.q = 0.26 if lv < 3 else 0.18
	G.world.storm = 1.0
	later(z.dur, func(): if G.director.boss == null: G.world.storm = 0.0)


# ---------------------------------------------------------------- duets
func _duet(d: String, m: float, aim: Vector3) -> void:
	var p := G.player.position
	match d:
		"flashfire":
			for i in 14:
				var v := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 14.0)
				shoot(p + Vector3(0, 1.1, 0) + v * 0.6, v, 25.0, 17.0 * m, "ember", {"life": 0.7, "size": 1.2, "pierce": 1})
		"blizzard":
			for z: Zone in zones:
				if z.kind == "gale" and not z.burning:
					_zone("blizzard", z.pos, z.r, z.dur, 8.0 * m).node = null
					break
		"cataclysm":
			var c := crowd(20.0, 5.0)
			for i in 4:
				var q := c + Vector3(cos(i * 1.57), 0, sin(i * 1.57)) * 5.5
				later(0.4 + i * 0.22, func(): _meteor(q, 3.6, 55.0 * m, 0.7, true))
		"thunderdrop":
			_drop_storm = m
		"razorwind":
			_blades(m * 0.8, 8, 8.0, 2.0)
		"spring":
			_c_serpent(m * 0.8, 1.0, aim, 2)
			G.player.regen_t = 6.0
			G.player.regen_rate = P.max_hp() * 0.03
		"cage":
			_crown(p, m)
		"anchor":
			for i in 2:
				later(0.1 + i * 0.2, func(): _spike_ring(p, 3.0 + i * 2.5, 12 + i * 6, 34.0 * m, "stone", {"stun": 1.2, "poise": 10.0}))
		"skyfall":
			for i in 6:
				later(0.3 + i * 0.35, func():
					var e := nearest(G.player.position, 14.0)
					_meteor(e.position if e else G.player.position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), 3.0, 40.0 * m, 0.5, false))
		"permafrost":
			for e: Enemy in G.director.enemies.duplicate():
				if not e.dead and G.dist(e.position, p) < 9.0:
					for i in 4:
						if not e.dead:
							e.damage(7.0 * m, "frost", {"quiet": i > 0})
			G.fx.explosion(p, Color("dff8ff"), 9.0)
			G.fx.burst(p, Color("dff8ff"), 30, 14.0, 0.6, 0.9, Fx.SHARD, 14.0, 0.4)
		"kaleidoscope":
			for i in 7:
				var z := _zone("prism", p, 13.0, 2.0, 7.0 * m)
				z.dir = aim.rotated(Vector3.UP, (i + 1) * TAU / 8.0)
				z.fell = 99.0
		"minefield":
			_mines(m, 7, 7.5)
		"undertow":
			later(0.45, func(): _c_tide(m * 0.7, 1.0, -aim, 1))
		"twilight":
			for e: Enemy in G.director.enemies.duplicate():
				if not e.dead and not e.hidden and G.dist(e.position, p) < 22.0:
					G.fx.beam(e.position + Vector3(4, 16, -3), e.position, Color("fff0b0"), 1.4, 0.4)
					G.fx.explosion(e.position, Color("ffe9a0"), 3.0)
					e.damage(80.0 * m, "star", {"stun": 0.8})
			G.fx.add_shake(0.7)


func _crown(p: Vector3, m: float) -> void:
	for i in 9:
		var a := i * TAU / 9.0
		var q := p + Vector3(cos(a), 0, sin(a)) * 5.5
		G.fx.beam(q + Vector3(0, 11, 0), q, Color("ffe95c"), 0.8, 0.3, 0.6)
	area(p, 7.5, 44.0 * m, "storm", {"stun": 1.3})
	G.fx.explosion(p, Color("ffe95c"), 7.0)
	G.fx.add_shake(0.6)
	Sfx.play("storm")


# ---------------------------------------------------------------- per frame
func _more_zones(z: Zone, dt: float, gy: float) -> void:
	var pl := G.player
	var up := Vector3(0, 1.1, 0)
	match z.kind:
		"afterimage":
			if G.dist(z.dir, pl.position) > 0.9:
				z.dir = pl.position
				G.fx.p(Fx.GLOW, pl.position + up, Vector3.ZERO, 1.7, 0.6, 0.4, Color(1.0, 0.92, 0.4, 0.5))
				area(pl.position, z.r, z.dmg, "haste", {"quiet": true, "burn": true})
			for k in cds:
				cds[k] = maxf(cds[k] - dt * (0.5 if P.spell_lv("haste") < 3 else 1.0), 0.0)
		"hooked":
			var e = z.hurt.e
			if is_instance_valid(e) and not e.dead:
				var goal: Vector3 = pl.position + pl.face * 1.9 + z.hurt.off * 0.4
				var p: Vector3 = z.dir.lerp(goal, smoothstep(0.0, 1.0, z.t / z.dur))
				e.position = G.world.slide(e.position, p, 0.4)
				if randf() < 0.6:
					G.fx.beam(pl.position + up, e.position + up, Color("8fdc6a"), 0.22, 0.07, 0.15)
		"echo":
			z.node.update(dt, 0.0)
			G.fx.p(Fx.GLOW, z.pos + Vector3(randf_range(-.5, .5), 0.1, randf_range(-.5, .5)), Vector3(0, 2, 0), 0.4, 0.0, 0.8, Color("b9a4ff"))
			if P.spell_lv("recall") >= 5 and z.tick <= 0.0:
				z.tick = 1.2
				var e := nearest(z.pos, 14.0)
				if e:
					var d := G.dir_to(z.pos, e.position)
					z.node.rotation.y = atan2(d.x, d.z)
					z.node.play("thrust")
					shoot(z.pos + up + d * 0.6, d, 25.0, z.dmg, "ember", {"life": 0.8, "size": 1.2})
		"wings":
			if pl.fly_t <= 0.0:
				z.t = z.dur
				return
			z.pos = pl.position
			var w: Rig = z.nodes[0]
			w.position = pl.position + Vector3(0, 0.15, 0) - pl.face * 0.25
			w.rotation.y = pl.rig.rotation.y
			w.animate("fly", dt, 6.0)
			for i in 2:
				G.fx.p(Fx.GLOW, pl.position + Vector3(randf_range(-1.6, 1.6), 0.9, 0) - pl.face * 0.6, Vector3(0, -1.5, 0) - pl.vel * 0.1, 0.9, 0.1, 0.6, Color("ff9a3d") if i else Color("ffd25a"))
			if z.tick <= 0.0:
				z.tick = 0.22
				if G.world.height(z.pos.x, z.pos.z) > 0.0:
					fire_patch(z.pos, 1.5, 1.6, 6.0)
				area(z.pos, z.r, z.dmg, "flight", {"quiet": true})
		"blades":
			z.pos = pl.position
			var spin := G.now * 5.2 * z.q
			var n := z.nodes.size()
			for i in n:
				var a := spin + i * TAU / n
				var o := Vector3(cos(a), 0, sin(a)) * (z.r * minf(z.t * 4.0, 1.0))
				var b: Node3D = z.nodes[i]
				b.position = pl.position + o + Vector3(0, 1.05 + sin(G.now * 4.0 + i) * 0.12, 0)
				b.rotation = Vector3(0, -a, 0)
				if randf() < 0.35:
					G.fx.p(Fx.GLOW, b.position, Vector3.ZERO, 0.7, 0.1, 0.25, Color(0.5, 0.95, 0.88, 0.6))
			for s: Shot in shots:
				if s.hostile and s.parry and G.dist(s.pos, z.pos) < z.r + 0.4 and randf() < dt * 14.0:
					s.life = 0.0
					G.fx.impact(s.pos, Color("7ff0e0"), 0.8)
			if z.tick <= 0.0:
				z.tick = 0.30 / z.q
				for e: Enemy in G.director.enemies.duplicate():
					var d := G.dist(e.position, z.pos)
					if not e.dead and d < z.r + e.radius + 0.7:
						e.damage(z.dmg * n / 3.0 * 0.5, "blades", {"quiet": randf() < 0.5})
			if z.t >= z.dur and z.n >= 0 and P.spell_lv("blades") >= 5:
				for i in n:
					var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / n)
					shoot(z.pos + up + d, d, 24.0, z.dmg * 3.0, "blades", {"life": 1.2, "pierce": 3, "homing": 4.0, "size": 1.2, "kind": Fx.SHARD})
		"prism":
			z.pos = pl.position if z.fell == 0.0 or z.fell != 99.0 else z.pos
			var foe := nearest(z.pos, z.r + 3.0)
			if foe and z.fell != 99.0:
				z.dir = z.dir.slerp(G.dir_to(z.pos, foe.position).rotated(Vector3.UP, z.fell), minf(dt * 3.2, 1.0)).normalized()
			elif z.fell == 99.0:
				z.dir = z.dir.rotated(Vector3.UP, dt * 0.9)
			if z.fell == 0.0:
				pl.face = z.dir
				if pl.rig.act != "thrust" or pl.rig.act_t > 0.5:
					pl.rig.act = "thrust"
					pl.rig.act_t = 0.35
			var side := z.dir.rotated(Vector3.UP, PI / 2)
			var o := z.pos + Vector3(0, 1.2, 0) + z.dir * 0.8
			for i in 6:
				var w := (i - 2.5) * 0.20 * (1.0 + sin(G.now * 9.0 + i) * 0.3)
				# drawn in overlapping lengths, because a single streak fades toward its ends
				var a0 := o + side * w * 0.3
				var a1 := o + z.dir * z.r + side * w * 2.2
				for k in 4:
					G.fx.beam(a0.lerp(a1, maxf(k * 0.25 - 0.14, -0.05)), a0.lerp(a1, k * 0.25 + 0.36), Color(RAINBOW[i], 0.6), 0.24, 0.05)
			G.fx.p(Fx.STAR, o + z.dir * randf() * z.r, Vector3(0, 1, 0), 0.9, 0.0, 0.3, RAINBOW.pick_random())
			if z.tick <= 0.0:
				z.tick = 0.15
				for e: Enemy in G.director.enemies.duplicate():
					var rel := G.flat(e.position - z.pos)
					var along := rel.dot(z.dir)
					if not e.dead and along > 0.0 and along < z.r and (rel - z.dir * along).length() < 0.9 + e.radius:
						e.damage(z.dmg, "prism", {"quiet": randf() < 0.6})
						if P.spell_lv("prism") >= 5 and not e.dead and randf() < 0.12:
							e.damage(z.dmg, ["ember", "frost", "storm"].pick_random(), {})
		"mirror":
			var goal := pl.position + z.dir * 2.4
			var gap := G.dist(z.pos, goal)
			var spd := clampf(gap * 4.0, 0.0, 14.0) if gap > 0.25 else 0.0
			z.pos = G.world.slide(z.pos, z.pos + G.dir_to(z.pos, goal) * spd * dt, 0.4)
			z.node.position = Vector3(z.pos.x, gy, z.pos.z)
			if spd > 1.5:
				var d := G.dir_to(z.pos, goal)
				z.node.rotation.y = lerp_angle(z.node.rotation.y, atan2(d.x, d.z), minf(dt * 9.0, 1.0))
			z.node.update(dt, spd)
			if randf() < 0.2:
				G.fx.p(Fx.STAR, z.node.position + Vector3(randf_range(-.5, .5), randf() * 2.0, 0), Vector3(0, 0.6, 0), 0.5, 0.0, 0.5, Color("dfe8ff"))
			if z.t >= z.dur:
				G.fx.burst(z.node.position + up, Color("dfe8ff"), 22, 8.0, 0.5, 0.7, Fx.SHARD, 10.0, 0.6)
		"venom":
			for i in 2:
				var a := randf() * TAU
				var rr := sqrt(randf()) * z.r
				G.fx.p(Fx.SMOKE, Vector3(z.pos.x + cos(a) * rr, gy + 0.3, z.pos.z + sin(a) * rr), Vector3(0, 0.9, 0), 0.7, 1.7, 0.9, Color(0.66, 0.86, 0.22, 0.42), 0.0, 0.5, 0.25)
			if z.tick <= 0.0:
				z.tick = 0.5
				area(z.pos, z.r, z.dmg, "venom", {"quiet": true})
		"blizzard":
			for i in 3:
				var a := G.now * 8.0 + randf() * TAU
				var rr := z.r * randf()
				G.fx.p(Fx.SHARD, Vector3(z.pos.x + cos(a) * rr, gy + randf() * 3.0, z.pos.z + sin(a) * rr), Vector3(-sin(a), 0.1, cos(a)) * 9.0, 0.4, 0.1, 0.35, Color("dff8ff"), 0.0, 0.5, 0.5)
			if z.tick <= 0.0:
				z.tick = 0.4
				area(z.pos, z.r, z.dmg, "frost", {"quiet": true})
		"mine":
			z.node.rotation.y += dt * 0.8
			if z.t > 0.5:
				if randf() < 0.08:
					G.fx.p(Fx.GLOW, z.node.position + Vector3(0, 0.3, 0), Vector3(0, 1.2, 0), 0.6, 0.0, 0.7, Color("d08bff"))
				for e: Enemy in G.director.enemies:
					if not e.dead and not e.hidden and G.dist(e.position, z.pos) < 1.7 + e.radius:
						_pop(z)
						break
		"thunderbird":
			var a := G.now * 1.5
			var c := pl.position + Vector3(cos(a) * z.r, 2.6 + sin(a * 2.0) * 0.5, sin(a) * z.r * 0.7 - 1.5)
			var leave := smoothstep(z.dur - 0.9, z.dur, z.t)
			c.y += leave * 14.0
			var was := z.node.position
			z.node.position = was.lerp(c, minf(dt * 4.0, 1.0))
			var v := c - was
			z.node.rotation.y = lerp_angle(z.node.rotation.y, atan2(v.x, v.z), minf(dt * 6.0, 1.0))
			z.node.rotation.z = -0.35
			z.node.animate("fly", dt, 5.0)
			G.fx.p(Fx.STREAK, z.node.position + Vector3(randf_range(-2, 2), 1.4, randf_range(-1, 1)), Vector3(randf_range(-3, 3), -4, randf_range(-3, 3)), 0.3, 0.0, 0.25, Color("ffe95c"), 0.0, 0.0, 1.0, 5.0)
			if z.tick <= 0.0 and leave <= 0.0:
				z.tick = 0.75 if P.spell_lv("thunderbird") < 3 else 0.5
				var e := nearest(pl.position, 20.0)
				if e:
					var hit := [e]
					G.fx.beam(z.node.position + Vector3(0, 1.4, 0), e.position + Vector3(0, 0.6, 0), Color("ffe95c"), 1.1, 0.28, 0.8)
					G.fx.explosion(e.position, Color("ffe95c"), 2.2)
					Sfx.play("storm", -7.0, 1.2)
					var from := e.position
					e.damage(z.dmg, "thunderbird", {"stun": 0.3})
					if P.spell_lv("thunderbird") >= 5:
						for i in 2:
							var o := nearest(from, 9.0, hit)
							if o:
								hit.append(o)
								G.fx.beam(from + up, o.position + up, Color("ffe95c"), 0.6, 0.22, 0.5)
								o.damage(z.dmg * 0.6, "thunderbird")
		"tree":
			G.fx.tele_set(z.tele, G.now * 0.35)
			var a := randf() * TAU
			var rr := sqrt(randf()) * z.r
			G.fx.p(Fx.LEAF, Vector3(z.pos.x + cos(a) * rr, gy + 5.0, z.pos.z + sin(a) * rr), Vector3(randf_range(-1, 1), -1.5, 0), 0.3, 0.3, 1.8, Color("b8ff9a"), 0.6, 0.5, 0.6)
			if G.dist(pl.position, z.pos) < z.r:
				pl.hp = minf(pl.hp + P.max_hp() * (0.035 if P.spell_lv("worldtree") < 3 else 0.055) * dt, P.max_hp())
			for e: Enemy in G.director.enemies:
				if not e.dead and G.dist(e.position, z.pos) < z.r:
					e.root_t = 0.3
			if P.spell_lv("worldtree") >= 5:
				for s: Shot in shots:
					if s.hostile and G.dist(s.pos, z.pos) < z.r:
						s.life = 0.0
			if z.tick <= 0.0 and z.t > 0.9:
				z.tick = 0.45
				var e := nearest(z.pos, z.r + 2.0)
				if e:
					var p := e.position
					G.fx.p(Fx.GLOW, Vector3(p.x, gy + 5.0, p.z), Vector3(0, -14, 0), 1.2, 1.0, 0.33, Color("ffe27a"))
					later(0.33, func():
						G.fx.explosion(p, Color("c8ff8a"), 2.0)
						area(p, 2.2, z.dmg, "worldtree", {}))
			if z.t > z.dur - 0.5:
				z.node.scale = Vector3.ONE * 1.15 * maxf((z.dur - z.t) / 0.5, 0.02)
		"phoenix":
			z.pos += z.dir * 24.0 * dt
			var k := z.t / z.dur
			z.node.position = Vector3(z.pos.x, maxf(gy, 0.0) + lerpf(6.0, 0.4, sin(k * PI)), z.pos.z)
			z.node.animate("fly", dt, 9.0)
			var side := z.dir.rotated(Vector3.UP, PI / 2)
			for i in 3:
				G.fx.p(Fx.GLOW, z.node.position + side * randf_range(-z.r, z.r) + Vector3(0, 1.4, 0), -z.dir * 5.0 + Vector3(0, randf_range(0, 3), 0), 1.3, 0.1, 0.42, [Color("ff7a2f"), Color("ffc24a"), Color("fff0b0")][i % 3])
			for e: Enemy in G.director.enemies.duplicate():
				var rel := G.flat(e.position - z.pos)
				if not e.dead and absf(rel.dot(z.dir)) < 2.2 + e.radius and absf(rel.dot(side)) < z.r + e.radius:
					e.damage(z.dmg, "phoenix", {"once": "p%d" % z.get_instance_id(), "stun": 0.8})
					e.push(z.dir * 9.0)
			if z.tick <= 0.0:
				z.tick = 0.16
				fire_patch(z.pos, 3.0, 3.0, 12.0)
			if P.spell_lv("phoenix") >= 3 and z.n == 0 and G.dist(z.pos, pl.position) < 5.0:
				z.n = 1
				pl.heal(P.max_hp() * 0.3)
		"blacksun":
			var fall := smoothstep(z.dur - 0.45, z.dur, z.t)
			var c := Vector3(z.pos.x, gy + lerpf(4.6, 0.8, fall), z.pos.z)
			var s0 := (1.4 + minf(z.t, 1.0) * 2.0)
			G.fx.tele_set(z.tele, -G.now)
			for i in 3:
				G.fx.p(Fx.SMOKE, c, Vector3.ZERO, s0 * 1.5, s0 * 1.5, 0.09, Color(0.03, 0.0, 0.06, 1.0), 0.0, 0.0, 0.0)
			G.fx.p(Fx.RING, c, Vector3.ZERO, s0 * 1.9, s0 * 2.2, 0.12, Color("ff8fe0"))
			G.fx.p(Fx.GLOW, c, Vector3.ZERO, s0 * 3.0, s0 * 2.6, 0.08, Color(1.0, 0.35, 0.8, 0.35))
			for i in 3:
				var a := randf() * TAU
				var q := Vector3(z.pos.x + cos(a) * z.r * randf(), gy + 0.3, z.pos.z + sin(a) * z.r * randf())
				G.fx.p(Fx.STREAK, q, (c - q) * 1.9, 0.18, 0.02, 0.5, Color("ff6ad5"), 0.0, 0.0, 1.0, 7.0)
			for e: Enemy in G.director.enemies:
				if not e.dead and G.dist(e.position, z.pos) < z.r:
					e.pull(G.dir_to(e.position, z.pos) * 4.0 * dt)
			if z.tick <= 0.0:
				z.tick = z.q
				var n := area(z.pos, z.r, z.dmg, "blacksun", {"quiet": true})
				if n > 0 and P.spell_lv("blacksun") >= 4:
					pl.heal(minf(P.max_hp() * 0.012 * n, P.max_hp() * 0.05), false)
			if z.t >= z.dur:
				G.fx.explosion(c, Color("ff6ad5"), z.r)
				G.fx.burst(c, Color("ffb0f0"), 40, 24.0, 0.8, 0.9, Fx.STREAK, 4.0)
				G.fx.add_shake(1.0)
				G.main.hitstop(0.16)
				Sfx.play("boom", 2.0, 0.6)
				area(z.pos, z.r, z.dmg * 11.0 * (1.5 if P.spell_lv("blacksun") >= 5 else 1.0), "blacksun", {"push": 12.0, "stun": 1.2})
