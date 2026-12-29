class_name Boss
extends Enemy
## Big monsters: a move list per boss, three phases, and a sigil seal between them.

var bid := ""
var phase_n := 0
var move_name := ""
var last_move := ""
var seal_t := 0.0
var segs: Array = []
var trail: Array = []
var step := 0
var timer := 0.0
var base := 0.0


func setup_boss(b: String, lv: int, pos: Vector3) -> void:
	bid = b
	id = b
	def = DB.BOSSES[b]
	level = lv
	rig = Rig.make(def.worm[0] if def.has("worm") else b)
	_finish(pos)
	awake = true
	max_hp *= 2.4 if lv < 9 else 3.4
	hp = max_hp
	dmg = def.dmg * (1.0 + (lv - 1) * 0.07) * (1.0 + DB.beyond(lv) * 0.75) * (1.0 + P.arcana.size() * 0.03)
	cd = 1.6
	if def.has("worm"):
		for i in 8:
			var s := Rig.make(def.worm[1])
			s.scale = Vector3.ONE * lerpf(1.2, 0.5, i / 7.0)
			G.director.add_child(s)
			s.position = pos
			segs.append(s)


func is_boss() -> bool:
	return true


func damage(d: float, spell := "", o := {}) -> void:
	super.damage(d, spell, o)
	if dead:
		return
	var next := 1.0 - (phase_n + 1) / float(def.get("phases", 3))
	if next > 0.01 and hp <= max_hp * next and locks.is_empty():
		phase_n += 1
		hp = maxf(hp, max_hp * next)
		_seal()


func _seal() -> void:
	G.director.cancel_hazards(self)
	hidden = false
	_fade_to = 0.0
	var k: Array = P.deck.duplicate()
	k.shuffle()
	locks = []
	for i in int(def.locks) + (1 if phase_n > 1 else 0):
		locks.append(k[i % k.size()])
	lock_max = locks.size()
	seal_t = 9.0 + lock_max * 2.6
	stun_t = 0.0
	freeze_t = 0.0
	burn_t = 0.0
	_ghosts.clear()
	_go("sealed")
	Sfx.play("roar")
	G.main.glance(position)
	rig.attack = 1.0
	G.fx.add_shake(0.8)
	G.fx.explosion(position, def.col, 6.0)
	G.player.vel = Vector3.ZERO
	if G.dist(G.player.position, position) < 7.0:
		G.player.position = G.world.slide(G.player.position, G.player.position + G.dir_to(position, G.player.position) * 5.0, 0.4)
	G.hud.banner("Break the seal", "Draw the sigils above it, left to right", def.col)
	_adds(2 + phase_n)


func seal_broken() -> void:
	stun_t = 4.0
	_go("chase")
	cd = 1.0
	G.main.hitstop(0.14)
	G.fx.add_shake(1.0)
	G.fx.explosion(position + Vector3(0, 1, 0), Color("ffe27a"), 6.0)
	Sfx.play("learn", 0.0, 1.2)
	G.fx.number(position + Vector3(0, height, 0), "SEAL BROKEN", Color("ffe27a"), 1.8)
	super.damage(max_hp * 0.05, "parry", {"quiet": true})


func _adds(n: int) -> void:
	for i in n:
		if G.director.enemies.size() > 9:
			return
		var a := randf() * TAU
		var p := position + Vector3(cos(a), 0, sin(a)) * 7.0
		var e := G.director.spawn(def.adds[randi() % def.adds.size()], maxi(level - 3, 1), p)
		e.awake = true
		e.group = "boss"
		G.fx.explosion(p, e.def.col, 1.5)


