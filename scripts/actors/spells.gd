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
	var nodes: Array = []      # extra models, freed with the zone
	var n := 0
	var follow := ""           # "me" stays on you, "foe" hunts the nearest monster
	var hurt := {}

var shots: Array[Shot] = []
var zones: Array[Zone] = []
var cds := {}
var time_t := 0.0
var resonant := 0
var _last_id := ""            # for duets
var _last_t := -9.0
var _later: Array = []          # [time, Callable]
var casts := 0                 # paid casts, for things that count them
var _at = null                 # where a mirror image is casting from
var _blinks := 0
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
		_drop_nodes(z)
	zones.clear()
	time_t = 0.0
	_last_id = ""


func _drop_nodes(z: Zone) -> void:
	if is_instance_valid(z.node):
		z.node.queue_free()
	for n in z.nodes:
		if is_instance_valid(n):
			n.queue_free()


## Where the current cast comes from: you, or your mirror image.
func me() -> Vector3:
	return _at if _at != null else G.player.position


func _more_zones(_z: Zone, _dt: float, _gy: float) -> void:
	pass


func _duet(_d: String, _m: float, _aim_d: Vector3) -> void:
	pass


func landed_flight() -> void:
	pass


func echo_faded() -> void:
	pass


func later(t: float, f: Callable) -> void:
	_later.append([G.now + t, f])


func cost(id: String) -> float:
	if id == "ember" and P.has_relic("copper_quill") or G.player.surge_t > 0.0:
		return 0.0
	return DB.SPELLS[id].mana * (0.5 if P.inked.get(id, "") == "thrift" else 1.0) * form(id).get("cost", 1.0)


## The alternate form a spell is being cast in, or {} for the plain one.
func form(id: String) -> Dictionary:
	return Lore.FORMS[id].get(P.forms[id], {}) if P.forms.has(id) and P.spell_lv(id) >= Lore.FORM_LEVEL else {}


## Health that Blood Magic takes to cover missing mana.
func blood_price(short: float) -> float:
	return short * P.max_hp() / 300.0


func cooldown(id: String) -> float:
	var f := form(id)
	var c: float = (DB.SPELLS[id].cd * f.get("cd", 1.0) + f.get("cd_add", 0.0)) * P.cd_mult()
	if id in DB.GRAND and P.staff == "firstword":
		c *= 0.5
	if id in DB.MOVES:
		c *= pow(0.88, P.boon("wander")) * (0.6 if P.has_relic("compass") else 1.0) * (0.5 if P.staff == "windreed" else 1.0)
	return c * {"heavy": 1.25, "quick": 0.65}.get(P.inked.get(id, ""), 1.0)


func ready_state(id: String) -> String:
	if G.player.hush.has(id):
		return "hush"
	if id == "recall" and G.player.echo_t > 0.0:
		return ""
	if float(cds.get(id, 0.0)) > 0.0:
		return "cd"
	var short := cost(id) - G.player.mana
	if short > 0.0 and not (P.has_arcana("blood") and G.player.hp > blood_price(short) + 1.0):
		return "mana"
	return ""


