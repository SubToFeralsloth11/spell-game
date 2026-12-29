class_name Director
extends Node3D
## Runs the world: who spawns where, events, camps, puzzles, boss fights, the Rift and the tutorial.

class Hazard:
	var shape := "circle"
	var pos: Vector3
	var dir: Vector3
	var size: Vector2
	var t := 0.0
	var dur := 1.0
	var dmg := 0.0
	var src: Enemy
	var had_src := false
	var o := {}
	var mark: MeshInstance3D
	var ringed := false
	var off := 0.0             # angle away from the aim line, for fans
	var track := false

var enemies: Array[Enemy] = []
var hazards: Array[Hazard] = []
var steer: Array = []
var drops: Array = []
var waves: Array = []
var action := {}
var event := {}
var event_cd := 50.0
var spawn_cd := 6.0
var region := -1
var boss: Boss
var boss_poi := {}
var rift_on := false
var floor_n := 0
var floor_wait := 0.0
var floor_clear := false
var muts: Array = []
var rift_bonus := 0.0
var _poi_nodes := {}
var _puzzle := {}
var _calm := 0.0
var _combat_t := 0.0
var _tut_n := 0
var _scan := 0.0
var _safe := true
var _mut_rain := 0.0
var _glyph_mat := {}
var _lures: Array = []         # golems and mirror images monsters would rather chase
var trial_b := {}              # the beacon being lit: {q, wave, wait}
var pet: Familiar
var remains := Remains.new()
var omen := ""                 # the rule the open world is under right now
var style := 0.0               # 0..100, rises with variety and skill
var nightmare := 0             # 1..5 while a beaten ruler is fought again
var room := {}                 # the Rift room: {k, t, tick, types}
var room_poi := {}
var bless := 0                 # blessings waiting to be picked


func _ready() -> void:
	add_child(remains)


# What Wilds fills in.
func style_rank() -> int:
	return 0


func style_mult() -> float:
	return 1.0


func add_style(_n: float) -> void:
	pass


func on_cast(_id: String, _q: float, _dir2: Vector2) -> void:
	pass


func on_crit(_e: Enemy) -> void:
	pass


func on_dash() -> void:
	pass


func on_parry() -> void:
	pass


func on_hurt(_src) -> void:
	pass


func on_death() -> void:
	pass


func _on_kill(_e: Enemy) -> void:
	pass


func _spawned(_e: Enemy) -> void:
	pass


func _loot_k() -> float:
	return 1.0


func _pack_k() -> float:
	return 1.0


func _more_events() -> Array:
	return []


func _more_event(_k: String, _p: Vector3) -> Dictionary:
	return {}


func _more_event_update(_dt: float) -> void:
	pass


func _room_start(_c: Vector3, _lim: float) -> void:
	pass


func _room_update(_dt: float, _c: Vector3, _lim: float) -> void:
	pass


## Omens belong to the open world. Rulers and the Rift have rules of their own.
func has_omen(id: String) -> bool:
	return omen == id and not rift_on and boss == null


## Where this monster should run instead of at you, or INF.
func lure(e: Enemy) -> Vector3:
	if _lures.is_empty() or e.is_boss():
		return Vector3.INF
	for l: Array in _lures:
		if G.dist(e.position, l[0]) < l[1]:
			return l[0]
	return Vector3.INF


func reset() -> void:
	clear_enemies()
	remains.clear()
	hazards.map(func(h): G.fx.tele_free(h.mark))
	hazards.clear()
	steer.clear()
	drops.clear()
	for w: Dictionary in waves:
		G.fx.tele_free(w.m)
	waves.clear()
	_clear_event()
	event_cd = 45.0
	nightmare = 0
	room = {}
	bless = 0
	P.run = {}
	boss = null
	boss_poi = {}
	rift_on = false
	floor_clear = false
	muts = []
	action = {}
	_puzzle = {}
	trial_b = {}
	region = -1
	G.world.storm = 0.0


func clear_enemies() -> void:
	for e: Enemy in enemies:
		if e is Boss:
			e.free_parts()
		e.queue_free()
	enemies.clear()


# ---------------------------------------------------------------- questions others ask
func in_combat() -> bool:
	return _combat_t > 0.0


func safe() -> bool:
	return _safe


func has_mut(id: String) -> bool:
	return id in muts


## Limits how many monsters may lunge at once, so fights stay readable.
func token(who: Enemy) -> bool:
	var c := 0
	for e: Enemy in enemies:
		if e != who and e.state in ["wind", "dash"]:
			c += 1
	return c < (2 if P.level < 6 else (3 if P.level < 16 else 4))


# ---------------------------------------------------------------- spawning
func spawn(type: String, lv: int, pos: Vector3) -> Enemy:
	var e := Enemy.new()
	add_child(e)
	pos = G.world.slide(pos, pos, 0.6)
	e.setup(type, lv, pos)
	enemies.append(e)
	if has_mut("horde"):
		e.max_hp *= 0.5
		e.hp = e.max_hp
	_spawned(e)
	return e


func enemy_level(reg: int) -> int:
	var b: int = DB.REGION_LEVEL[reg]
	return clampi(P.level, b, b + 7) + randi_range(-1, 0) if reg > 0 or P.level > 2 else 1


func types_for(reg: int) -> Array:
	return DB.ENEMIES.keys().filter(func(k): return DB.ENEMIES[k].region == reg)