func _think(dt: float) -> void:
	if not G.player.alive:
		rig.windup = 0.0
		return
	if def.has("worm"):
		_worm(dt)
	if state == "sealed":
		face = _to()
		rig.windup = 0.4 + sin(G.now * 4.0) * 0.2
		if not locks.is_empty():
			seal_t -= dt
			if randf() < 0.5:
				var a := randf() * TAU
				G.fx.p(Fx.STAR, position + Vector3(cos(a) * (radius + 1.0), 0.3, sin(a) * (radius + 1.0)), Vector3(0, 4, 0), 0.7, 0.1, 0.9, Color("ffe27a"))
			timer -= dt
			if timer <= 0.0:
				timer = 2.6 - phase_n * 0.25
				G.director.lob(position + Vector3(0, height * 0.7, 0), G.player.position + G.player.vel * 0.4, 1.1, 2.3, dmg * 0.7, self, def.col)
			if seal_t <= 0.0:
				locks.clear()
				hp = minf(hp + max_hp * 0.10, max_hp)
				G.fx.number(position + Vector3(0, height, 0), "It drinks the seal", Color("ff6b5e"), 1.4)
				_go("chase")
		return
	if state in ["chase", "idle"]:
		if state == "idle":
			_go("chase")
		_roam()
		if cd <= 0.0:
			var pool: Array = def.moves.duplicate()
			pool.erase(last_move)
			if G.director.enemies.size() > 5:
				pool.erase("summon")
			move_name = pool.pick_random()
			last_move = move_name
			step = 0
			timer = 0.0
			target_pos = _to()
			_go("move")
		return
	call("_m_" + move_name, dt)


func _roam() -> void:
	var d := _dist()
	if def.has("worm"):
		var side := _to().rotated(Vector3.UP, PI / 2 * spin)
		_walk((face * 2.5 + (side + _to() * clampf((d - 8.0) * 0.3, -1.0, 1.0)).normalized() * 0.35).normalized(), 0.85)
		return
	face = _to()
	var keep := 9.0 if def.anim in ["float", "fly"] else 4.0
	if d > keep:
		_walk(_to())
	elif d < keep - 3.0 and keep > 5.0:
		_walk(-_to())
		face = _to()


func _done(rest := 1.0) -> void:
	_go("chase")
	cd = maxf(rest - phase_n * 0.18, 0.35) + randf() * 0.4


func _rate() -> float:
	return 1.0 - phase_n * 0.08


# ---------------------------------------------------------------- moves
func _m_charge(_dt: float) -> void:
	var w := 0.95 * _rate()
	if step % 2 == 0:
		if st < 0.02 or timer == 0.0:
			timer = 1.0
			target_pos = _to()
			G.director.hazard("line", position, target_pos, Vector2(3.6, 19.0), w, 0.0, self, {"visual": true})
			Sfx.play("warn")
		face = target_pos
		if _wind(w):
			step += 1
			st = 0.0
			rig.windup = 0.0
			_charge_hit = false
			Sfx.play("roar", -4.0, 1.3)
	else:
		vel = target_pos * 23.0
		G.fx.ribbon_dust(position)
		G.fx.add_shake(0.12)
		if not _charge_hit and _dist() < radius + 0.8:
			_charge_hit = true
			G.player.hurt(dmg * 1.2, self)
		if st > 0.78:
			step += 1
			st = 0.0
			timer = 0.0
			if step >= 2 + phase_n * 2:
				_done(1.8)


func _m_lob3(_dt: float) -> void:
	face = _to()
	timer -= _dt
	if timer <= 0.0:
		timer = 0.3
		step += 1
		rig.attack = 1.0
		Sfx.play("shoot", 0.0, 0.6)
		var a := randf() * TAU
		G.director.lob(position + Vector3(0, height * 0.7, 0) + face, G.player.position + G.player.vel * 0.7 + Vector3(cos(a), 0, sin(a)) * randf() * 3.0, 1.15, 2.4, dmg * 0.8, self, def.col, "poison" if step % 3 == 0 else "")
		if step > 5 + phase_n * 2:
			_done(1.2)


func _m_summon(_dt: float) -> void:
	face = _to()
	if _wind(0.8):
		Sfx.play("roar", -3.0)
		G.fx.ring(position + Vector3(0, 1, 0), def.col, 1.0, 9.0, 0.6)
		_adds(2 + phase_n / 2)
		_done(0.8)


func _m_cone(_dt: float) -> void:
	if step == 0:
		step = 1
		if _dist() > 6.5:
			_done(0.1)
			return
		target_pos = _to()
		G.director.hazard("cone", position, target_pos, Vector2(8.0, 0.95), 0.85 * _rate(), dmg * 1.1, self)
	face = target_pos
	if _wind(0.85 * _rate()):
		rig.attack = 1.0
		G.fx.add_shake(0.5)
		_done(1.0)