## Casts a drawn sigil. q is drawing quality 0..1. Free casts (echoes, mirror images) skip costs and never chain.
func cast(id: String, q: float, dir2: Vector2, resonance: bool, free := false, scale_by := 1.0) -> void:
	var pl := G.player
	var s: Dictionary = DB.SPELLS[id]
	var lv := P.spell_lv(id)
	var ink: String = P.inked.get(id, "")
	var grade := Recognizer.grade(q)
	var mult: float = {"Rough": 0.65, "Good": 1.0, "Great": 1.25, "Perfect": 1.6}[grade] * scale_by
	var twice := false
	if not free:
		casts += 1
		var c := cost(id)
		if resonance:
			resonant += 1
			if P.has_relic("tuningfork") and resonant % 3 == 0:
				c = 0.0
		if P.staff == "gearstaff" and casts % 5 == 0:
			c = 0.0
			mult *= 2.0
			G.fx.number(pl.position + Vector3(0, 2.8, 0), "CLICK", Color("ffc45a"))
		if P.has_relic("third_echo") and casts % 8 == 0:
			c = 0.0
			twice = true
		if c > pl.mana:
			pl.hp = maxf(pl.hp - blood_price(c - pl.mana), 1.0)
			G.fx.burst(pl.position + Vector3(0, 1, 0), Color("ff4f6a"), 8, 4.0, 0.4, 0.5)
		pl.mana = maxf(pl.mana - c, 0.0)
		if grade == "Perfect" and P.has_relic("prism_shard"):
			pl.mana = minf(pl.mana + c * 0.25, P.max_mana())
		cds[id] = cooldown(id) if pl.surge_t <= 0.0 else minf(DB.SPELLS[id].cd, 0.5)
		if id == "blink" and lv >= 5:
			_blinks += 1
			if _blinks % 2 == 1:
				cds[id] = 0.3
		if P.staff == "voidthorn" and pl.hp > 3.0:
			pl.hp -= 2.0
		pl.gain_surge({"Rough": 0.5, "Good": 1.5, "Great": 3.0, "Perfect": 5.0}[grade])
	if grade == "Perfect":
		mult *= (1.0 + P.boon("artist") * 0.2) * (1.3 if P.staff == "prismrod" else 1.0)
	mult *= 1.0 + pl.chain * (0.23 if P.staff == "baton" else 0.14)
	mult *= 1.0 + (lv - 1) * 0.16
	mult *= P.power() * G.director.style_mult()
	match s.el:
		"fire":
			mult *= (1.0 + P.boon("pyre") * 0.12) * (1.3 if P.has_relic("sunstone") else 1.0) * {"emberwood": 1.25, "cinderbrand": 1.3}.get(P.staff, 1.0)
		"ice":
			mult *= 1.0 + P.boon("glacier") * 0.12
		"storm":
			mult *= (1.0 + P.boon("tempest") * 0.12) * (1.35 if P.has_relic("thunderheart") else 1.0)
		"light":
			mult *= 1.25 if P.staff == "prismrod" else 1.0
	if P.staff == "firstword" and id in DB.GRAND:
		mult *= 1.4
	if ink == "heavy":
		mult *= 1.4
	if pl.buff("might"):
		mult *= 1.35
	if pl.surge_t > 0.0:
		mult *= 1.25
	if pl.swift_t > 0.0 and P.has_relic("anklet"):
		mult *= 1.25
	if not free and not id in DB.MOVES:
		if pl.mask_ready:
			mult *= 1.4
			pl.mask_ready = false
		if pl.flow_ready:
			mult *= 1.5
			pl.flow_ready = false
		if pl.blink_up:
			mult *= 1.3
			pl.blink_up = false
	if P.boon("laststand") > 0 and pl.hp < P.max_hp() * 0.3:
		mult *= 1.0 + 0.35 * P.boon("laststand")
	var aim := _aim(id, dir2)
	if _at == null:
		if aim.length_squared() > 0.1 and not pl.airborne():
			pl.face = aim
		if not free:
			pl.rig.perform(id)
			flourish(id, s.color, grade == "Perfect")
	Sfx.play({"tide": "gale", "guardian": "stone", "dragon": "meteor", "nova": "star"}.get(id, id), 0.0 if not free else -7.0, 1.0 + pl.chain * 0.03)
	call("_c_" + id if form(id).is_empty() else "_f_" + str(P.forms[id]), mult, q, aim, lv)
	if free:
		return
	G.director.on_cast(id, q, dir2)
	if id in DB.MOVES:
		pl.swift_t = 3.0
	for d in DB.DUETS:
		if DB.DUETS[d].b == id and DB.DUETS[d].a == _last_id and G.now - _last_t < 3.0:
			_found_duet(d)
			_duet(d, mult * (1.0 + P.boon("duet") * 0.25) * (1.5 if P.has_relic("twin_nib") else 1.0) * (2.0 if P.staff == "quillstaff" else 1.0), aim)
	_last_id = id
	_last_t = G.now
	if not id in DB.MOVES:
		if grade == "Perfect" and P.has_relic("firstword") or twice:
			later(0.28, func(): cast(id, q, dir2, false, true))
		if ink == "echo":
			later(0.5, func(): cast(id, q, dir2, false, true, 0.4))
		if not id in ["mirror", "guardian", "ward", "time", "mend", "dragon", "blades"]:
			for z: Zone in zones:
				if z.kind == "mirror":
					later(0.18, func(): _copy(z, id, q, dir2))


