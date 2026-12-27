class_name Spells
extends Node3D
## What every sigil does: shots, zones, reactions.

class Shot:
	var pos: Vector3
	var vel: Vector3
	var dmg: float
	var r := 0.5
	var life := 1.5
	var el := ""
	var spell := ""
	var hostile := false
	var parry := true
	var pierce := 0
	var homing := 0.0
	var target: Enemy
	var hit := []
	var col := Color.WHITE
	var size := 0.9
	var boom := 0.0
	var src: Enemy
	var opts := {}
	var bounce := 0
	var kind := 0
	var grow := 0.0

class Zone:
	var kind := ""
	var pos: Vector3
	var r := 3.0
	var t := 0.0
	var dur := 3.0
	var tick := 0.0
	var dmg := 0.0
	var burning := false
	var q := 1.0
	var tele: MeshInstance3D
	var fell := 0.0
	var node: Node3D
	var dir := Vector3.FORWARD

var shots: Array[Shot] = []
var zones: Array[Zone] = []
var cds := {}
var time_t := 0.0
var resonant := 0
var _later: Array = []          # [time, Callable]
var _spikes: MultiMeshInstance3D
var _spike_data: Array = []


func _ready() -> void:
	_spikes = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ModelLib.mesh("spike")
	mm.instance_count = 60
	mm.visible_instance_count = 0
	_spikes.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/actor.gdshader")
	_spikes.material_override = m
	_spikes.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
	add_child(_spikes)


func clear() -> void:
	shots.clear()
	_later.clear()
	for z: Zone in zones:
		G.fx.tele_free(z.tele)
		if z.node:
			z.node.queue_free()
	zones.clear()
	time_t = 0.0


func later(t: float, f: Callable) -> void:
	_later.append([G.now + t, f])


func cost(id: String) -> float:
	if id == "ember" and P.has_relic("copper_quill"):
		return 0.0
	return DB.SPELLS[id].mana


func ready_state(id: String) -> String:
	if float(cds.get(id, 0.0)) > 0.0:
		return "cd"
	if G.player.mana < cost(id):
		return "mana"
	return ""


## Casts a drawn sigil. q is drawing quality 0..1.
func cast(id: String, q: float, dir2: Vector2, resonance: bool, free := false) -> void:
	var pl := G.player
	var s: Dictionary = DB.SPELLS[id]
	var lv := P.spell_lv(id)
	if not free:
		var c := cost(id)
		if resonance:
			resonant += 1
			if P.has_relic("tuningfork") and resonant % 3 == 0:
				c = 0.0
		pl.mana -= c
		cds[id] = s.cd * P.cd_mult() * (0.5 if P.staff == "firstword" and id in DB.GRAND else 1.0)
		if P.staff == "voidthorn" and pl.hp > 3.0:
			pl.hp -= 2.0
	var grade := Recognizer.grade(q)
	var mult: float = {"Rough": 0.65, "Good": 1.0, "Great": 1.25, "Perfect": 1.6}[grade]
	if grade == "Perfect":
		mult *= 1.0 + P.boon("artist") * 0.2
	mult *= 1.0 + pl.chain * (0.23 if P.staff == "baton" else 0.14)
	mult *= 1.0 + (lv - 1) * 0.16
	mult *= P.power()
	if P.has_relic("sunstone") and s.el == "fire":
		mult *= 1.3
	if P.staff == "emberwood" and s.el == "fire":
		mult *= 1.25
	if P.staff == "firstword" and id in DB.GRAND:
		mult *= 1.4
	if pl.mask_ready:
		mult *= 1.4
		pl.mask_ready = false
	if P.boon("laststand") > 0 and pl.hp < P.max_hp() * 0.3:
		mult *= 1.0 + 0.35 * P.boon("laststand")
	pl.rig.cast = 1.0
	var aim := _aim(id, dir2)
	if aim.length_squared() > 0.1:
		pl.face = aim
	G.fx.p(Fx.GLOW, pl.staff_node.global_position + Vector3(0, 0.8, 0), Vector3.ZERO, 1.6, 0.3, 0.3, DB.STAVES[P.staff].col)
	G.fx.p(Fx.STAR, pl.position + Vector3(0, 1.7, 0) + pl.face * 0.4, Vector3.ZERO, 2.2, 0.4, 0.25, s.color)
	Sfx.play({"tide": "gale", "guardian": "stone", "dragon": "meteor", "nova": "star"}.get(id, id), 0.0, 1.0 + pl.chain * 0.03)
	call("_c_" + id, mult, q, aim, lv)
	if not free and grade == "Perfect" and P.has_relic("firstword"):
		later(0.28, func(): cast(id, q, dir2, false, true))