func _m_leap(_dt: float) -> void:
	if step % 2 == 0:
		if timer == 0.0:
			timer = 1.0
			target_pos = G.player.position + G.player.vel * 0.3
			G.director.hazard("circle", target_pos, Vector3.ZERO, Vector2(5.0, 0), 1.25 * _rate(), dmg * 1.2, self)
			home = position
		face = G.dir_to(position, target_pos)
		if _wind(0.5 * _rate()):
			step += 1
			st = 0.0
			_hop_up(26.0 * 0.375 * _rate())
	else:
		var left := 0.75 * _rate() - st
		if left > 0.02:
			vel = (target_pos - position) / left
			vel.y = 0.0
		else:
			G.fx.explosion(position, Color("9fd36b"), 4.6)
			G.fx.add_shake(0.8)
			Sfx.play("boom")
			for i in 8:
				_shot(Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0 + step), 9.0, dmg * 0.6, {"size": 1.2, "life": 1.6})
			step += 1
			st = 0.0
			timer = 0.0
			if step >= 2 + phase_n * 2:
				_done(1.7)


func _m_pools(_dt: float) -> void:
	face = _to()
	if step == 0:
		step = 1
		for i in 5 + phase_n * 2:
			var a := randf() * TAU
			G.director.lob(position + Vector3(0, 2.6, 0), G.player.position + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, 8.0), 1.2 + i * 0.1, 2.6, dmg * 0.7, self, Color("9fd36b"), "poison")
	if _wind(1.0):
		_done(1.0)


func _m_tongue(_dt: float) -> void:
	if step == 0:
		step = 1
		target_pos = _to()
		for i in 1 + phase_n:
			G.director.hazard("line", position, target_pos.rotated(Vector3.UP, (i - phase_n / 2.0) * 0.4), Vector2(1.7, 18.0), 0.75 * _rate(), dmg, self, {"beam": Color("ff8fb1")})
	face = target_pos
	if _wind(0.75 * _rate()):
		rig.attack = 1.0
		_done(1.0)


func _m_ring(_dt: float) -> void:
	face = _to()
	timer -= _dt
	rig.windup = 0.7
	if timer <= 0.0:
		timer = 0.55 * _rate()
		step += 1
		var n := 16 + phase_n * 3
		var gap := randi() % n
		Sfx.play("shoot", 0.0, 0.8)
		for i in n:
			if absi(i - gap) < 2:
				continue
			_shot(Vector3.FORWARD.rotated(Vector3.UP, i * TAU / n), 9.0, dmg * 0.65, {"size": 1.15, "life": 2.6})
		if step >= 2 + phase_n:
			_done(1.3)


func _m_slam(_dt: float) -> void:
	if timer == 0.0:
		timer = 1.0
		target_pos = _to()
		G.director.hazard("circle", position + target_pos * minf(_dist(), 5.5), Vector3.ZERO, Vector2(4.4, 0), 0.95 * _rate(), dmg * 1.15, self)
	face = target_pos
	if _wind(0.95 * _rate()):
		rig.attack = 1.0
		G.fx.add_shake(0.8)
		Sfx.play("boom")
		step += 1
		st = 0.0
		timer = 0.0
		if step >= 2 + phase_n:
			_done(1.4)


func _m_beams(_dt: float) -> void:
	# Turning spokes of light. Keep moving with them.
	rig.windup = 0.6
	var arms := 3 + (1 if phase_n > 1 else 0)
	if step == 0:
		if st < 1.0:
			for i in arms:
				var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / arms)
				if Engine.get_process_frames() % 4 == 0:
					G.fx.beam(position + Vector3(0, 1.0, 0), position + Vector3(0, 1.0, 0) + d * 19.0, Color(def.col, 0.5), 0.25, 0.08)
			return
		step = 1
		base = 0.0
		Sfx.play("void", 0.0, 1.6)
	base += _dt * (0.55 + phase_n * 0.1) * spin
	for i in arms:
		var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / arms + base)
		var o := position + Vector3(0, 1.0, 0)
		G.fx.beam(o, o + d * 19.0, def.col, 1.1, 0.06)
		var rel := G.player.position - position
		var along := rel.dot(d)
		if along > 0.0 and along < 19.0 and absf(rel.x * d.z - rel.z * d.x) < 0.8:
			G.player.hurt(dmg * 0.8, null, false)
	if st > 4.6:
		spin = -spin
		_done(1.6)