## A mirror image throws its own version of the spell from where it stands.
func _copy(z: Zone, id: String, q: float, dir2: Vector2) -> void:
	if not z in zones:
		return
	_at = z.pos
	z.node.perform(id)
	z.node.rotation.y = atan2(G.player.face.x, G.player.face.z)
	cast(id, q, dir2, false, true, 0.35 if P.spell_lv("mirror") < 3 else 0.5)
	_at = null


func _found_duet(d: String) -> void:
	P.stats["duets"] = int(P.stats.get("duets", 0)) + 1
	P.progress("duet", 1)
	G.player.gain_surge(8.0)
	G.director.add_style(12.0)
	var c: Color = DB.DUETS[d].color
	G.fx.number(G.player.position + Vector3(0, 3.4, 0), DB.DUETS[d].name.to_upper(), c, 1.5)
	G.fx.ring(G.player.position + Vector3(0, 0.5, 0), c, 0.5, 5.0, 0.45)
	Sfx.play("learn", -7.0, 1.5)
	if not d in P.duets:
		P.duets.append(d)
		G.hud.banner("New duet: %s" % DB.DUETS[d].name, DB.DUETS[d].desc, c)


## The show around every cast: a rune circle underfoot, the sigil written in the air, light running up the staff.
func flourish(id: String, col: Color, perfect: bool) -> void:
	var pl := G.player
	var big := 1.5 if id in DB.GRAND else 1.0
	var tip := pl.rig.tip()
	G.fx.p(Fx.GLOW, tip, Vector3.ZERO, 1.8 * big, 0.3, 0.3, DB.STAVES[P.staff].col)
	G.fx.p(Fx.STAR, tip, Vector3.ZERO, 2.6 * big, 0.4, 0.28, col)
	for i in 5:
		G.fx.p(Fx.STREAK, tip, (pl.face + Vector3(randf_range(-0.8, 0.8), randf_range(-0.2, 1.0), randf_range(-0.8, 0.8))) * 7.0, 0.22, 0.02, 0.3, col, 4.0, 1.0, 1.0, 4.0)
	if id == "ember" and not perfect:
		return
	var size := (3.4 if id != "ember" else 2.2) * big
	var circle := G.fx.tele(4, pl.position, pl.face, Vector2.ONE * size, col)
	if circle:
		var tw := create_tween()
		tw.tween_method(func(k: float):
			circle.scale = Vector3(size * (0.55 + 0.45 * k), 1, size * (0.55 + 0.45 * k))
			circle.position = Vector3(pl.position.x, 0, pl.position.z)
			circle.material_override.set_shader_parameter("color", Color(col, 1.0 - k * k))
			G.fx.tele_set(circle, k * 2.4), 0.0, 1.0, 0.55 * big)
		tw.tween_callback(func(): G.fx.tele_free(circle))
	var g := G.director._glyph(self, id, pl.position + Vector3(0, 1.5, 0) + pl.face * 0.9, 1.5 * big, col.lightened(0.35))
	g.rotation.x = -0.75
	var t2 := create_tween().set_parallel()
	g.scale = Vector3.ONE * 0.4
	t2.tween_property(g, "scale", Vector3.ONE * 1.25, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.tween_property(g, "position", g.position + pl.face * 1.1 + Vector3(0, 0.5, 0), 0.38)
	t2.chain().tween_property(g, "scale", Vector3(1.9, 0.0, 1.9), 0.12)
	t2.chain().tween_callback(g.queue_free)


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
	return want if id == "ember" and want.length_squared() > 0.1 else pl.face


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
		shoot(me() + Vector3(0, 1.2, 0) + d * 0.7, d, 27.0, 15.0 * m * (0.6 if n > 1 else 1.0), "ember",
			{"life": 1.0 if lv >= 2 else 0.8, "pierce": 1 if lv >= 2 else 0, "size": 1.3, "boom": 2.2 if lv >= 5 else 0.0, "homing": 3.5 if P.staff == "emberwood" else 0.0})


func _c_frost(m: float, q: float, aim: Vector3, lv: int) -> void:
	var fan := func():
		var n := 9 if lv >= 2 else 7
		for i in n:
			var a := (i - (n - 1) / 2.0) * 0.11
			var d := aim.rotated(Vector3.UP, a)
			shoot(me() + Vector3(0, 1.1, 0) + d * 0.6, d, 22.0 + randf() * 3.0, 9.0 * m, "frost", {"life": 0.62, "size": 0.75, "kind": Fx.SHARD, "bounce": 1 if lv >= 3 else 0})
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
	var o := me()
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
		var from := me() + Vector3(0, 1.9, 0)
		var cur := nearest(me(), 17.0)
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
		shoot(me() + Vector3(0, 1.4, 0), d, 13.0, 20.0 * m, "serpent", {"life": 3.6, "homing": 7.0, "pierce": 1 if lv >= 3 else 0, "size": 1.25, "opts": {"heal": 1.5 if lv >= 5 else 0.0}})


func _c_ward(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var z := Zone.new()
	z.kind = "ward"
	z.pos = me()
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
	G.fx.ring(me() + Vector3(0, 1, 0), Color("b9c4ff"), 1.0, 16.0, 0.7)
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
			var list := G.director.enemies.filter(func(e): return not e.dead and not e.hidden and G.dist(e.position, me()) < 22.0)
			var p := me() + Vector3(randf_range(-9, 9), 0, randf_range(-11, 5))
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
			z.pos = me() - aim * 3.0
			z.r = 6.0 if lv < 2 else 8.0
			z.dur = 1.5
			z.dmg = 58.0 * m
			zones.append(z))
	G.fx.add_shake(0.4)


func _c_guardian(m: float, _q: float, aim: Vector3, lv: int) -> void:
	for z: Zone in zones:
		if z.kind == "guardian":
			z.t = maxf(z.t, z.dur - 0.4)       # the old one makes way
	for k in (2 if lv >= 5 else 1):
		var z := Zone.new()
		z.kind = "guardian"
		z.q = 1.0 if k == 0 else -1.0          # which side of you it keeps to
		z.pos = G.world.slide(me(), me() + aim.rotated(Vector3.UP, (k * 1.4 - 0.7) if lv >= 5 else 0.35) * 3.0, 0.8)
		z.dur = 16.0 if lv < 2 else 22.0
		z.dmg = 38.0 * m * (1.0 if lv < 3 else 1.35)
		z.tick = 0.9
		z.dir = aim
		var r := Rig.make("guardian")
		r.scale = Vector3.ONE * 1.12
		add_child(r)
		z.node = r
		z.tele = G.fx.tele(4, z.pos, Vector3.FORWARD, Vector2.ONE * 5.0, Color("ffcf6a"))
		zones.append(z)
		var p := Vector3(z.pos.x, G.world.ground(z.pos.x, z.pos.z), z.pos.z)
		r.position = p - Vector3(0, 3.6, 0)
		G.fx.explosion(p, Color("ffcf8a"), 4.0)
		G.fx.burst(p, Color("b8935f"), 22, 12.0, 0.6, 1.0, Fx.SHARD, 18.0, 0.0)
		for i in 8:
			_spike(p + Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * 2.2, aim)
		area(p, 3.4, z.dmg * 0.8, "guardian", {"push": 9.0, "stun": 0.8})
	G.fx.add_shake(0.8)
	Sfx.play("roar", -5.0, 0.7)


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
	z.pos = me()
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
		if s.src and is_instance_valid(s.src):
			G.player.blame_on(s.src)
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
		if z.follow == "me":
			z.pos = G.player.position
		elif z.follow == "foe":
			var foe := nearest(z.pos, 16.0)
			if foe and G.dist(foe.position, z.pos) > 0.5:
				z.pos += G.dir_to(z.pos, foe.position) * 4.5 * dt
		if z.follow != "" and z.tele:
			z.tele.position = Vector3(z.pos.x, 0, z.pos.z)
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
				_guardian(z, dt)
			"dragon":
				z.pos = G.player.position
				var foe := nearest(z.pos, z.r + 4.0)
				if foe:
					z.dir = z.dir.slerp(G.dir_to(z.pos, foe.position), minf(dt * 5.0, 1.0)).normalized()
				G.player.face = z.dir
				if G.player.rig.act != "thrust" or G.player.rig.act_t > 0.5:
					G.player.rig.act = "thrust"
					G.player.rig.act_t = 0.35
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
			_:
				_more_zones(z, dt, gy)
		if z.t >= z.dur:
			G.fx.tele_free(z.tele)
			_drop_nodes(z)
			zones.erase(z)


## The golem: climbs out of the ground, walks at monsters, slams them, and draws their anger so you don't have to.
func _guardian(z: Zone, dt: float) -> void:
	var rg: Rig = z.node
	var foe := nearest(z.pos, 22.0)
	var goal := foe.position if foe else G.player.position + G.player.face.rotated(Vector3.UP, PI / 2 * z.q) * 3.6 - G.player.face * 0.8
	var gap := G.dist(z.pos, goal)
	var reach := foe.radius + 2.3 if foe else 0.6
	for o: Zone in zones:
		if o != z and o.kind == "guardian" and G.dist(o.pos, z.pos) < 3.2:
			z.pos = G.world.slide(z.pos, z.pos - G.dir_to(z.pos, o.pos) * 4.0 * dt, 0.8)
	var go := G.dir_to(z.pos, goal)
	var rise := smoothstep(0.0, 0.7, z.t) * (1.0 - smoothstep(z.dur - 0.6, z.dur, z.t))
	var walking := gap > reach and z.t > 0.8 and rg.windup <= 0.0
	if G.dist(z.pos, G.player.position) > 26.0:
		z.pos = G.world.slide(G.player.position, G.player.position - G.player.face * 2.0, 0.8)
		z.t = maxf(z.t, 0.1)
	if walking:
		z.pos = G.world.slide(z.pos, z.pos + go * (7.5 if gap > 8.0 else 5.0) * dt, 0.8)
	var y := G.world.ground(z.pos.x, z.pos.z)
	rg.position = Vector3(z.pos.x, y - 3.6 * (1.0 - rise), z.pos.z)
	if gap > 0.7:
		rg.rotation.y = lerp_angle(rg.rotation.y, atan2(go.x, go.z), minf(dt * 9.0, 1.0))
	rg.animate("biped", dt, 5.0 if walking else 0.0)
	if z.tele:
		z.tele.position = Vector3(z.pos.x, 0, z.pos.z)
		z.tele.scale = Vector3(5.0, 1, 5.0) * maxf(1.0 - z.t / z.dur, 0.25)     # its time running out
		G.fx.tele_set(z.tele, G.now * 0.7)
	if walking:
		z.fell += dt
		if z.fell > 0.42:
			z.fell = 0.0
			G.fx.ribbon_dust(z.pos + Vector3(0, y, 0))
			G.fx.add_shake(0.10)
	if rg.windup > 0.0:
		rg.windup += dt * 2.6
		if rg.windup >= 1.0:
			rg.windup = 0.0
			rg.attack = 1.0
			var p := z.pos + Vector3(sin(rg.rotation.y), 0, cos(rg.rotation.y)) * 2.0
			p.y = y
			G.fx.explosion(p, Color("ffcf8a"), 3.4)
			G.fx.burst(p, Color("c9a87c"), 12, 9.0, 0.45, 0.7, Fx.SHARD, 16.0, 0.0)
			for i in 6:
				_spike(p + Vector3(cos(i * TAU / 6 + z.n), 0, sin(i * TAU / 6 + z.n)) * 1.9, go)
			G.fx.add_shake(0.35)
			Sfx.play("stone", -3.0, 0.8)
			z.n += 1
			area(p, 3.5, z.dmg, "guardian", {"push": 6.0, "stun": 0.8 if P.spell_lv("guardian") >= 4 else 0.25})
	elif foe and gap <= reach + 0.5 and z.tick <= 0.0 and z.t > 0.8:
		z.tick = 1.15
		rg.windup = 0.01