func _aim(id: String, dir2: Vector2) -> Vector3:
	var pl := G.player
	var want := Vector3(dir2.x, 0, dir2.y).normalized() if id == "ember" else Vector3.ZERO
	var best: Enemy = null
	var bs := 1e9
	for e: Enemy in G.director.enemies:
		if e.dead or e.hidden:
			continue
		var d := G.dist(e.position, pl.position)
		if d > 24.0:
			continue
		var score := d
		if id == "ember":
			var a := want.angle_to(G.dir_to(pl.position, e.position))
			if a > 0.62:
				continue
			score = d * 0.35 + a * 14.0
		if score < bs:
			bs = score
			best = e
	if best:
		var lead := best.vel * (G.dist(best.position, pl.position) / 26.0) if id == "ember" else Vector3.ZERO
		return G.dir_to(pl.position, best.position + lead)
	return want if id == "ember" else pl.face


func nearest(pos: Vector3, rng := 22.0, skip := []) -> Enemy:
	var best: Enemy = null
	var bd := rng
	for e: Enemy in G.director.enemies:
		if e.dead or e.hidden or e in skip:
			continue
		var d := G.dist(e.position, pos)
		if d < bd:
			bd = d
			best = e
	return best


## Where a crowd is thickest within reach.
func crowd(reach := 18.0, rad := 5.0) -> Vector3:
	var best := G.player.position + G.player.face * 7.0
	var bn := 0.0
	for e: Enemy in G.director.enemies:
		if e.dead or e.hidden or G.dist(e.position, G.player.position) > reach:
			continue
		var c := 0.0
		for o: Enemy in G.director.enemies:
			if not o.dead and G.dist(o.position, e.position) < rad:
				c += 3.0 if o.is_boss() else 1.0
		c -= G.dist(e.position, G.player.position) * 0.02
		if c > bn:
			bn = c
			best = e.position
	return best


func area(pos: Vector3, r: float, dmg: float, spell: String, o := {}) -> int:
	var c := 0
	for e: Enemy in G.director.enemies.duplicate():
		if not e.dead and G.dist(e.position, pos) < r + e.radius:
			e.damage(dmg, spell, o)
			if o.has("push") and not e.dead:
				e.push(G.dir_to(pos, e.position) * o.push)
			c += 1
	return c


func shoot(pos: Vector3, dir: Vector3, spd: float, dmg: float, spell: String, o := {}) -> Shot:
	var s := Shot.new()
	s.pos = pos
	s.vel = dir * spd
	s.dmg = dmg
	s.spell = spell
	if spell != "" and DB.SPELLS.has(spell):
		s.el = DB.SPELLS[spell].el
		s.col = DB.SPELLS[spell].color
	for k in o:
		s.set(k, o[k])
	shots.append(s)
	return s


# ---------------------------------------------------------------- the twelve
func _c_ember(m: float, _q: float, aim: Vector3, lv: int) -> void:
	var n := 3 if lv >= 3 else 1
	for i in n:
		var a := (i - (n - 1) / 2.0) * 0.2
		var d := aim.rotated(Vector3.UP, a)
		shoot(G.player.position + Vector3(0, 1.2, 0) + d * 0.7, d, 27.0, 15.0 * m * (0.6 if n > 1 else 1.0), "ember",
			{"life": 1.0 if lv >= 2 else 0.8, "pierce": 1 if lv >= 2 else 0, "size": 1.3, "boom": 2.2 if lv >= 5 else 0.0, "homing": 3.5 if P.staff == "emberwood" else 0.0})


func _c_frost(m: float, q: float, aim: Vector3, lv: int) -> void:
	var fan := func():
		var n := 9 if lv >= 2 else 7
		for i in n:
			var a := (i - (n - 1) / 2.0) * 0.11
			var d := aim.rotated(Vector3.UP, a)
			shoot(G.player.position + Vector3(0, 1.1, 0) + d * 0.6, d, 22.0 + randf() * 3.0, 9.0 * m, "frost", {"life": 0.62, "size": 0.75, "kind": Fx.SHARD, "bounce": 1 if lv >= 3 else 0})
	fan.call()
	if lv >= 5:
		later(0.22, fan)