func _m_shockwave(_dt: float) -> void:
	if _wind(0.8 * _rate()):
		rig.attack = 1.0
		G.fx.add_shake(0.6)
		Sfx.play("stone")
		G.director.shockwave(position, 11.0, dmg * 0.9, self)
		step += 1
		st = 0.0
		if step >= 2 + phase_n / 2:
			_done(1.6)


func _m_meteors(_dt: float) -> void:
	face = _to()
	timer -= _dt
	rig.windup = 0.5
	if timer <= 0.0:
		timer = 0.2
		step += 1
		var a := randf() * TAU
		var p := G.player.position + (G.player.vel * 0.8 if step % 3 == 0 else Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 9.0))
		G.director.hazard("circle", p, Vector3.ZERO, Vector2(2.5, 0), 1.15, dmg, self, {"meteor": true})
		if step > 12 + phase_n * 4:
			_done(1.4)


func _m_burrow(_dt: float) -> void:
	if step == 0:
		hidden = true
		_fade_to = 1.0
		G.fx.ribbon_dust(position)
		_walk(_to(), 1.3)
		if st > 1.6:
			step = 1
			st = 0.0
			target_pos = G.player.position + G.player.vel * 0.3
			G.director.hazard("circle", target_pos, Vector3.ZERO, Vector2(4.4, 0), 1.0 * _rate(), dmg * 1.2, self)
			Sfx.play("warn")
	elif step == 1:
		position = position.lerp(target_pos, minf(_dt * 6.0, 1.0))
		if st > 1.0 * _rate():
			hidden = false
			_fade_to = 0.0
			_hop_up(11.0)
			G.fx.explosion(position, Color("cfeeff"), 4.6)
			G.fx.burst(position, Color("dff6ff"), 26, 13.0, 0.6, 0.9, Fx.SHARD, 16.0, 0.3)
			G.fx.add_shake(0.9)
			Sfx.play("boom", 0.0, 1.3)
			_done(1.4)


func _m_fan(_dt: float) -> void:
	face = _to()
	timer -= _dt
	rig.windup = 0.8
	if timer <= 0.0 and st > 0.5:
		timer = 0.42 * _rate()
		step += 1
		rig.attack = 1.0
		Sfx.play("frost", -2.0, 0.8)
		for i in 7:
			_shot(_to().rotated(Vector3.UP, (i - 3) * 0.2 + (0.1 if step % 2 == 0 else 0.0)), 14.0, dmg * 0.7, {"size": 1.0, "kind": Fx.SHARD, "life": 1.7})
		if step >= 3 + phase_n:
			_done(1.4)


func _m_icicles(_dt: float) -> void:
	face = _to()
	if step == 0:
		step = 1
		var gap := randi() % 6
		for i in 6:
			for j in 4:
				if (i + j * 2) % 6 == gap:
					continue
				var p := G.player.position + Vector3((i - 2.5) * 4.0, 0, (j - 1.5) * 4.4)
				G.director.hazard("circle", p, Vector3.ZERO, Vector2(1.9, 0), 1.1 + j * 0.2, dmg * 0.9, self, {"col": Color("9ff0ff"), "spikes": true})
	if _wind(1.5):
		_done(0.9)


func _m_sweep(_dt: float) -> void:
	if step == 0:
		step = 1
		target_pos = _to()
		G.director.hazard("cone", position, target_pos, Vector2(9.0, 1.1), 0.9 * _rate(), dmg, self, {"col": Color("9ff0ff")})
	face = target_pos
	if _wind(0.9 * _rate()):
		rig.attack = 1.0
		_done(1.0)