func _pack(at: Vector3, reg: int, n: int, group := "", elite := 0.0) -> Array:
	var types := types_for(reg)
	types.shuffle()
	types = types.slice(0, 2)
	# Now and then something wanders in from next door.
	if P.level > 6 and randf() < 0.18:
		var near := DB.ENEMIES.keys().filter(func(k): return DB.ENEMIES[k].region >= 0 and DB.world_of(DB.ENEMIES[k].region) == G.world.wid and DB.REGION_LEVEL[DB.ENEMIES[k].region] <= P.level)
		if near.size() > 0:
			types.append(near.pick_random())
	var out := []
	var lv := enemy_level(reg)
	var budget := maxi(int(n * _pack_k()), 1)
	if has_omen("bloodmoon"):
		elite *= 2.0
	while budget > 0:
		var ty: String = types.pick_random()
		var big: bool = DB.ENEMIES[ty].hp > (120 if reg < 6 else 180)
		budget -= 3 if big else 1
		var a := randf() * TAU
		var e := spawn(ty, lv, at + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 4.5))
		e.group = group
		out.append(e)
		if ty == "bat":
			for i in 2:
				var b := spawn("bat", lv, e.position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
				b.group = group
				out.append(b)
	if out.size() > 0 and randf() < elite:
		out[0].make_elite()
	return out


func _ring_spot(lo: float, hi: float) -> Vector3:
	for i in 14:
		var a := randf() * TAU
		var p := G.player.position + Vector3(cos(a), 0, sin(a) * 0.85) * randf_range(lo, hi)
		if not G.world.blocked(p.x, p.z) and G.world.from_hub(p) > 30.0:
			return p
	return Vector3.INF


func _ambient(dt: float) -> void:
	if _safe or boss or rift_on or not trial_b.is_empty() or not event.get("ambient", true):
		return
	spawn_cd -= dt
	if spawn_cd > 0.0 or in_combat():
		return
	var free := enemies.filter(func(e): return e.group == "").size()
	if free >= (7 if G.world.night > 0.6 else 5):
		return
	spawn_cd = randf_range(5.0, 11.0) * (0.7 if G.world.night > 0.6 else 1.0)
	if P.tutorial < 3:
		return
	var p := _ring_spot(20.0, 28.0)
	if p != Vector3.INF:
		var reg := G.world.region_at(p)
		_pack(p, reg, randi_range(2, 3 + mini(P.level / 6, 3)) + (1 if reg > 5 else 0), "", 0.10 + 0.08 * G.world.night if P.level >= 3 else 0.0)


func killed(e: Enemy, spell: String) -> void:
	enemies.erase(e)
	var pos := e.position
	var col: Color = e.def.col
	Sfx.play("kill")
	G.fx.burst(pos + Vector3(0, e.height * 0.4, 0), col, 14, 8.0, 0.5, 0.6)
	G.fx.burst(pos + Vector3(0, e.height * 0.4, 0), col.darkened(0.2), 9, 7.0, 0.35, 0.8, Fx.SHARD, 16.0, 0.2)
	G.fx.p(Fx.SMOKE, pos + Vector3(0, 0.6, 0), Vector3(0, 1, 0), e.radius * 2.0, e.radius * 4.0, 0.6, Color(col.darkened(0.5), 0.6), 0.0, 1.0, 0.0)
	P.stats.kills += 1
	_on_kill(e)
	P.progress("kill", 1)
	P.progress("kill_type", 1, e.id)
	P.progress("nohit", 1)
	if spell != "" and spell != "parry":
		P.progress("kill_spell", 1, spell)
	G.player.gain_surge(9.0 if e.elite else 2.5)
	if e.elite:
		P.progress("elite", 1)
	if P.has_relic("inkpot"):
		G.player.mana = minf(G.player.mana + 4.0, P.max_mana())
	if P.has_relic("mirecrown"):
		G.player.heal(1.0, false)
	if e is Boss:
		_boss_down(e)
		return
	var k := (3.0 if e.elite else 1.0) * (0.4 if e.mini else 1.0)
	P.add_xp(int(ceil(e.def.xp * (1.0 + (e.level - 1) * 0.1) * k * e.get_meta("xp", 1.0))))
	var g := int(ceil(e.def.gold * (1.0 + e.level * 0.05) * k * (2.0 if P.inked.get(spell, "") == "gilded" else 1.0) * (2.0 if has_mut("champions") else 1.0) * _loot_k()))
	drop("gold", pos, g)
	if randf() < 0.35 * k:
		drop("essence", pos, int(ceil((2 + e.level * 0.35) * k)))
	if randf() < 0.13 + (0.12 if G.player.hp < P.max_hp() * 0.4 else 0.0):
		drop("mote", pos, 1)
	if P.level >= 4 and randf() < 0.16 * k:
		drop("herb", pos, 1 + int(e.elite))
	if e.elite and P.level >= 8 and randf() < 0.14:
		drop("ink", pos, 1)
	# Frozen things shatter, big things come apart, and the rest go flying.
	var away := G.dir_to(G.player.position, pos)
	if e.freeze_t > 0.0 or e.elite or e.radius >= 0.9:
		remains.shatter(e.rig, pos - away, 6.0)
	else:
		remains.tumble(e.rig, away)
	e.queue_free()
	if e.group != "" and not enemies.any(func(o): return o.group == e.group):
		_group_done(e.group, pos)
	if P.tutorial == 2:
		_tut_n += 1


func drop(kind: String, pos: Vector3, amount: int) -> void:
	if drops.size() > 40:
		drops.pop_front()
	var a := randf() * TAU
	drops.append({"k": kind, "p": pos + Vector3(0, 0.8, 0), "v": Vector3(cos(a) * 2.5, 6.0, sin(a) * 2.5), "n": amount, "t": 0.0})


func _update_drops(dt: float) -> void:
	var pl := G.player.position + Vector3(0, 0.9, 0)
	var reach := 14.0 if P.pet == "fam_crow" else (11.0 if P.has_relic("magnet") else 4.2)
	for d: Dictionary in drops.duplicate():
		d.t += dt
		var to: Vector3 = pl - d.p
		if d.t > 0.45 and to.length() < reach:
			d.v = d.v.lerp(to.normalized() * 17.0, minf(dt * 9.0, 1.0))
		else:
			d.v.y -= 20.0 * dt
			var gy := G.world.ground(d.p.x, d.p.z) + 0.45
			if d.p.y <= gy and d.v.y < 0.0:
				d.p.y = gy
				d.v = Vector3.ZERO
		d.p += d.v * dt
		if d.t > 0.3 and to.length() < 0.9:
			drops.erase(d)
			match d.k:
				"gold":
					G.fx.number(pl + Vector3(0, 1.0, 0), "+%d" % P.add_gold(d.n), Color("ffd34d"), 0.8)
					Sfx.play("coin", -6.0)
					if not P.smith_hint and P.gold >= DB.staff_cost(1) and not in_combat():
						P.smith_hint = true
						G.hud.banner("You can afford a stronger staff", "Bram the smith works by the anvil in Lanternrest", Color("ffb43a"))
				"essence":
					G.fx.number(pl + Vector3(0, 1.3, 0), "+%d" % P.add_essence(d.n), Color("7fe9ff"), 0.8)
					Sfx.play("pickup", -5.0)
				"mote":
					G.player.heal(P.max_hp() * 0.12)
					Sfx.play("pickup", -3.0, 1.3)
				"herb":
					P.herbs += d.n
					G.fx.number(pl + Vector3(0, 1.0, 0), "+%d herb" % d.n, Color("9dfc6a"), 0.8)
					Sfx.play("pickup", -5.0, 0.8)
				"ink":
					var ink: String = DB.INKS.keys().pick_random()
					P.give_ink(ink)
					G.hud.toast("Found %s. The scribe in Lanternrest can use it." % DB.INKS[ink].name, DB.INKS[ink].col)
					Sfx.play("chest", -4.0, 1.3)
				"shard":
					event.got = event.get("got", 0) + 1
					P.add_essence(6)
					Sfx.play("pickup", 0.0, 1.0 + event.got * 0.06, 0.0)
		elif d.t > 40.0:
			drops.erase(d)


func draw_drops() -> void:
	for d: Dictionary in drops:
		var col: Color = {"gold": Color("ffd34d"), "essence": Color("7fe9ff"), "mote": Color("ff7fa5"), "shard": Color("fff0b0"), "herb": Color("8df05a"), "ink": Color("c98bff")}[d.k]
		var big := 1.5 if d.k == "shard" else 1.0
		G.fx.orb(d.p, Vector3.ZERO, col, 0.85 * big)
		G.fx.orb(d.p, Vector3.ZERO, col, 0.5 * big, Fx.SHARD if d.k != "gold" else Fx.STAR)


# ---------------------------------------------------------------- hazards
func hazard(shape: String, pos: Vector3, dir: Vector3, size: Vector2, delay: float, dmg: float, src, o := {}) -> void:
	var h := Hazard.new()
	h.shape = shape
	h.pos = pos
	h.dir = dir if dir.length_squared() > 0.1 else Vector3(0, 0, 1)
	h.size = size
	h.dur = delay
	h.dmg = dmg
	h.src = src
	h.had_src = src != null
	h.o = o
	if src and shape != "circle" and not src.is_boss():
		h.track = true
		h.off = G.dir_to(src.position, src.prey).signed_angle_to(h.dir, Vector3.UP)
	var col := Color("ff4a3a")
	match shape:
		"circle":
			h.mark = G.fx.tele(0, pos, h.dir, Vector2.ONE * size.x * 2.0, col)
		"cone":
			h.mark = G.fx.tele(2, pos, h.dir, Vector2.ONE * size.x * 2.0, col, size.y)
		"line":
			h.mark = G.fx.tele(1, pos + h.dir * size.y * 0.5, h.dir, size, col)
	hazards.append(h)


func cancel_hazards(e: Enemy) -> void:
	for h: Hazard in hazards.duplicate():
		if h.src == e and h.had_src and not h.o.get("lobbed", false):
			G.fx.tele_free(h.mark)
			hazards.erase(h)


func _inside(h: Hazard, p: Vector3, pad := 0.35) -> bool:
	var rel := G.flat(p - h.pos)
	match h.shape:
		"circle":
			return rel.length() < h.size.x + pad
		"cone":
			return rel.length() < h.size.x + pad and (rel.length() < 0.8 or rel.normalized().angle_to(h.dir) < h.size.y + 0.08)
		"line":
			var along := rel.dot(h.dir)
			return along > -pad and along < h.size.y + pad and absf(rel.x * h.dir.z - rel.z * h.dir.x) < h.size.x * 0.5 + pad
	return false


func _update_hazards(dt: float) -> void:
	var slow := 0.22 if G.spells.time_t > 0.0 else 1.0
	for h: Hazard in hazards.duplicate():
		h.t += dt * slow
		G.fx.tele_set(h.mark, h.t / h.dur)
		# Wind-ups follow you for the first half, then commit. That is the moment to move.
		if h.track and h.t < h.dur * 0.5 and is_instance_valid(h.src):
			var ahead: Vector3 = h.src.prey + h.src._prey_vel() * minf(h.dur * 0.35, G.dist(h.src.position, h.src.prey) / 24.0)
			var aim := G.dir_to(h.src.position, ahead)
			h.pos = h.src.position
			h.dir = aim.rotated(Vector3.UP, h.off)
			h.src.target_pos = aim
			h.src.face = aim
			if h.mark:
				var at := h.pos + h.dir * h.size.y * 0.5 if h.shape == "line" else h.pos
				h.mark.position = Vector3(at.x, 0, at.z)
				h.mark.rotation.y = atan2(h.dir.x, h.dir.z)
		var left := h.dur - h.t
		if not h.ringed and left < 0.55 and h.dmg > 0.0 and _inside(h, G.player.position):
			h.ringed = true
			G.hud.parry_cue(left / slow)
		if h.o.get("meteor", false) and randf() < 0.8:
			var k := h.t / h.dur
			G.fx.p(Fx.GLOW, h.pos + Vector3(5, 18, -4) * (1.0 - k), Vector3.ZERO, 1.6, 0.4, 0.35, Color("ff6a4a"))
		if h.t < h.dur:
			continue
		G.fx.tele_free(h.mark)
		hazards.erase(h)
		if h.o.get("visual", false):
			continue
		var col: Color = h.o.get("col", Color("ff7a4d"))
		if h.shape == "circle":
			G.fx.explosion(h.pos + Vector3(0, G.world.ground(h.pos.x, h.pos.z) - h.pos.y, 0), col, h.size.x * 0.8)
			Sfx.play("boom", -8.0, 1.4)
		elif h.shape == "cone":
			for i in 9:
				var d := h.dir.rotated(Vector3.UP, lerpf(-h.size.y, h.size.y, i / 8.0))
				G.fx.p(Fx.STREAK, h.pos + d * 1.2 + Vector3(0, 0.9, 0), d * h.size.x * 3.0, 0.45, 0.1, 0.3, col, 0.0, 2.0, 1.0, 5.0)
			Sfx.play("dash", 0.0, 0.7)
		elif h.o.has("beam"):
			G.fx.beam(h.pos + Vector3(0, 1, 0), h.pos + h.dir * h.size.y + Vector3(0, 1, 0), h.o.beam, 1.6, 0.3)
			Sfx.play("storm", -8.0)
		if h.o.get("spikes", false):
			if h.shape == "line":
				for i in 7:
					G.spells._spike(h.pos + h.dir * (1.5 + i * 1.9), h.dir)
			else:
				G.fx.burst(h.pos, col, 8, 7.0, 0.5, 0.5, Fx.SHARD, 12.0, 0.4)
		if h.dmg > 0.0 and _inside(h, G.player.position):
			if h.o.get("hush", false) and G.player.inv <= 0.0 and P.deck.size() > 3:
				var id: String = P.deck.filter(func(x): return x != "ember").pick_random()
				G.player.hush[id] = 7.0
				G.fx.number(G.player.position + Vector3(0, 3.0, 0), "%s is silenced" % DB.SPELLS[id].name, Color("9db4ff"), 1.1)
			var src = h.src if h.src and is_instance_valid(h.src) else null
			if G.player.hurt(h.dmg, src) == "hit" and src and src.affix == "vampiric":
				src.hp = minf(src.hp + src.max_hp * 0.12, src.max_hp)


## A thrown blob: arcs over, marks where it lands.
func lob(from: Vector3, to: Vector3, t: float, r: float, dmg: float, src: Enemy, col: Color, after := "") -> void:
	to.y = 0.0
	hazard("circle", to, Vector3.ZERO, Vector2(r, 0), t, dmg, src, {"col": col, "lobbed": true})
	var land := Vector3(to.x, G.world.ground(to.x, to.z), to.z)
	var v := (land - from) / t
	v.y += 0.5 * 14.0 * t
	G.fx.p(Fx.GLOW, from, v, 1.5, 1.3, t, col, 14.0)
	G.fx.p(Fx.SHARD, from, v, 0.8, 0.8, t, col.lightened(0.4), 14.0)
	if after == "poison":
		G.spells.later(t, func():
			var z := Spells.Zone.new()
			z.kind = "poison"
			z.pos = land
			z.r = r * 1.1
			z.dur = 5.0
			z.dmg = dmg * 0.35
			G.spells.zones.append(z))


func shockwave(pos: Vector3, spd: float, dmg: float, src: Enemy) -> void:
	waves.append({"p": pos, "r": 1.0, "v": spd, "d": dmg, "src": src, "hit": false, "m": G.fx.tele(3, pos, Vector3.FORWARD, Vector2.ONE * 2.0, Color("ff7a4d"))})


func _update_waves(dt: float) -> void:
	for w: Dictionary in waves.duplicate():
		w.r += w.v * dt * (0.22 if G.spells.time_t > 0.0 else 1.0)
		if w.m:
			w.m.scale = Vector3(w.r * 2.0, 1, w.r * 2.0)
			w.m.material_override.set_shader_parameter("inner", maxf(1.0 - 1.3 / w.r, 0.0))
			w.m.material_override.set_shader_parameter("progress", 1.0)
		var d := G.dist(w.p, G.player.position)
		if not w.hit and absf(d - w.r + 0.6) < 0.75:
			w.hit = true
			G.player.hurt(w.d, w.src if is_instance_valid(w.src) else null)
		if w.r > 20.0:
			G.fx.tele_free(w.m)
			waves.erase(w)


# ---------------------------------------------------------------- frame
func update(dt: float) -> void:
	var pp := G.player.position
	_safe = G.world.from_hub(pp) < (24.0 if G.world.wid == 0 else 19.0) and boss == null and not rift_on
	_lures.clear()
	for z: Spells.Zone in G.spells.zones:
		if z.kind == "guardian":
			_lures.append([z.pos, 8.5])
		elif z.kind == "mirror" and P.spell_lv("mirror") >= 4:
			_lures.append([z.pos, 14.0])
	var near := false
	for e: Enemy in enemies.duplicate():
		if e.dead:
			continue
		e.update(dt)
		if e.dead:
			continue
		var d := G.dist(e.position, pp)
		if e.awake and d < 19.0 and e.def.get("dmg", 0) > 0:
			near = true
		if d > (52.0 if e.group == "" else 64.0) and not e is Boss and not rift_on:
			if e.group.begins_with("camp"):
				P.camps[e.group] = 0.0   # left unfinished, so it will be there next time
			enemies.erase(e)
			e.queue_free()
	_combat_t = 2.2 if near else maxf(_combat_t - dt, 0.0)
	if not near and _combat_t <= 0.0:
		G.player.candle_used = false
		G.player.crane_used = false
	for s in steer.duplicate():
		var sh: Spells.Shot = s[0]
		if sh.life <= 0.0 or not sh.hostile or not sh in G.spells.shots:
			steer.erase(s)
			continue
		if s[1] > 0.0:
			sh.vel = sh.vel.slerp(G.dir_to(sh.pos, pp) * sh.vel.length(), minf(dt * s[1], 1.0)) if sh.vel.length() > 0.1 else sh.vel
		if s[2] != 0.0:
			sh.vel = sh.vel.rotated(Vector3.UP, s[2] * dt)
	_update_hazards(dt)
	_update_waves(dt)
	_update_drops(dt)
	remains.update(dt)
	_ambient(dt)
	_scan -= dt
	if _scan <= 0.0:
		_scan = 0.2
		_scan_pois()
	_update_puzzle(dt)
	_update_beacon(dt)
	if pet == null or pet.id != P.pet:
		if pet:
			pet.queue_free()
			pet = null
		if P.pet != "":
			pet = Familiar.new()
			add_child(pet)
			pet.setup(P.pet)
	if pet:
		pet.update(dt)
	if rift_on:
		_update_rift(dt)
	elif boss == null and trial_b.is_empty():
		_update_event(dt)
	_tutorial()
	if boss and not rift_on:
		var c := Vector3(boss_poi.x, 0, boss_poi.z)
		var rel := G.flat(pp) - c
		var lim: float = boss_poi.rad + 3.0
		if rel.length() > lim and not G.player.airborne():
			var q := c + rel.normalized() * lim
			G.player.position = Vector3(q.x, pp.y, q.z)
	var reg := G.world.region_at(pp)
	if reg != region:
		region = reg
		if not rift_on and boss == null and P.tutorial >= 3:
			var warn := "" if P.level + 3 >= DB.REGION_LEVEL[reg] else "Level %d monsters. Tread softly" % DB.REGION_LEVEL[reg]
			G.hud.banner(DB.REGIONS[reg], warn, DB.REGION_COLOR[reg])
	Sfx.music("boss" if boss else ("battle" if rift_on or (enemies.size() > 4 and in_combat()) or event.get("k", "") in ["ambush", "tear", "titan", "rival", "nemesis", "ley"] or event.get("wave", 0) > 0 else DB.REGION_MUSIC[reg]))


# ---------------------------------------------------------------- places
func _node_for(q: Dictionary) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(q.x, G.world.ground(q.x, q.z), q.z)
	match q.kind:
		"shrine":
			_mesh(root, "shrine")
			_glyph(root, q.spell, Vector3(0, 1.95, -0.36), 0.85, DB.SPELLS[q.spell].color)
			G.world.add_solid(q.x, q.z - 0.7, 1.0) if not q.has("solid") else null
		"waystone":
			_mesh(root, "waystone")
			G.world.add_solid(q.x, q.z, 0.8) if not q.has("solid") else null
		"gate":
			_mesh(root, "gate")
			var p := _mesh(root, "gate_portal")
			p.name = "portal"
		"board":
			_mesh(root, "board")
			G.world.add_solid(q.x, q.z, 1.0) if not q.has("solid") else null
		"skygate":
			_mesh(root, "skygate")
			_mesh(root, "skygate_disc").name = "portal"
		"beacon":
			var m := _mesh(root, "beacon")
			m.name = "tower"
			G.world.add_solid(q.x, q.z, 1.1) if not q.has("solid") else null
		"nest":
			if not q.id in P.nests:
				_mesh(root, "nest").name = "egg"
		"keeper", "brewer", "tamer", "scribe", "outfitter":
			var r := Rig.make(q.kind)
			r.name = "rig"
			root.add_child(r)
			if q.kind == "brewer":
				var pot := _mesh(root, "cauldron")
				pot.position = Vector3(-1.5, 0, 0.6)
				if not q.has("solid"):
					G.world.add_solid(q.x - 1.5, q.z + 0.6, 0.6)
		"smith":
			var r := Rig.make("smith")
			r.name = "rig"
			root.add_child(r)
			var an := _mesh(root, "anvil")
			an.position = Vector3(1.5, 0, 0.7)
			if not q.has("solid"):
				G.world.add_solid(q.x + 1.5, q.z + 0.7, 0.6)
		"chest":
			var r := Rig.make("chest")
			r.name = "rig"
			root.add_child(r)
			if q.id in P.chests:
				r.parts["lid"].rotation.x = -1.9
		"runes":
			for i in 4:
				var s := _mesh(root, "runestone")
				var a := i * PI / 2 + 0.785
				s.position = Vector3(cos(a), 0, sin(a) * 0.8) * 5.0
				if not q.has("solid"):
					G.world.add_solid(q.x + s.position.x, q.z + s.position.z, 0.5)
	q.solid = true
	return root


func _mesh(root: Node3D, model: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ModelLib.mesh(model)
	m.material_override = G.spells._spikes.material_override
	root.add_child(m)
	return m


## A sigil as a glowing ribbon standing in the world.
func _glyph(root: Node3D, id: String, at: Vector3, size: float, col: Color) -> MeshInstance3D:
	var pts := Recognizer.shape(id)
	var v := PackedVector3Array()
	for i in range(1, pts.size()):
		var a := Vector3(pts[i - 1].x, -pts[i - 1].y, 0) * size * 0.5
		var b := Vector3(pts[i].x, -pts[i].y, 0) * size * 0.5
		var d := (b - a).normalized() * 0.035
		var s := Vector3(-d.y, d.x, 0) * 1.6
		a -= d
		b += d
		v.append_array([a - s, a + s, b + s, a - s, b + s, b - s])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = glyph_mat(col)
	root.add_child(mi)
	return mi


func glyph_mat(col: Color) -> StandardMaterial3D:
	if not _glyph_mat.has(col):
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sm.albedo_color = col
		_glyph_mat[col] = sm
	return _glyph_mat[col]


func _scan_pois() -> void:
	var pp := G.player.position
	for id in _poi_nodes:
		var disc = _poi_nodes[id].get_node_or_null("portal")
		if disc:
			G.fx.p(Fx.STAR, _poi_nodes[id].position + Vector3(randf_range(-1, 1), randf_range(1.2, 3.2), 0.2), Vector3(0, 0.6, 1.0), 0.8, 0.0, 0.8, Color("c9b0ff"))
	var cx := clampi(int((pp.x + 384.0) / 32.0), 0, 23)
	var cz := clampi(int((pp.z + 384.0) / 32.0), 0, 23)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var i := clampi(cz + dz, 0, 23) * 24 + clampi(cx + dx, 0, 23)
			P.explored[i] = 1
	var best := {}
	var bd := 5.5
	for q: Dictionary in G.world.pois:
		var d := Vector2(pp.x - q.x, pp.z - q.z).length()
		if d < 62.0 and not _poi_nodes.has(q.id):
			_poi_nodes[q.id] = _node_for(q)
		elif d > 74.0 and _poi_nodes.has(q.id):
			_poi_nodes[q.id].queue_free()
			_poi_nodes.erase(q.id)
		if q.kind == "camp" and d < 34.0 and not rift_on and trial_b.is_empty():
			_camp(q)
		if q.kind == "runes" and d < 11.0 and not q.id in P.runes and _puzzle.get("id", "") != q.id:
			_start_puzzle(q)
		if q.kind == "waystone" and d < 7.0 and not q.id in P.waystones:
			P.waystones.append(q.id)
			P.home = Vector3(q.x, 0, q.z + 3.0)
			G.hud.banner(q.name, "Waystone woken. You can travel here from the map", Color("ffd166"))
			Sfx.play("learn", -4.0)
			G.fx.burst(Vector3(q.x, pp.y + 2, q.z), Color("ffd166"), 26, 8.0, 0.6, 1.0)
			P.save_game()
		if d < bd + q.rad * 0.3 and d < bd + 4.0 and _offer(q).size() > 0:
			bd = d
			best = q
	if event.get("k", "") == "merchant" and G.dist(event.pos, pp) < 5.0:
		action = {"text": "Trade", "f": func(): G.hud.open("shop")}
	elif event.has("act") and G.dist(event.pos, pp) < 5.0:
		action = event.act
	elif best.is_empty() or not enemies.is_empty() and in_combat() and best.kind != "boss":
		action = {}
	else:
		action = _offer(best)
	if rift_on or P.tutorial < 3:
		action = {}
	if P.home == Vector3(0, 0, 9) and P.waystones.is_empty():
		P.waystones.append(G.world.poi("waystone").id)


func _offer(q: Dictionary) -> Dictionary:
	match q.kind:
		"shrine":
			if rift_on: return {}
			var known := P.spells.has(q.spell)
			if known and int(P.spells[q.spell].stars) >= 3: return {}
			return {"text": "Retry trial" if known else "Begin trial", "f": func(): G.hud.trial(q.spell)}
		"gate":
			return {"text": "Enter the gate", "f": func(): G.hud.open("gate")}
		"board":
			return {"text": "Read contracts", "f": func(): G.hud.open("contracts")}
		"keeper":
			return {"text": "Talk to Orla", "f": func(): G.hud.open("spells")}
		"brewer":
			return {"text": "Buy potions", "f": func(): G.hud.open("brewer")}
		"tamer":
			return {"text": "See the familiars", "f": func(): G.hud.open("tamer")}
		"scribe":
			return {"text": "Ink a spell", "f": func(): G.hud.open("scribe")}
		"outfitter":
			return {"text": "Try on outfits", "f": func(): G.hud.open("outfitter")}
		"skygate":
			return {"text": "Step through", "f": func(): G.hud.open("worlds")}
		"nest":
			if q.id in P.nests: return {}
			return {"text": "Hatch the egg", "f": func(): _hatch(q)}
		"beacon":
			if beacon_key(q) in P.beacons or not trial_b.is_empty() or boss: return {}
			return {"text": "Light the beacon", "f": func(): _start_beacon(q)}
		"chest":
			if q.id in P.chests: return {}
			return {"text": "Open chest", "f": func(): _open_chest(q)}
		"smith":
			return {"text": "Visit the smith", "f": func(): G.hud.open("smith")}
		"boss":
			var teach: String = DB.BOSSES[q.boss].get("teaches", "")
			if boss: return {}
			if q.boss in P.bosses and teach != "" and (not P.spells.has(teach) or int(P.spells[teach].stars) < 3):
				return {"text": "Master Trial: %s" % DB.SPELLS[teach].name, "f": func(): G.hud.trial(teach)}
			if q.boss in P.bosses:
				var tier := mini(int(P.nightmares.get(q.boss, 0)) + 1, 5)
				return {"text": "Nightmare %s: %s" % [Lore.NUMERALS[tier - 1], DB.BOSSES[q.boss].name], "f": func(): start_boss(q.boss, q, tier)}
			if DB.has_beacons(q.boss) and P.lit_beacons(q.region) < 2:
				return {"text": "Sealed: %d of 2 beacons lit" % P.lit_beacons(q.region), "f": func(): G.hud.banner("The way is dark", "Light both beacons in %s first" % DB.REGIONS[q.region], Color("ffb43a"))}
			if not P.proven(q.region):
				return {"text": "Sealed: %d of %d deeds done" % [P.deeds_done(q.region), P.deeds_need(q.region)], "f": func(): G.hud.open("contracts")}
			return {"text": "Wake %s (level %d)" % [DB.BOSSES[q.boss].name, DB.BOSSES[q.boss].lv], "f": func(): start_boss(q.boss, q)}
		"waystone":
			return {"text": "Travel", "f": func(): G.hud.open("map")}
	return {}


func _open_chest(q: Dictionary) -> void:
	if q.id in P.chests:
		return
	P.chests.append(q.id)
	P.progress("chest", 1)
	Sfx.play("chest")
	var pos := Vector3(q.x, G.world.ground(q.x, q.z), q.z)
	if _poi_nodes.has(q.id):
		var r: Rig = _poi_nodes[q.id].get_node("rig")
		create_tween().tween_property(r.parts["lid"], "rotation:x", -1.9, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	G.fx.burst(pos + Vector3(0, 1, 0), Color("ffd34d"), 26, 9.0, 0.5, 0.9, Fx.STAR)
	var lv: int = DB.REGION_LEVEL[q.region]
	for i in 5:
		drop("gold", pos, 4 + lv)
	for i in 3:
		drop("essence", pos, 5 + lv)
	if P.level >= 6 and randf() < 0.3 or q.get("rich", false):
		drop("ink", pos, 1)
	for i in 2:
		drop("herb", pos, 1)
	if q.get("rich", false):
		G.hud.banner("Nobody walks here", "A hidden isle, and all of it yours", Color("ffd34d"))
		for i in 6:
			drop("gold", pos, 14 + lv * 3)
			drop("essence", pos, 14 + lv * 2)
		drop("ink", pos, 1)
	reward_relic(1.0 if P.chests.size() <= 1 or q.get("rich", false) else 0.45)
	P.save_game()


func reward_relic(chance: float) -> void:
	if randf() > chance:
		return
	var id := P.roll_relic()
	if id != "":
		P.give_relic(id)
		G.hud.relic_card(id)


# ---------------------------------------------------------------- beacons and nests
func beacon_key(q: Dictionary) -> String:
	return "r%d_%s" % [q.region, q.id]


func _start_beacon(q: Dictionary) -> void:
	if not event.is_empty():
		_event_end(true)
	trial_b = {"q": q, "wave": 0, "wait": 1.2}
	action = {}
	G.hud.banner("Hold the beacon", "Three waves. Stay close to the light", Color("ffb43a"))
	Sfx.play("roar", -4.0, 1.4)


func _update_beacon(dt: float) -> void:
	for id in _poi_nodes:
		var t = _poi_nodes[id].get_node_or_null("tower")
		if t:
			var lit := P.beacons.any(func(b): return b.ends_with("_" + id))
			if lit or trial_b.get("q", {}).get("id", "") == id:
				var k: float = 1.0 if lit else 0.35 + trial_b.wave * 0.15
				if randf() < 0.7 * G.fx.density:
					G.fx.p(Fx.GLOW, _poi_nodes[id].position + Vector3(randf_range(-.3, .3), 3.5, randf_range(-.3, .3)), Vector3(0, 3.4 * k, 0), 1.5 * k, 0.1, 0.7, Color("ff9a3d") if randf() < 0.6 else Color("ffe27a"))
	if trial_b.is_empty():
		return
	var q: Dictionary = trial_b.q
	var c := Vector3(q.x, 0, q.z)
	if G.dist(G.player.position, c) > 30.0 or not G.player.alive:
		G.hud.toast("The flame gutters out.", Color("b8c0cc"))
		for e: Enemy in enemies:
			if e.group == "beacon":
				e.group = ""
		trial_b = {}
		return
	if enemies.any(func(e): return e.group == "beacon"):
		return
	trial_b.wait -= dt
	if trial_b.wait > 0.0:
		return
	if trial_b.wave >= 3:
		P.beacons.append(beacon_key(q))
		trial_b = {}
		P.stats.events += 1
		P.progress("event", 1)
		P.add_xp(60 + P.level * 14)
		Sfx.play("learn")
		G.fx.explosion(Vector3(q.x, G.world.ground(q.x, q.z) + 3.4, q.z), Color("ffb43a"), 9.0)
		G.fx.add_shake(0.6)
		for i in 8:
			drop("gold", c + Vector3(0, G.player.position.y, 2), 8 + P.level * 2)
			drop("essence", c + Vector3(0, G.player.position.y, 2), 6 + P.level)
		reward_relic(0.5)
		var n := P.lit_beacons(q.region)
		G.hud.banner("Beacon lit", "The ruler of %s can be reached" % DB.REGIONS[q.region] if n >= 2 else "One more in %s" % DB.REGIONS[q.region], Color("ffb43a"))
		P.save_game()
		return
	trial_b.wave += 1
	trial_b.wait = 1.4
	G.hud.banner("Wave %d of 3" % trial_b.wave, "", Color("ff6b5e"))
	for i in 2 + trial_b.wave / 2:
		var a: float = i * TAU / (2 + trial_b.wave / 2) + randf()
		for e in _pack(c + Vector3(cos(a), 0, sin(a)) * 12.0, q.region, 2 + trial_b.wave / 2, "beacon", 0.0 if trial_b.wave < 3 or i > 0 else 1.0):
			e.awake = true
			G.fx.explosion(e.position, Color("ff8a3d"), 1.6)
	Sfx.play("spawn")


func _hatch(q: Dictionary) -> void:
	if q.id in P.nests:
		return
	P.nests.append(q.id)
	var pos := Vector3(q.x, G.world.ground(q.x, q.z), q.z)
	var egg = _poi_nodes[q.id].get_node_or_null("egg") if _poi_nodes.has(q.id) else null
	if egg:
		egg.queue_free()
	G.fx.explosion(pos + Vector3(0, 0.6, 0), Color("fff0b0"), 3.0)
	G.fx.burst(pos + Vector3(0, 0.8, 0), Color("fff6dc"), 20, 7.0, 0.4, 0.8, Fx.SHARD, 12.0, 0.2)
	var h := P.hatch()
	P.save_game()
	G.cinema.hatch(pos, h.id, func(): G.hud.pet_card(h.id, h.new))


# ---------------------------------------------------------------- crossing worlds
## Everything standing in the old land has to go before the new one loads.
func leave_world() -> void:
	reset()
	for id in _poi_nodes:
		_poi_nodes[id].queue_free()
	_poi_nodes.clear()


# ---------------------------------------------------------------- camps
func _camp(q: Dictionary) -> void:
	var g: String = q.id
	if enemies.any(func(e): return e.group == g) or boss:
		return
	if Time.get_unix_time_from_system() - float(P.camps.get(g, 0.0)) < 900.0:
		return
	if P.tutorial < 3:
		return
	P.camps[g] = Time.get_unix_time_from_system()   # one try per visit; cleared below if the player leaves
	var c := Vector3(q.x, 0, q.z)
	_pack(c, q.region, 5 + mini(P.level / 5, 3), g, 1.0)
	for e: Enemy in enemies:
		if e.group == g:
			e.home = e.position


func _group_done(g: String, pos: Vector3) -> void:
	if g.begins_with("camp"):
		P.progress("camp", 1)
		G.hud.banner("Camp cleared", "", Color("ffd34d"))
		Sfx.play("chest")
		for i in 6:
			drop("gold", pos, 6 + P.level)
		for i in 3:
			drop("essence", pos, 6 + P.level)
		reward_relic(0.3)
	elif g == "ambush":
		_event_win()
	elif g == "imp":
		_event_win()


# ---------------------------------------------------------------- rune circles
func _start_puzzle(q: Dictionary) -> void:
	if boss or rift_on:
		return
	var known: Array = P.deck.duplicate()
	if known.size() < 3:
		return
	known.shuffle()
	var glyphs := []
	for i in 4:
		glyphs.append(known[i % known.size()])
	var ordered: bool = hash(q.id) % 2 == 0
	_puzzle = {"id": q.id, "q": q, "g": glyphs, "lit": [], "t": 0.0, "ordered": ordered, "nodes": [], "show": 0.0}
	var root: Node3D = _poi_nodes.get(q.id)
	if root == null:
		_puzzle = {}
		return
	for i in 4:
		_puzzle.nodes.append(_glyph(root.get_child(i), glyphs[i], Vector3(0, 1.2, 0.3), 0.62, Color("8f9bb8")))
	G.hud.banner("Rune circle", "Cast the four sigils in the order the stones glow" if ordered else "Light all four stones within 20 seconds", Color("8ff2ff"))


func _update_puzzle(dt: float) -> void:
	if _puzzle.is_empty():
		return
	var q: Dictionary = _puzzle.q
	if G.dist(G.player.position, Vector3(q.x, 0, q.z)) > 17.0 or not _poi_nodes.has(q.id):
		for m in _puzzle.nodes:
			if is_instance_valid(m):
				m.queue_free()
		_puzzle = {}
		return
	_puzzle.show += dt
	if _puzzle.ordered and _puzzle.lit.is_empty():
		var k := int(_puzzle.show / 0.6) % 7
		for i in 4:
			_puzzle.nodes[i].material_override = glyph_mat(Color("ffffff") if i == k else Color("66718c"))
	if not _puzzle.ordered and _puzzle.lit.size() > 0:
		_puzzle.t -= dt
		if _puzzle.t <= 0.0:
			_puzzle_reset()


func _puzzle_reset() -> void:
	_puzzle.lit = []
	_puzzle.show = 0.0
	Sfx.play("fizzle")
	for i in 4:
		_puzzle.nodes[i].material_override = glyph_mat(Color("8f9bb8"))


func puzzle_cast(id: String) -> void:
	if _puzzle.is_empty():
		return
	var n: Array = _puzzle.lit
	var pick := -1
	if _puzzle.ordered:
		if _puzzle.g[n.size()] == id:
			pick = n.size()
		elif n.size() > 0:
			_puzzle_reset()
			return
	else:
		for i in 4:
			if _puzzle.g[i] == id and not i in n:
				pick = i
				break
	if pick < 0:
		return
	if n.is_empty():
		_puzzle.t = 20.0
	n.append(pick)
	_puzzle.nodes[pick].material_override = glyph_mat(DB.SPELLS[id].color)
	var q: Dictionary = _puzzle.q
	var a := pick * PI / 2 + 0.785
	var p := Vector3(q.x, G.player.position.y + 1.2, q.z) + Vector3(cos(a), 0, sin(a) * 0.8) * 5.0
	G.fx.beam(G.player.position + Vector3(0, 1.5, 0), p, DB.SPELLS[id].color, 0.5, 0.3)
	G.fx.burst(p, DB.SPELLS[id].color, 12, 5.0, 0.4, 0.6)
	Sfx.play("res%d" % (n.size() + 1), 0.0, 1.0, 0.0)
	if n.size() == 4:
		P.runes.append(q.id)
		P.progress("runes", 1)
		G.hud.banner("The stones wake", "A gift, and a little more magic", Color("8ff2ff"))
		Sfx.play("learn")
		P.add_xp(20 + P.level * 8)
		for i in 6:
			drop("essence", Vector3(q.x, G.player.position.y, q.z), 10 + P.level)
		reward_relic(1.0)
		_puzzle = {}
		P.save_game()


# ---------------------------------------------------------------- seals
## Drawing the next sigil on a seal chips it, whatever that spell's cooldown is.
func try_unlock(id: String) -> bool:
	var best: Enemy = null
	var bd := 26.0
	for e: Enemy in enemies:
		if e.dead or e.locks.is_empty() or e.locks[0] != id:
			continue
		var d := G.dist(e.position, G.player.position)
		if d < bd:
			bd = d
			best = e
	if best == null:
		return false
	best.locks.pop_front()
	var c: Color = DB.SPELLS[id].color
	G.fx.beam(G.player.position + Vector3(0, 1.5, 0), best.position + Vector3(0, best.height, 0), c, 0.6, 0.25)
	G.fx.burst(best.position + Vector3(0, best.height, 0), c, 16, 7.0, 0.5, 0.6, Fx.SHARD, 8.0)
	Sfx.play("res%d" % clampi(best.lock_max - best.locks.size(), 1, 6), 0.0, 1.0, 0.0)
	if best.locks.is_empty():
		if best is Boss:
			best.seal_broken()
		else:
			G.fx.number(best.position + Vector3(0, best.height, 0), "UNSEALED", Color("ffe27a"), 1.3)
			best.stagger(2.0)
			best.damage(best.max_hp * 0.3, "parry", {})
	return true


# ---------------------------------------------------------------- world events
func _update_event(dt: float) -> void:
	if event.is_empty():
		if _safe or P.tutorial < 3 or in_combat():
			return
		event_cd -= dt
		if event_cd <= 0.0:
			_start_event()
		return
	event.t -= dt
	var pp := G.player.position
	match event.k:
		"starfall":
			event.tick -= dt
			if event.tick <= 0.0 and event.t > 4.0:
				event.tick = 1.15
				var p := _spot_near(event.pos, 11.0)
				G.fx.beam(p + Vector3(6, 18, -3), p, Color("fff0b0"), 0.7, 0.4)
				G.fx.explosion(p, Color("fff0b0"), 1.8)
				Sfx.play("star", -10.0, 1.3)
				drops.append({"k": "shard", "p": p + Vector3(0, 1, 0), "v": Vector3(0, 5, 0), "n": 1, "t": 0.0})
			if int(event.get("got", 0)) >= 8:
				_event_win()
		"imp":
			var e = event.get("e")
			if is_instance_valid(e) and not e.dead:
				event.pos = e.position
		"race":
			var node: Vector3 = event.path[event.i]
			event.pos = node
			G.fx.p(Fx.GLOW, node + Vector3(randf_range(-.3, .3), 1.4, randf_range(-.3, .3)), Vector3(0, 1.4, 0), 1.6, 0.0, 0.5, Color("8cf7c8"))
			if Engine.get_process_frames() % 20 == 0:
				G.fx.ring(node + Vector3(0, 1.2, 0), Color("8cf7c8"), 0.6, 2.2, 0.5)
			if G.dist(node, pp) < 2.6:
				event.i += 1
				event.t += 2.7
				Sfx.play("res%d" % clampi(event.i, 1, 6), 0.0, 1.0 + maxi(event.i - 6, 0) * 0.08, 0.0)
				G.fx.burst(node + Vector3(0, 1.4, 0), Color("8cf7c8"), 14, 7.0, 0.5)
				if event.i >= event.path.size():
					_event_win()
		"tear":
			event.tick -= dt
			var c: Vector3 = event.pos + Vector3(0, 2.0, 0)
			G.fx.p(Fx.STREAK, c + Vector3(randf_range(-1, 1), randf_range(-1.6, 1.6), 0) * 0.9, Vector3(0, randf_range(-6, 6), 0), 0.4, 0.0, 0.35, Color("c06bff"), 0.0, 0.0, 1.0, 7.0)
			if event.tick <= 0.0:
				event.tick = 6.5
				for e in _pack(event.pos, region if region != 5 else 4, 2, "tear"):
					e.awake = true
				Sfx.play("spawn")
		"merchant":
			if is_instance_valid(event.node):
				event.node.animate("biped", dt, 0.0)
				event.node.rotation.y = lerp_angle(event.node.rotation.y, atan2(pp.x - event.pos.x, pp.z - event.pos.z), dt * 4.0)
		_:
			_more_event_update(dt)
	if event.is_empty():
		return
	if event.t <= 0.0 or G.dist(event.pos, pp) > 70.0:
		_event_end(event.k == "merchant")


func _spot_near(c: Vector3, r: float) -> Vector3:
	for i in 8:
		var p := c + Vector3(randf_range(-r, r), 0, randf_range(-r, r))
		if not G.world.blocked(p.x, p.z):
			return Vector3(p.x, G.world.ground(p.x, p.z), p.z)
	return Vector3(c.x, G.world.ground(c.x, c.z), c.z)


func _start_event(force := "") -> void:
	var kinds := ["starfall", "imp", "race", "ambush", "merchant", "tear"] + _more_events()
	# None of the last three, so a stretch of road never deals the same hand twice.
	var past: Array = P.get_meta("past_events", [])
	kinds = kinds.filter(func(x): return not x in past)
	if P.deck.size() < 3 or P.level < 4:
		kinds.erase("tear")
	if P.gold < 60:
		kinds.erase("merchant")
	var k: String = force if force != "" else kinds.pick_random()
	var p := _ring_spot(12.0, 18.0)
	if p == Vector3.INF:
		event_cd = 6.0
		return
	past.append(k)
	P.set_meta("past_events", past.slice(-3))
	p.y = G.world.ground(p.x, p.z)
	match k:
		"starfall":
			event = {"k": k, "t": 26.0, "pos": p, "tick": 0.5, "got": 0, "text": "Stars are falling. Catch 8", "col": Color("fff0b0"), "ambient": false}
		"imp":
			var e := spawn("imp", maxi(P.level, 1), p)
			e.awake = true
			e.group = "imp"
			event = {"k": k, "t": 28.0, "pos": p, "e": e, "text": "A Gilded Imp. Catch it before it slips away", "col": Color("ffd34d"), "ambient": false}
		"ambush":
			event = {"k": k, "t": 75.0, "pos": G.player.position, "text": "Ambush", "col": Color("ff6b5e"), "ambient": false}
			for i in 3:
				var a := i * TAU / 3.0 + randf()
				for e in _pack(G.player.position + Vector3(cos(a), 0, sin(a)) * 13.0, G.world.region_at(p), 2 + mini(P.level / 7, 2), "ambush", 0.5 if i == 0 else 0.0):
					e.awake = true
					G.fx.explosion(e.position, Color("c06bff"), 1.6)
			Sfx.play("roar", -4.0, 1.3)
		"race":
			var path := [p]
			var d := G.dir_to(G.player.position, p)
			for i in 9:
				for tr in 10:
					var nd := d.rotated(Vector3.UP, randf_range(-1.0, 1.0) * (1.0 + tr * 0.2))
					var c: Vector3 = path[-1] + nd * randf_range(9.0, 13.0)
					if not G.world.blocked(c.x, c.z) and G.world.from_hub(c) > 28.0 and Vector2(c.x, c.z).length() < 330.0:
						d = nd
						path.append(Vector3(c.x, G.world.ground(c.x, c.z), c.z))
						break
			event = {"k": k, "t": 9.0, "pos": p, "path": path, "i": 0, "text": "Race the wisp. Don't let it fade", "col": Color("8cf7c8"), "ambient": false}
		"merchant":
			var r := Rig.make("merchant")
			add_child(r)
			r.position = p
			event = {"k": k, "t": 95.0, "pos": p, "node": r, "text": "A pedlar is nearby", "col": Color("ffcf5a"), "stock": _stock()}
		"tear":
			var kn: Array = P.deck.duplicate()
			kn.shuffle()
			event = {"k": k, "t": 55.0, "pos": p, "tick": 0.6, "seal": [kn[0], kn[1], kn[2 % kn.size()], kn[3 % kn.size()]], "text": "A tear in the world. Draw it shut", "col": Color("c06bff"), "ambient": false}
		_:
			event = _more_event(k, p)
			event.merge({"k": k, "pos": p, "ambient": false})
	G.hud.banner(event.text, "", event.col)
	Sfx.play("warn")


func tear_cast(id: String) -> bool:
	if event.get("k", "") != "tear" or event.seal.is_empty() or event.seal[0] != id:
		return false
	event.seal.pop_front()
	G.fx.beam(G.player.position + Vector3(0, 1.5, 0), event.pos + Vector3(0, 2, 0), DB.SPELLS[id].color, 0.7, 0.3)
	Sfx.play("res%d" % (4 - event.seal.size()), 0.0, 1.0, 0.0)
	if event.seal.is_empty():
		G.fx.explosion(event.pos + Vector3(0, 1.5, 0), Color("c06bff"), 7.0)
		G.spells.area(event.pos, 14.0, 60.0 * P.power(), "parry", {"push": 10.0})
		G.fx.add_shake(0.8)
		_event_win()
	return true


func _event_win() -> void:
	var c: Color = event.col
	var pos := G.player.position
	P.stats.events += 1
	P.progress("event", 1)
	P.add_xp(18 + P.level * 9)
	for i in 5:
		drop("gold", pos + G.player.face * 2.0, 6 + P.level * 2)
	for i in 4:
		drop("essence", pos + G.player.face * 2.0, 5 + P.level)
	G.hud.banner({"starfall": "Pockets full of sky", "imp": "Caught it", "race": "Faster than light", "ambush": "Ambush broken", "tear": "The tear is closed"}.get(event.k, event.get("won", "Done")), "", c)
	Sfx.play("chest")
	reward_relic(event.get("relic", 0.22))
	_event_end(true)
	P.save_game()


func _event_end(quiet := false) -> void:
	if not quiet:
		G.hud.toast({"imp": "The imp got away.", "race": "The wisp faded.", "starfall": "The sky is quiet again.", "tear": "The tear closed on its own."}.get(event.k, event.get("lost", "It passed.")), Color("b8c0cc"))
	if event.has("node"):
		G.fx.burst(event.pos + Vector3(0, 1, 0), event.col, 16, 6.0, 0.5)
	for e: Enemy in enemies.duplicate():
		if e.group == "imp":
			enemies.erase(e)
			e.queue_free()
		elif e.group in ["tear", "ambush", "event", "rain", "ley"]:
			e.group = ""
	drops = drops.filter(func(d): return d.k != "shard")
	_clear_event()
	event_cd = randf_range(45.0, 80.0)


## Forgets the event and whatever it put in the world.
func _clear_event() -> void:
	if is_instance_valid(event.get("node")):
		event.node.queue_free()
	G.fx.tele_free(event.get("mark"))
	event = {}


func _stock() -> Array:
	var out := []
	var r1 := P.roll_relic()
	if r1 != "":
		out.append({"k": "relic", "id": r1, "cost": 160 + P.level * 14})
	out.append({"k": "essence", "n": 40 + P.level * 6, "cost": 60 + P.level * 7})
	out.append({"k": "ink", "id": DB.INKS.keys().pick_random(), "cost": 120 + P.level * 12})
	out.append({"k": "heal", "cost": 25 + P.level * 2})
	out.append({"k": "boon", "cost": 220 + P.level * 22})
	return out


# ---------------------------------------------------------------- bosses
func start_boss(id: String, q: Dictionary, nm := 0) -> void:
	clear_enemies()
	nightmare = nm
	if not event.is_empty():
		_event_end(true)
	action = {}
	boss_poi = q
	G.player.refill()
	var at := Vector3(q.x, 0, q.z)
	boss = Boss.new()
	add_child(boss)
	var lv: int = DB.BOSSES[id].lv
	if rift_on:
		lv = maxi(P.level, 5) + floor_n / 2
	elif nm > 0:
		lv = maxi(P.level, lv) + nm * 2
		muts = Lore.NIGHTMARES[nm - 1].muts.duplicate()
	boss.setup_boss(id, lv, Vector3(at.x, G.world.ground(at.x, at.z), at.z))
	if nm > 0:
		boss.max_hp *= 1.0 + nm * 0.15
		boss.hp = boss.max_hp
	enemies.append(boss)
	G.world.storm = 1.0
	Sfx.play("roar")
	G.fx.explosion(boss.position, DB.BOSSES[id].col, 7.0)
	G.fx.add_shake(1.0)
	G.hud.banner(DB.BOSSES[id].name, "Nightmare %s. %s" % [Lore.NUMERALS[nm - 1], Lore.NIGHTMARES[nm - 1].t] if nm > 0 else DB.BOSSES[id].title, DB.BOSSES[id].col)
	G.cinema.boss_intro(boss, not rift_on and nm == 0 and P.first_time("intro_" + id))


func _boss_down(b: Boss) -> void:
	var id := b.bid
	var pos := b.position
	boss = null
	G.world.storm = 0.4 if rift_on else 0.0
	G.player.hush.clear()
	for h: Hazard in hazards:
		G.fx.tele_free(h.mark)
	hazards.clear()
	for e: Enemy in enemies.duplicate():
		if e.group == "boss":
			e.damage(e.max_hp * 5.0, "parry", {"raw": true})
	G.spells.shots = G.spells.shots.filter(func(s): return not s.hostile)
	for i in 10:
		drop("gold", pos, 10 + b.level * 2)
	for i in 8:
		drop("essence", pos, 10 + b.level * 2)
	P.add_xp(120 + b.level * 45)
	if rift_on:
		G.cinema.boss_down(b, false, Callable())
		return
	if nightmare > 0:
		var tier := nightmare
		var fresh := tier > int(P.nightmares.get(id, 0))
		nightmare = 0
		muts = []
		P.nightmares[id] = maxi(tier, int(P.nightmares.get(id, 0)))
		P.give_ink(DB.INKS.keys().pick_random())
		P.add_essence((120 + P.level * 8) * tier)
		G.hud.banner("Nightmare %s ended" % Lore.NUMERALS[tier - 1], "Ink, and a mountain of essence", b.def.col)
		Sfx.play("learn")
		P.save_game()
		G.cinema.boss_down(b, false, func(): reward_relic(1.0 if fresh else 0.25))
		return
	var first := not id in P.bosses
	if first:
		P.bosses.append(id)
		P.give_relic(b.def.relic)
		P.give_ink(DB.INKS.keys().pick_random())
	P.save_game()
	var card := func():
		if first:
			G.hud.boss_won(id)
	G.cinema.boss_down(b, true, (func(): G.cinema.epilogue(id, card)) if first and id in ["unspoken", "author"] else card)


# ---------------------------------------------------------------- the Rift
func enter_final() -> void:
	G.main.cross(0)
	var a := G.world.poi("arena")
	G.main.warp(Vector3(a.x, 0, a.z + 22.0))
	G.spells.later(1.2, func(): start_boss("unspoken", a))


func enter_rift() -> void:
	G.main.cross(0)
	reset()
	rift_on = true
	floor_n = 0
	muts = []
	rift_bonus = 0.0
	bless = 1                  # one for the road
	var a := G.world.poi("arena")
	room_poi = a
	G.main.warp(Vector3(a.x, 0, a.z + 10.0))
	G.world.storm = 0.4
	floor_clear = true
	floor_wait = 1.4


func rift_level() -> int:
	return maxi(P.level, 3) + floor_n * 2 / 3


## How far from the middle of a Rift room you can go.
func _room_rad() -> float:
	return minf(room_poi.rad, 31.0)


## Steps through a door. The Rift borrows the arenas of the whole island, a different one each floor.
func next_floor(mut: String, kind := "fight") -> void:
	floor_n += 1
	if floor_n % 5 == 0:
		kind = "boss"
	muts = [mut] if mut != "" else []
	rift_bonus += DB.MUTATORS[mut].bonus if mut != "" else 0.0
	floor_clear = false
	bless = Lore.ROOMS[kind].bless
	var last: String = room_poi.get("id", "")
	room_poi = G.world.poi("arena") if kind == "boss" else G.world.pois.filter(func(q): return q.kind in ["arena", "boss"] and q.id != last).pick_random()
	var a := room_poi
	var c := Vector3(a.x, 0, a.z)
	var lim := _room_rad()
	G.main.warp(c + Vector3(0, 0, lim * 0.45))
	for d: Dictionary in drops:      # nothing you earned gets left behind
		d.p = G.player.position + Vector3(0, 1, 0)
	G.hud.banner("Floor %d" % floor_n, Lore.ROOMS[kind].name + (". " + DB.MUTATORS[mut].name if mut != "" else ""), Lore.ROOMS[kind].col)
	room = {"k": kind, "t": 0.0, "tick": 0.6}
	if kind == "boss":
		var ids := DB.BOSSES.keys().filter(func(b): return b in P.bosses or b == "bramblemaw")
		start_boss(ids.pick_random(), a)
		return
	var n := (3 + floor_n / 2) * (2 if mut == "horde" else 1)
	if mut == "giants" or kind == "hall":
		n = 3 + floor_n / 4
	n = mini(n, 14)
	var all := DB.ENEMIES.keys().filter(func(k): return k != "imp" and DB.REGION_LEVEL[DB.ENEMIES[k].region] <= maxi(P.level, 20) + 4)
	all.shuffle()
	all = all.slice(0, 3)
	room.types = all
	_room_start(c, lim)
	if not kind in ["fight", "hall"]:
		floor_wait = 1.0
		return
	for i in n:
		G.spells.later(0.6 + i * 0.35, func():
			if not rift_on: return
			var t := randf() * TAU
			var p := c + Vector3(cos(t), 0, sin(t)) * randf_range(8, lim - 3.0)
			var e := spawn(all.pick_random(), rift_level(), p)
			e.awake = true
			e.group = "rift"
			if mut == "giants" or kind == "hall":
				e.make_elite()
			elif mut == "sealed":
				e.make_elite("sealed")
				e.max_hp *= 0.5
				e.hp = e.max_hp
			G.fx.explosion(p, Color("ff5d8f"), 1.6)
			Sfx.play("spawn"))
	floor_wait = 0.6 + n * 0.35 + 0.4


func _update_rift(dt: float) -> void:
	var c := Vector3(room_poi.x, 0, room_poi.z)
	var lim := _room_rad()
	for who: Node3D in [G.player] + enemies:
		var rel := G.flat(who.position) - c
		if rel.length() > lim and who != boss:
			var q := c + rel.normalized() * lim
			who.position = Vector3(q.x, who.position.y, q.z)
	_room_update(dt, c, lim)
	floor_wait -= dt
	if (has_mut("starrain") or has_mut("minefield")) and not floor_clear:
		_mut_rain -= dt
		if _mut_rain <= 0.0:
			_mut_rain = 0.7
			var t := randf() * TAU
			hazard("circle", G.player.position + Vector3(cos(t), 0, sin(t)) * randf() * 7.0, Vector3.ZERO, Vector2(2.4, 0), 1.2, 10.0 + P.level * 1.3, null, {"meteor": has_mut("starrain")})
	if floor_clear:
		if floor_wait <= 0.0 and floor_wait > -90.0 and G.player.alive:
			floor_wait = -100.0
			G.hud.open("rift")
	elif floor_wait <= 0.0 and enemies.is_empty() and boss == null:
		floor_clear = true
		floor_wait = 1.8
		P.stats.rift_best = maxi(P.stats.rift_best, floor_n)
		P.progress("room", 1)
		G.player.heal(P.max_hp() * (0.0 if Lore.ROOMS[room.k].get("free", false) else 0.15))
		P.add_xp(20 + P.level * 6)
		var e := P.add_essence(int((14 + floor_n * 5) * (1.0 + rift_bonus)))
		G.hud.banner("Floor %d clear" % floor_n, "+%d essence" % e, Color("7fe9ff"))
		Sfx.play("chest")
		if floor_n % 5 == 0:
			reward_relic(1.0)
		P.save_game()


func leave_rift() -> void:
	reset()
	G.main.warp(Vector3(0, 0, -10))


# ---------------------------------------------------------------- learning by doing
func _tutorial() -> void:
	match P.tutorial:
		0:
			if G.player.position.distance_to(P.home) > 4.0:
				P.tutorial = 1
				_tut_n = P.stats.casts
				Sfx.play("pickup")
		1:
			if P.stats.casts - _tut_n >= 3:
				P.tutorial = 2
				_tut_n = 0
				P.set_meta("tut_parry", P.stats.parries)
				Sfx.play("pickup")
		2:
			if enemies.is_empty() and _tut_n < 5:
				var e := spawn("slime", 1, G.player.position + Vector3(0, 0, -9).rotated(Vector3.UP, randf_range(-0.6, 0.6)))
				e.awake = true
				G.fx.explosion(e.position, Color("6fcf4b"), 1.6)
			_safe = false
			if _tut_n >= 3 or P.stats.parries > int(P.get_meta("tut_parry", 0)):
				P.tutorial = 3
				P.fill_contracts()
				Sfx.play("level")
				G.hud.banner("Now go wild", "Follow the gold arrow, or don't", Color("ffd98a"))
				P.save_game()


func tutorial_text() -> String:
	match P.tutorial:
		0: return "Slide your left thumb to walk"
		1: return "Swipe fast on the right side to throw Ember"
		2: return "When the white ring closes on you, tap the right side to parry"
	return ""