func _c_gale(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var z := Zone.new()
	z.kind = "gale"
	z.pos = crowd(17.0, 6.0)
	z.r = 5.2 if lv < 2 else 6.6
	z.dur = 2.8 if lv < 3 else 4.0
	z.dmg = 5.0 * m
	zones.append(z)


func _c_stone(m: float, _q: float, aim: Vector3, lv: int) -> void:
	var o := G.player.position
	for rep in (2 if lv >= 5 else 1):
		for k in (3 if lv >= 4 else 1):
			var d := aim.rotated(Vector3.UP, [0.0, 0.42, -0.42][k])
			for i in (7 if lv < 2 else 9):
				var p := o + d * (2.0 + i * 1.65)
				later(i * 0.045 + rep * 0.5, func():
					_spike(p, d)
					area(p, 1.15, 26.0 * m * (0.6 if rep > 0 else 1.0), "stone", {"stun": 0.9 if lv < 3 else 1.5, "once": "s%d%d%d" % [G.main.cast_no, rep, k]}))
	G.fx.add_shake(0.3)


func _spike(p: Vector3, d: Vector3) -> void:
	p.y = G.world.ground(p.x, p.z)
	_spike_data.append({"p": p, "t": 0.0, "a": randf() * TAU, "s": randf_range(0.9, 1.3), "d": d})
	if _spike_data.size() > 60:
		_spike_data.pop_front()
	G.fx.burst(p, Color("c9a87c"), 5, 5.0, 0.3, 0.5, Fx.SHARD, 14.0, 0.0)


func _c_storm(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var bolt := func():
		var jumps := 4 + (2 if lv >= 2 else 0) + (2 if lv >= 4 else 0) + P.boon("chain")
		var from := G.player.position + Vector3(0, 1.9, 0)
		var cur := nearest(G.player.position, 17.0)
		var hit := []
		if cur == null:
			G.fx.beam(from, from + G.player.face * 9.0, Color("ffe95c"), 0.5, 0.2, 0.7)
		while cur and jumps > 0:
			var to := cur.position + Vector3(0, cur.height * 0.5, 0)
			G.fx.beam(from, to, Color("ffe95c"), 0.55, 0.22, 0.55)
			G.fx.impact(to, Color("fff3a0"), 1.0)
			hit.append(cur)
			var cold := cur.chill > 0 or cur.freeze_t > 0.0
			var pos := cur.position
			cur.damage(23.0 * m, "storm", {"stun": 0.5 if lv >= 3 else 0.0})
			if not cold:
				jumps -= 1
			from = to
			cur = nearest(pos, 12.0 if cold else 8.0, hit)
	bolt.call()
	if lv >= 5:
		later(0.45, bolt)


func _c_mend(m: float, q: float, _aim_d: Vector3, lv: int) -> void:
	var pl := G.player
	pl.heal(P.max_hp() * (0.2 + 0.16 * q) * (1.25 if lv >= 2 else 1.0) * (1.4 if P.staff == "heartwood" else 1.0))
	if lv >= 3:
		pl.regen_t = 6.0
		pl.regen_rate = P.max_hp() * 0.03
	if lv >= 4:
		pl.shield = 1
	if lv >= 5:
		area(pl.position, 6.0, 40.0 * m, "mend", {"push": 6.0})
	G.fx.ring(pl.position + Vector3(0, 0.6, 0), Color("ff9dbb"), 0.5, 4.0, 0.6)
	for i in 18:
		var a := i / 18.0 * TAU
		G.fx.p(Fx.GLOW, pl.position + Vector3(cos(a) * 1.4, 0.2, sin(a) * 1.4), Vector3(0, 3.0 + randf() * 2.0, 0), 0.5, 0.0, 0.9, Color("ff9dbb"), 0.0, 1.0)


func _c_serpent(m: float, _q: float, aim: Vector3, lv: int) -> void:
	var n := 3 + (1 if lv >= 2 else 0) + (2 if lv >= 4 else 0)
	for i in n:
		var d := aim.rotated(Vector3.UP, (i - (n - 1) / 2.0) * 0.75)
		shoot(G.player.position + Vector3(0, 1.4, 0), d, 13.0, 20.0 * m, "serpent", {"life": 3.6, "homing": 7.0, "pierce": 1 if lv >= 3 else 0, "size": 1.25, "opts": {"heal": 1.5 if lv >= 5 else 0.0}})


func _c_ward(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var z := Zone.new()
	z.kind = "ward"
	z.pos = G.player.position
	z.r = 3.6 if lv < 4 else 5.0
	z.dur = 5.0 if lv < 2 else 7.0
	z.dmg = 30.0 * m
	z.tele = G.fx.tele(4, z.pos, Vector3.FORWARD, Vector2.ONE * z.r * 2.0, Color("ffd98a"))
	zones.append(z)


func _c_meteor(m: float, q: float, _aim_d: Vector3, lv: int) -> void:
	var c := crowd(20.0, 5.0)
	_meteor(c, 4.4 if lv < 2 else 5.6, 92.0 * m, 0.95 if lv < 4 else 0.6, lv >= 3)
	if lv >= 5:
		for i in 2:
			var a := randf() * TAU
			var p := c + Vector3(cos(a), 0, sin(a)) * 5.0
			later(0.35 + i * 0.25, func(): _meteor(p, 3.0, 40.0 * m, 0.6, false))


func _meteor(p: Vector3, r: float, dmg: float, t: float, burn: bool) -> void:
	var z := Zone.new()
	z.kind = "meteor"
	z.pos = p
	z.r = r
	z.dur = t
	z.dmg = dmg
	z.burning = burn
	z.tele = G.fx.tele(0, p, Vector3.FORWARD, Vector2.ONE * r * 2.0, Color("ff8a3d"))
	var mi := MeshInstance3D.new()
	mi.mesh = ModelLib.mesh("meteor")
	mi.material_override = _spikes.material_override
	mi.scale = Vector3.ONE * r * 0.42
	add_child(mi)
	z.node = mi
	zones.append(z)


func _c_time(_m: float, q: float, _aim_d: Vector3, lv: int) -> void:
	time_t = 3.4 + q * 1.2 + (1.0 if lv >= 2 else 0.0) + (1.2 if lv >= 4 else 0.0)
	G.fx.ring(G.player.position + Vector3(0, 1, 0), Color("b9c4ff"), 1.0, 16.0, 0.7)
	G.hud.time_flash(time_t)


func _c_void(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var z := Zone.new()
	z.kind = "void"
	z.pos = crowd(18.0, 6.0)
	z.r = 6.5
	z.dur = 2.6 if lv < 4 else 3.8
	z.dmg = 78.0 * m
	z.q = 1.0 if lv < 2 else 1.6
	zones.append(z)


func _c_star(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var n := 13 + (5 if lv >= 2 else 0) + (5 if lv >= 4 else 0)
	for i in n:
		later(i * 0.13, func():
			var list := G.director.enemies.filter(func(e): return not e.dead and not e.hidden and G.dist(e.position, G.player.position) < 22.0)
			var p := G.player.position + Vector3(randf_range(-9, 9), 0, randf_range(-11, 5))
			if list.size() > 0 and randf() < 0.8:
				p = list.pick_random().position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
			G.fx.beam(p + Vector3(5, 16, -3), p + Vector3(0, 0.5, 0), Color("fff0b0"), 0.8, 0.3)
			G.fx.explosion(p, Color("ffe9a0"), 2.0)
			Sfx.play("hit", -4.0, 1.4)
			area(p, 2.5, 34.0 * m, "star", {"stun": 0.5 if lv >= 3 else 0.0})
			_eclipse(p, m)
			if lv >= 5 and randf() < 0.3:
				G.director.drop("mote", p, 1))


func _c_tide(m: float, _q: float, aim: Vector3, lv: int) -> void:
	for k in (2 if lv >= 4 else 1):
		later(k * 0.7, func():
			var z := Zone.new()
			z.kind = "tide"
			z.dir = aim
			z.pos = G.player.position - aim * 3.0
			z.r = 6.0 if lv < 2 else 8.0
			z.dur = 1.5
			z.dmg = 58.0 * m
			zones.append(z))
	G.fx.add_shake(0.4)


func _c_guardian(m: float, _q: float, aim: Vector3, lv: int) -> void:
	for k in (2 if lv >= 5 else 1):
		var z := Zone.new()
		z.kind = "guardian"
		z.pos = G.player.position + aim.rotated(Vector3.UP, k * 1.2 - 0.6) * 2.5
		z.dur = 13.0 if lv < 2 else 18.0
		z.dmg = 34.0 * m * (1.0 if lv < 3 else 1.35)
		var r := Rig.make("golem")
		r.scale = Vector3.ONE * 0.95
		r.set_tint(Color(1.3, 1.0, 0.6))
		add_child(r)
		z.node = r
		zones.append(z)
		G.fx.explosion(z.pos, Color("ffcf8a"), 3.0)


func _c_dragon(m: float, _q: float, aim: Vector3, lv: int) -> void:
	var z := Zone.new()
	z.kind = "dragon"
	z.dir = aim
	z.dur = 3.0
	z.r = 9.0 if lv < 2 else 12.0
	z.q = 0.5 if lv < 4 else 0.72
	z.dmg = 15.0 * m * (1.5 if lv >= 5 else 1.0)
	zones.append(z)
	Sfx.play("roar", 0.0, 1.2)


func _c_nova(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var z := Zone.new()
	z.kind = "nova"
	z.pos = G.player.position
	z.dur = 1.3 if lv < 4 else 0.7
	z.r = 14.0 if lv < 2 else 18.0
	z.dmg = 240.0 * m
	z.tele = G.fx.tele(4, z.pos, Vector3.FORWARD, Vector2.ONE * z.r * 2.0, Color("fff0b0"))
	zones.append(z)
	if lv >= 5:
		for k in cds:
			if k != "nova":
				cds[k] = 0.0


func fire_patch(p: Vector3, r: float, dur: float, dps: float) -> void:
	if zones.size() > 26:
		return
	var z := Zone.new()
	z.kind = "fire"
	z.pos = p
	z.r = r
	z.dur = dur
	z.dmg = dps * P.power()
	zones.append(z)


func _eclipse(p: Vector3, m: float) -> void:
	for z: Zone in zones:
		if z.kind == "void" and G.dist(z.pos, p) < z.r and not z.burning:
			z.burning = true
			z.dmg *= 2.2
			z.r *= 1.3
			react("eclipse", z.pos)


func react(id: String, pos: Vector3) -> float:
	P.found_reaction(id)
	G.fx.number(pos + Vector3(0, 3.0, 0), DB.REACTIONS[id].name.to_upper(), DB.REACTIONS[id].color, 1.35)
	if P.has_relic("mortar"):
		G.player.mana = minf(G.player.mana + 6.0, P.max_mana())
	return (1.0 + P.boon("react") * 0.3) * (1.5 if P.has_relic("mortar") else 1.0)


# ---------------------------------------------------------------- per frame
func update(dt: float) -> void:
	for k in cds:
		cds[k] = maxf(cds[k] - dt, 0.0)
	time_t = maxf(time_t - dt, 0.0)
	var i := _later.size() - 1
	while i >= 0:
		if G.now >= _later[i][0]:
			var f: Callable = _later[i][1]
			_later.remove_at(i)
			f.call()
			i = mini(i, _later.size())
		i -= 1
	G.fx.begin_orbs()
	_shots(dt)
	_zones(dt)
	G.director.draw_drops()
	G.fx.end_orbs()
	_update_spikes(dt)


func _update_spikes(dt: float) -> void:
	var mm := _spikes.multimesh
	var k := 0
	for s in _spike_data.duplicate():
		s.t += dt
		if s.t > 1.1:
			_spike_data.erase(s)
			continue
		var up := minf(s.t / 0.07, 1.0) * (1.0 - smoothstep(0.75, 1.1, s.t))
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, s.a).scaled(Vector3(s.s, maxf(up, 0.01) * s.s, s.s)), s.p))
		k += 1
	mm.visible_instance_count = k


func _shots(dt: float) -> void:
	var slow := 0.22 if time_t > 0.0 else 1.0
	for s: Shot in shots.duplicate():
		var d := dt * (slow if s.hostile else 1.0)
		s.life -= d
		if s.homing > 0.0:
			if s.target == null or not is_instance_valid(s.target) or s.target.dead or s.target.hidden:
				s.target = nearest(s.pos, 20.0, s.hit)
			if s.target:
				var want := (s.target.position + Vector3(0, s.target.height * 0.45, 0) - s.pos).normalized() * s.vel.length()
				s.vel = s.vel.lerp(want, minf(d * s.homing, 1.0)).normalized() * minf(s.vel.length() + d * 9.0, 24.0)
		s.pos += s.vel * d
		s.size += s.grow * d
		if s.homing <= 0.0:
			var gy := G.world.ground(s.pos.x, s.pos.z) + 1.1
			s.pos.y = lerpf(s.pos.y, gy, minf(d * 8.0, 1.0))
		var gone := s.life <= 0.0
		if s.hostile:
			gone = _hostile(s) or gone
		else:
			gone = _friendly(s) or gone
		if gone:
			shots.erase(s)
			if s.boom > 0.0:
				G.fx.explosion(s.pos, s.col, s.boom)
				area(s.pos, s.boom, s.dmg * 0.6, s.spell)
			continue
		G.fx.orb(s.pos, s.vel, s.col, s.size * 1.6, Fx.GLOW)
		if s.kind == Fx.SHARD:
			G.fx.orb(s.pos, s.vel, Color.WHITE, s.size * 0.6, Fx.SHARD)
		else:
			G.fx.orb(s.pos - s.vel.normalized() * s.size * 0.5, s.vel, s.col, s.size * 0.55, Fx.STREAK, 4.0)
		if randf() < 0.35 * G.fx.density:
			G.fx.p(Fx.GLOW, s.pos, Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)), s.size * 0.45, 0.0, 0.35, s.col)


func _friendly(s: Shot) -> bool:
	for z: Zone in zones:
		if z.kind == "gale" and s.el == "fire" and not z.burning and G.dist(z.pos, s.pos) < z.r * 0.6:
			z.burning = true
			z.dmg *= 2.6 * react("firestorm", z.pos)
			z.dur += 1.2
			Sfx.play("meteor", -8.0, 1.6)
			return true
	for e: Enemy in G.director.enemies:
		if e.dead or e.hidden or e in s.hit:
			continue
		if G.dist(e.position, s.pos) < e.radius + s.r:
			s.hit.append(e)
			e.damage(s.dmg, s.spell, s.opts)
			e.push(s.vel.normalized() * 1.6)
			G.fx.impact(s.pos, s.col, 0.9)
			if s.opts.get("heal", 0.0) > 0.0:
				G.player.heal(s.opts.heal)
			if s.bounce > 0:
				var nx := nearest(s.pos, 8.0, s.hit)
				if nx:
					s.bounce -= 1
					s.vel = G.dir_to(s.pos, nx.position) * s.vel.length()
					s.life = 0.5
					return false
			if s.pierce > 0:
				s.pierce -= 1
				return false
			return true
	return G.world.height(s.pos.x, s.pos.z) > s.pos.y + 1.5


func _hostile(s: Shot) -> bool:
	for z: Zone in zones:
		if z.kind == "ward" and G.dist(z.pos, s.pos) < z.r:
			_turn(s, 1.0)
			return false
		if z.kind == "void" and P.spell_lv("void") >= 5 and G.dist(z.pos, s.pos) < z.r:
			return true
	if G.dist(G.player.position, s.pos) < 0.5 + s.r:
		var r := G.player.hurt(s.dmg, null, s.parry)
		if r == "parry":
			_turn(s, 2.2)
			return false
		return r == "hit"
	return false


## Sends an enemy shot back.
func _turn(s: Shot, k: float) -> void:
	s.hostile = false
	s.col = Color("fff0b0")
	var t: Enemy = s.src if s.src and is_instance_valid(s.src) and not s.src.dead else nearest(s.pos)
	s.vel = (G.dir_to(s.pos, t.position) if t else -s.vel.normalized()) * maxf(s.vel.length() * 1.5, 18.0)
	s.dmg = s.dmg * 1.4 * k * P.power() * 0.6 + 10.0
	s.spell = "parry"
	s.life = 1.6
	s.hit.clear()
	G.fx.ring(s.pos, Color("fff0b0"), 0.3, 1.2, 0.2)


func _zones(dt: float) -> void:
	for z: Zone in zones.duplicate():
		z.t += dt
		z.tick -= dt
		var gy := G.world.ground(z.pos.x, z.pos.z)
		match z.kind:
			"gale":
				var col := Color("ff9a3d") if z.burning else Color("c6ffe0")
				if P.spell_lv("gale") >= 4:
					var e := nearest(z.pos, 12.0)
					if e:
						z.pos += G.dir_to(z.pos, e.position) * 2.4 * dt
				for i in 3:
					var a := G.now * 9.0 + i * 2.1 + randf()
					var h := randf() * 3.2
					var rr := z.r * (0.14 + h * 0.13)
					G.fx.p(Fx.STREAK, Vector3(z.pos.x + cos(a) * rr, gy + h + 0.2, z.pos.z + sin(a) * rr), Vector3(-sin(a), 0.25, cos(a)) * 9.0, 0.16, 0.05, 0.28, col, 0.0, 0.5, 1.0 if z.burning else 0.55, 8.0)
				for e: Enemy in G.director.enemies:
					var d := G.dist(e.position, z.pos)
					if not e.dead and d < z.r and d > 0.6:
						e.pull(G.dir_to(e.position, z.pos) * 7.0 * dt)
				if z.tick <= 0.0:
					z.tick = 0.35
					area(z.pos, z.r * 0.62, z.dmg, "gale", {"burn": z.burning, "quiet": true})
				if z.t >= z.dur and P.spell_lv("gale") >= 5:
					G.fx.explosion(z.pos, col, z.r)
					area(z.pos, z.r, z.dmg * 4.0, "gale", {"push": 14.0})
			"ward":
				G.fx.tele_set(z.tele, G.now * 0.8)
				if randf() < 0.6:
					var a := randf() * TAU
					G.fx.p(Fx.GLOW, z.pos + Vector3(cos(a) * z.r, gy - z.pos.y + 0.1, sin(a) * z.r), Vector3(-cos(a) * 1.2, 3.2, -sin(a) * 1.2), 0.45, 0.0, 0.9, Color("ffd98a"))
				if P.spell_lv("ward") >= 3 and G.dist(G.player.position, z.pos) < z.r:
					G.player.hp = minf(G.player.hp + P.max_hp() * 0.025 * dt, P.max_hp())
				if z.tick <= 0.0:
					z.tick = 0.6
					for e: Enemy in G.director.enemies.duplicate():
						if not e.dead and G.dist(e.position, z.pos) < z.r + e.radius:
							e.push(G.dir_to(z.pos, e.position) * 9.0)
							e.damage(z.dmg * 0.2, "ward", {"quiet": true})
				if z.t >= z.dur and P.spell_lv("ward") >= 5:
					G.fx.explosion(z.pos, Color("ffd98a"), z.r + 1.0)
					area(z.pos, z.r + 2.0, z.dmg * 2.0, "ward", {"push": 10.0})
			"meteor":
				var k := z.t / z.dur
				G.fx.tele_set(z.tele, k)
				z.node.position = Vector3(z.pos.x, gy, z.pos.z) + Vector3(7, 22, -5) * (1.0 - k)
				z.node.rotation += Vector3(5, 3, 2) * dt
				G.fx.p(Fx.GLOW, z.node.position, Vector3(randf_range(-1, 1), 2, randf_range(-1, 1)), z.r * 0.9, 0.2, 0.5, Color("ff7a2f"))
				if z.t >= z.dur:
					var p := Vector3(z.pos.x, gy, z.pos.z)
					G.fx.explosion(p, Color("ff7a2f"), z.r)
					G.fx.burst(p, Color("5a3a2c"), 12, 12.0, 0.6, 0.9, Fx.SHARD, 20.0, 0.0)
					G.fx.add_shake(0.8)
					Sfx.play("boom")
					area(z.pos, z.r, z.dmg, "meteor", {"push": 8.0, "stun": 0.5})
					_eclipse(z.pos, 1.0)
					if z.burning:
						fire_patch(z.pos, z.r * 0.8, 4.0, 12.0)
			"void":
				var c := Vector3(z.pos.x, gy + 1.4, z.pos.z)
				var col := Color("ffb0f0") if z.burning else Color("a060ff")
				G.fx.orb(c, Vector3.ZERO, col, 2.6 + sin(G.now * 9.0) * 0.3)
				for i in 2:
					var a := randf() * TAU
					var o := Vector3(cos(a), randf_range(-0.2, 0.5), sin(a)) * z.r * randf_range(0.6, 1.0)
					G.fx.p(Fx.STREAK, c + o, -o * 1.9 + Vector3(-sin(a), 0, cos(a)) * 3.0, 0.2, 0.03, 0.5, col, 0.0, 0.0, 1.0, 6.0)
				for e: Enemy in G.director.enemies:
					var d := G.dist(e.position, z.pos)
					if not e.dead and d < z.r and d > 0.4:
						e.pull(G.dir_to(e.position, z.pos) * 10.0 * z.q * dt)
				if z.tick <= 0.0:
					z.tick = 0.3
					area(z.pos, z.r * 0.5, z.dmg * 0.07, "void", {"quiet": true})
				if z.t >= z.dur:
					G.fx.explosion(c, col, z.r * 0.8)
					G.fx.add_shake(0.6)
					Sfx.play("boom", 0.0, 0.8)
					area(z.pos, z.r * (0.7 if P.spell_lv("void") < 3 else 1.0), z.dmg, "void", {"push": 9.0})
			"tide":
				z.pos += z.dir * 15.0 * dt
				var side := z.dir.rotated(Vector3.UP, PI / 2)
				for i in 7:
					var o := z.pos + side * randf_range(-z.r, z.r)
					o.y = G.world.ground(o.x, o.z) + randf() * 1.6
					G.fx.p(Fx.SMOKE if i % 3 == 0 else Fx.GLOW, o, z.dir * 7.0 + Vector3(0, randf_range(2, 5), 0), 1.5, 0.5, 0.5, Color("bdf4ff") if i % 2 == 0 else Color("3fb4d8"), 10.0, 0.5, 0.4)
				for e: Enemy in G.director.enemies.duplicate():
					var rel := G.flat(e.position - z.pos)
					if not e.dead and absf(rel.dot(z.dir)) < 1.6 + e.radius and absf(rel.dot(side)) < z.r + e.radius:
						e.pull(z.dir * 15.0 * dt)
						e.damage(z.dmg, "tide", {"once": "t%d" % z.get_instance_id(), "stun": 1.0 if P.spell_lv("tide") >= 5 else 0.0})
						if P.spell_lv("tide") >= 3 and e.chill < 3 and e.locks.is_empty():
							e.chill = 3
							e.chill_t = 4.0
				for s: Shot in shots:
					if s.hostile and absf(G.flat(s.pos - z.pos).dot(z.dir)) < 1.5 and absf(G.flat(s.pos - z.pos).dot(side)) < z.r:
						s.life = 0.0
			"guardian":
				var foe := nearest(z.pos, 20.0)
				var goal := foe.position if foe else G.player.position + Vector3(2, 0, 1)
				var gap := G.dist(z.pos, goal)
				var reach := (foe.radius if foe else 0.0) + 2.0
				var go := G.dir_to(z.pos, goal)
				if gap > reach:
					z.pos = G.world.slide(z.pos, z.pos + go * 6.0 * dt, 0.8)
				z.node.position = Vector3(z.pos.x, gy, z.pos.z)
				var rg: Rig = z.node
				rg.rotation.y = lerp_angle(rg.rotation.y, atan2(go.x, go.z), dt * 9.0)
				rg.animate("biped", dt, 6.0 if gap > reach else 0.0)
				if foe and gap <= reach + 0.4 and z.tick <= 0.0:
					z.tick = 1.05
					rg.attack = 1.0
					var hitp := z.pos + go * 1.8
					later(0.16, func():
						G.fx.explosion(hitp, Color("ffcf8a"), 2.6)
						Sfx.play("stone", -5.0)
						area(hitp, 2.8, z.dmg, "guardian", {"push": 5.0, "stun": 0.8 if P.spell_lv("guardian") >= 4 else 0.0}))
			"dragon":
				z.pos = G.player.position
				var foe := nearest(z.pos, z.r + 4.0)
				if foe:
					z.dir = z.dir.slerp(G.dir_to(z.pos, foe.position), minf(dt * 5.0, 1.0)).normalized()
				G.player.face = z.dir
				G.player.rig.cast = 0.8
				for i in 4:
					var d := z.dir.rotated(Vector3.UP, randf_range(-z.q, z.q) * 0.9)
					G.fx.p(Fx.GLOW, z.pos + Vector3(0, 1.4, 0) + d * 0.8, d * z.r * 2.2 + Vector3(0, randf_range(-0.5, 1.5), 0), 0.7, 3.0, 0.5, Color("ff7a2f") if i % 2 == 0 else Color("ffc24a"), 0.0, 1.2)
				if z.tick <= 0.0:
					z.tick = 0.17
					G.fx.add_shake(0.14)
					for e: Enemy in G.director.enemies.duplicate():
						if not e.dead and G.dist(e.position, z.pos) < z.r + e.radius and G.dir_to(z.pos, e.position).angle_to(z.dir) < z.q + 0.12:
							e.damage(z.dmg, "dragon", {})
							if P.spell_lv("dragon") >= 3:
								e.burn_t = maxf(e.burn_t, 6.0)
			"nova":
				z.pos = G.player.position
				if z.tele:
					z.tele.position = Vector3(z.pos.x, 0, z.pos.z)
				G.fx.tele_set(z.tele, z.t * 6.0)
				for i in 3:
					var a := randf() * TAU
					var o := Vector3(cos(a), 0.1, sin(a)) * z.r * (1.0 - z.t / z.dur * 0.6)
					G.fx.p(Fx.STREAK, z.pos + o, -o * 2.2 + Vector3(0, 2, 0), 0.3, 0.05, 0.42, Color("fff0b0"), 0.0, 0.0, 1.0, 8.0)
				if z.t >= z.dur:
					var c2 := z.pos + Vector3(0, 1, 0)
					G.fx.p(Fx.GLOW, c2, Vector3.ZERO, z.r * 2.4, z.r, 0.35, Color("ffe9b0"))
					for i in 3:
						G.fx.ring(c2, [Color("ffffff"), Color("ffd98a"), Color("ff8fb1")][i], 1.0 + i, z.r * (1.0 + i * 0.15), 0.6 + i * 0.12)
					G.fx.burst(c2, Color("ffe9a0"), 50, 30.0, 0.8, 0.9, Fx.STREAK, 4.0)
					G.fx.add_shake(1.0)
					G.main.hitstop(0.18)
					Sfx.play("boom", 3.0, 0.7)
					var n := area(z.pos, z.r, z.dmg, "nova", {"push": 14.0, "stun": 1.6, "burn": true})
					if P.spell_lv("nova") >= 3:
						G.player.heal(P.max_hp() * minf(0.08 * n, 0.5))
			"fire":
				if randf() < 0.55:
					var a := randf() * TAU
					var rr := sqrt(randf()) * z.r
					G.fx.p(Fx.GLOW, Vector3(z.pos.x + cos(a) * rr, gy + 0.2, z.pos.z + sin(a) * rr), Vector3(0, 2.4, 0), 0.7, 0.1, 0.5, Color("ff8a3d"))
				if z.tick <= 0.0:
					z.tick = 0.4
					area(z.pos, z.r, z.dmg * 0.4, "", {"burn": true, "quiet": true})
			"poison":
				if randf() < 0.4:
					var a := randf() * TAU
					var rr := sqrt(randf()) * z.r
					G.fx.p(Fx.SMOKE, Vector3(z.pos.x + cos(a) * rr, gy + 0.2, z.pos.z + sin(a) * rr), Vector3(0, 1.0, 0), 0.4, 1.1, 0.9, Color(0.55, 0.8, 0.25, 0.45), 0.0, 0.5, 0.2)
				if G.dist(G.player.position, z.pos) < z.r and z.t > 0.4:
					G.player.slow_t = 0.2
					if z.tick <= 0.0:
						z.tick = 0.8
						G.player.hurt(z.dmg, null, false)
		if z.t >= z.dur:
			G.fx.tele_free(z.tele)
			if z.node:
				z.node.queue_free()
			zones.erase(z)