func _m_blink(_dt: float) -> void:
	if step % 2 == 0:
		_fade_to = 1.0
		if st > 0.35:
			G.fx.burst(position + Vector3(0, 2, 0), def.col, 14, 7.0, 0.8, 0.5)
			var a := randf() * TAU
			position = G.world.slide(position, G.player.position + Vector3(cos(a), 0, sin(a)) * 4.4, 1.0)
			_fade_to = 0.0
			target_pos = _to()
			face = target_pos
			Sfx.play("warp", -4.0)
			G.director.hazard("cone", position, target_pos, Vector2(7.0, 0.9), 0.78 * _rate(), dmg * 1.1, self)
			step += 1
			st = 0.0
	else:
		face = target_pos
		if _wind(0.78 * _rate()):
			rig.attack = 1.0
			step += 1
			st = 0.0
			if step >= 4 + phase_n * 2:
				_done(1.4)


func _m_orbs(_dt: float) -> void:
	face = _to()
	timer -= _dt
	rig.windup = 0.5
	if timer <= 0.0:
		timer = 0.34 * _rate()
		step += 1
		_shot(_to().rotated(Vector3.UP, randf_range(-1.2, 1.2)), 8.0, dmg * 0.75, {"size": 1.6, "life": 3.6, "homing_p": 1.5})
		if step > 6 + phase_n * 2:
			_done(1.4)


func _m_cross(_dt: float) -> void:
	if step == 0:
		step = 1
		var off := randf() * PI
		for k in 2 + mini(phase_n, 2):
			for i in 4:
				G.director.hazard("line", position, Vector3.FORWARD.rotated(Vector3.UP, i * PI / 2 + off + k * 0.42), Vector2(2.1, 20.0), (0.95 + k * 0.6) * _rate(), dmg, self, {"beam": def.col})
	if _wind(1.2 + phase_n * 0.4):
		rig.attack = 1.0
		_done(1.3)


func _m_spiral(_dt: float) -> void:
	timer -= _dt
	rig.windup = 0.8
	if timer <= 0.0:
		timer = 0.11
		step += 1
		for i in 3:
			_shot(Vector3.FORWARD.rotated(Vector3.UP, step * 0.21 * spin + i * TAU / 3.0), 8.5, dmg * 0.6, {"size": 1.15, "life": 2.8})
		if step > 34 + phase_n * 5:
			spin = -spin
			_done(1.6)


## Wide rows of shots march across the field with one gap. Find it.
func _m_wall(_dt: float) -> void:
	face = _to()
	rig.windup = 0.6
	timer -= _dt
	if timer <= 0.0:
		timer = 1.15 * _rate()
		step += 1
		var d := _to().rotated(Vector3.UP, randf_range(-0.5, 0.5)) if step > 1 else _to()
		var side := d.rotated(Vector3.UP, PI / 2)
		var from := G.player.position - d * 13.0
		var gap := randi_range(-3, 3)
		Sfx.play("shoot", 0.0, 0.7)
		for i in range(-7, 8):
			if absi(i - gap) < 2:
				continue
			var s := G.spells.shoot(from + side * i * 1.35 + Vector3(0, 1.1, 0), d, 8.5 + phase_n * 0.6, dmg * 0.65, "", {"size": 1.3, "life": 3.0})
			s.hostile = true
			s.col = def.col
			s.src = self
		if step >= 3 + phase_n:
			_done(1.6)


## Drags everything in, then lets go.
func _m_pull(_dt: float) -> void:
	if step == 0:
		step = 1
		Sfx.play("void")
		G.director.hazard("circle", position, Vector3.ZERO, Vector2(8.0, 0), 2.5 * _rate(), dmg * 1.4, self, {"col": def.col})
	rig.windup = clampf(st / 2.5, 0.0, 1.0)
	var d := G.dir_to(G.player.position, position)
	if _dist() < 20.0 and G.player.dash_t <= 0.0 and not G.player.airborne():
		G.player.position = G.world.slide(G.player.position, G.player.position + d * 4.6 * _dt, 0.45)
	for i in 3:
		var a := randf() * TAU
		var o := Vector3(cos(a), 0.1, sin(a)) * randf_range(6.0, 14.0)
		G.fx.p(Fx.STREAK, position + o, -o * 1.6, 0.25, 0.03, 0.55, def.col, 0.0, 0.0, 1.0, 7.0)
	if st > 2.5 * _rate():
		rig.attack = 1.0
		G.fx.add_shake(0.9)
		_done(1.6)


## Lanes of light across the arena, first one way, then the other.
func _m_lanes(_dt: float) -> void:
	face = _to()
	timer -= _dt
	rig.windup = 0.5
	if timer <= 0.0:
		timer = 1.25 * _rate()
		var d := Vector3.FORWARD.rotated(Vector3.UP, step * PI / 2 + randf_range(-0.2, 0.2))
		var side := d.rotated(Vector3.UP, PI / 2)
		var off := randf_range(-2.0, 2.0)
		for i in range(-3, 4):
			G.director.hazard("line", G.player.position + side * (i * 4.6 + off) - d * 17.0, d, Vector2(2.3, 34.0), 1.1 * _rate(), dmg * 0.9, null, {"beam": def.col})
		step += 1
		if step >= 3 + phase_n:
			_done(1.6)


## A chain of quick lunges.
func _m_dashes(_dt: float) -> void:
	var w := 0.55 * _rate()
	if step % 2 == 0:
		if timer == 0.0:
			timer = 1.0
			target_pos = G.dir_to(position, G.player.position + G.player.vel * 0.3)
			G.director.hazard("line", position, target_pos, Vector2(3.0, 13.0), w, 0.0, self, {"visual": true})
			Sfx.play("warn", -4.0, 1.3)
		face = target_pos
		if _wind(w):
			step += 1
			st = 0.0
			rig.windup = 0.0
			_charge_hit = false
			Sfx.play("dash", 0.0, 0.7)
	else:
		vel = target_pos * 27.0
		rig.attack = 0.7
		G.fx.p(Fx.GLOW, position + Vector3(0, height * 0.3, 0), Vector3.ZERO, radius * 2.0, 0.5, 0.35, Color(def.col, 0.5))
		if not _charge_hit and _touch(0.7):
			_charge_hit = true
			G.player.hurt(dmg, self)
		if st > 0.46:
			step += 1
			st = 0.0
			timer = 0.0
			if step >= 6 + phase_n * 2:
				_done(2.0)


## Flies the length of the field, bombs falling in its wake.
func _m_bombrun(_dt: float) -> void:
	if step == 0:
		step = 1
		target_pos = _to()
		G.director.hazard("line", position, target_pos, Vector2(7.0, 26.0), 1.0 * _rate(), 0.0, self, {"visual": true})
		Sfx.play("roar", -2.0, 1.2)
		timer = 0.0
	elif step == 1:
		face = target_pos
		if _wind(1.0 * _rate()):
			step = 2
			st = 0.0
	else:
		vel = target_pos * 23.0
		timer -= _dt
		if timer <= 0.0:
			timer = 0.09
			var side := target_pos.rotated(Vector3.UP, PI / 2)
			G.director.hazard("circle", position + side * randf_range(-3.2, 3.2), Vector3.ZERO, Vector2(2.5, 0), 0.6, dmg * 0.9, null, {"col": def.col})
		if st > 1.1:
			st = 0.0
			step = 0 if randf() < 0.25 + phase_n * 0.2 and base < 2.0 else 3
			base += 1.0
			if step == 3:
				base = 0.0
				_done(1.8)


## Splits its image around you. Every one of them fires; only one of them is real.
func _m_mirrors(_dt: float) -> void:
	timer -= _dt
	rig.windup = 0.4
	face = _to()
	if step == 0:
		step = 1
		timer = 0.7
		base = randf() * TAU
		var n := 4 + mini(phase_n, 2)
		G.fx.burst(position + Vector3(0, 2, 0), def.col, 20, 9.0, 0.6, 0.6, Fx.SHARD, 6.0, 0.5)
		position = G.world.slide(position, G.player.position + Vector3(cos(base), 0, sin(base)) * 9.0, 1.0)
		for i in range(1, n):
			var a := base + i * TAU / n
			_ghosts.append(G.player.position + Vector3(cos(a), 0, sin(a)) * 9.0)
		Sfx.play("warp", -2.0, 0.8)
	for g: Vector3 in _ghosts:
		for i in 2:
			G.fx.p(Fx.GLOW, Vector3(g.x, G.world.ground(g.x, g.z) + randf() * height * 0.8, g.z) + Vector3(randf_range(-.6, .6), 0, randf_range(-.6, .6)), Vector3(0, 1, 0), 1.6, 0.5, 0.3, Color(def.col, 0.7))
	if timer <= 0.0 and step >= 1:
		timer = 0.75 * _rate()
		step += 1
		rig.attack = 1.0
		for g: Vector3 in _ghosts + [position]:
			var d := G.dir_to(g, G.player.position)
			for k in 2:
				var s := G.spells.shoot(Vector3(g.x, G.player.position.y + 1.2, g.z) + d, d.rotated(Vector3.UP, (k - 0.5) * 0.24), 11.0, dmg * 0.6, "", {"size": 1.2, "life": 1.8})
				s.hostile = true
				s.col = def.col
				s.src = self
		if step > 4 + phase_n:
			_ghosts.clear()
			_done(1.5)


var _ghosts: Array = []


## Fire closes in from the edge in rings, then bursts from the middle.
func _m_inferno(_dt: float) -> void:
	face = _to()
	rig.windup = 0.7
	timer -= _dt
	if step == 0:
		target_pos = G.player.position
	if timer <= 0.0 and step < 4:
		timer = 0.42 * _rate()
		var r := 11.5 - step * 2.7
		var n := int(r * 1.7)
		var hole := randi() % n
		for i in n:
			if absi(i - hole) < 2:
				continue
			var a := i * TAU / n
			G.director.hazard("circle", target_pos + Vector3(cos(a), 0, sin(a)) * r, Vector3.ZERO, Vector2(1.9, 0), 1.0 * _rate(), dmg * 0.85, null, {"col": Color("ff7a2f")})
		step += 1
		if step == 4:
			G.director.hazard("circle", target_pos, Vector3.ZERO, Vector2(3.0, 0), 1.5 * _rate(), dmg, null, {"col": Color("ff7a2f")})
	if st > 3.2 * _rate():
		_done(1.4)


## The floor becomes a night sky: stars mark points, and lines snap between them.
func _m_starfield(_dt: float) -> void:
	face = _to()
	rig.windup = 0.6
	timer -= _dt
	if timer <= 0.0:
		timer = 1.0 * _rate()
		step += 1
		var pts := []
		for i in 5:
			var a := i * TAU / 5.0 + randf() * 0.7
			pts.append(G.player.position + Vector3(cos(a), 0, sin(a)) * randf_range(6.0, 9.5))
		for i in 5:
			var p: Vector3 = pts[i]
			var q: Vector3 = pts[(i + 2) % 5]
			G.fx.p(Fx.STAR, p + Vector3(0, 1.0, 0), Vector3.ZERO, 2.4, 1.0, 1.0 * _rate(), Color("ffffff"))
			G.director.hazard("line", p, G.dir_to(p, q), Vector2(1.5, G.dist(p, q)), 1.05 * _rate(), dmg * 0.9, null, {"beam": def.col})
		if step >= 3 + phase_n:
			_done(1.5)


func _worm(dt: float) -> void:
	if trail.is_empty() or G.dist(trail[0], position) > 0.35:
		trail.push_front(position)
		if trail.size() > 60:
			trail.pop_back()
	for i in segs.size():
		var s: Rig = segs[i]
		var k := mini((i + 1) * 4, trail.size() - 1)
		var t: Vector3 = trail[k]
		t.y = G.world.ground(t.x, t.z) + sin(G.now * 5.0 - i * 0.8) * 0.18 - (2.2 if hidden else 0.0)
		s.position = s.position.lerp(t, minf(dt * 14.0, 1.0))
		var ahead: Vector3 = position if i == 0 else segs[i - 1].position
		var d := ahead - s.position
		if Vector2(d.x, d.z).length() > 0.05:
			s.rotation.y = atan2(d.x, d.z)
		s.set_fade(_fade)
		if heat > 0.95:
			s.hit_flash(Color.WHITE, 0.8)
		s.animate("none", dt, 0.0)
		if not hidden and G.dist(s.position, G.player.position) < 0.9:
			G.player.hurt(dmg * 0.6, self)


func free_parts() -> void:
	for s in segs:
		s.queue_free()
	segs.clear()
