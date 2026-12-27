class_name Enemy
extends Node3D
## One monster. Sixteen behaviours share the same body, status effects and damage rules.

var id := ""
var def: Dictionary
var rig: Rig
var level := 1
var max_hp := 10.0
var hp := 10.0
var dmg := 5.0
var speed := 3.0
var radius := 0.6
var height := 2.0
var vel := Vector3.ZERO
var knock := Vector3.ZERO
var face := Vector3(0, 0, 1)
var dead := false
var hidden := false
var awake := false
var elite := false
var affix := ""
var locks: Array = []
var lock_max := 0
var mini := false
var group := ""                # camp or event this monster belongs to
var chill := 0
var chill_t := 0.0
var freeze_t := 0.0
var burn_t := 0.0
var burn_dps := 0.0
var stun_t := 0.0
var state := "idle"
var st := 0.0
var cd := 1.0
var spin := 1.0
var target_pos := Vector3.ZERO
var home := Vector3.ZERO
var heat := 0.0                # damage flash on the bar
var _once := {}
var _burn_tick := 0.0
var _tint := Color.WHITE
var _fade_to := 0.0
var _fade := 0.0
var _y := 0.0
var _vy := 0.0
var _charge_hit := false
var _shots_left := 0


func setup(type: String, lv: int, pos: Vector3) -> void:
	id = type
	def = DB.ENEMIES[type]
	level = lv
	rig = Rig.make(type)
	_finish(pos)


func _finish(pos: Vector3) -> void:
	add_child(rig)
	position = pos
	home = pos
	spin = 1.0 if randf() < 0.5 else -1.0
	max_hp = def.hp * DB.hp_mult(level) * (1.35 if level > 2 else 1.0)
	dmg = def.dmg * DB.dmg_mult(level) * (1.35 if level > 2 else 1.0)
	speed = def.spd * (1.0 if is_boss() or id == "imp" else 1.18 + minf(level, 20) * 0.012)
	radius = def.r
	height = def.h
	hp = max_hp
	rig.scale = Vector3.ONE * float(def.s)
	cd = randf_range(0.6, 1.8)
	face = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()


func is_boss() -> bool:
	return false


func make_elite(a := "") -> void:
	elite = true
	affix = a if a != "" else ["sealed", "swift", "volatile", "vampiric", "warded"].pick_random()
	max_hp *= 2.6
	dmg *= 1.25
	radius *= 1.3
	height *= 1.32
	rig.scale *= 1.35
	if affix == "swift":
		speed *= 1.35
	if affix == "sealed":
		var k := P.known()
		for i in clampi(1 + k.size() / 4, 1, 3):
			locks.append(k.pick_random())
		lock_max = locks.size()
	hp = max_hp


func make_mini() -> void:
	mini = true
	max_hp *= 0.35
	hp = max_hp
	dmg *= 0.6
	radius *= 0.65
	height *= 0.65
	rig.scale *= 0.62


# ---------------------------------------------------------------- damage
func damage(d: float, spell := "", o := {}) -> void:
	if dead or hidden:
		return
	if o.has("once"):
		if _once.has(o.once):
			return
		_once[o.once] = true
		if _once.size() > 12:
			_once.erase(_once.keys()[0])
	awake = true
	var pos := position
	var reacted := false
	var col := Color("fff4d8")
	var el := ""
	if DB.SPELLS.has(spell):
		el = DB.SPELLS[spell].el
		col = DB.SPELLS[spell].color.lightened(0.25)
	if locks.is_empty():
		if el == "fire" or o.get("burn", false):
			if chill > 0 or freeze_t > 0.0:
				var k := G.spells.react("steam", pos)
				d *= 1.7 * k
				reacted = true
				chill = 0
				freeze_t = 0.0
				G.fx.burst(pos + Vector3(0, 1, 0), Color(0.95, 0.97, 1.0, 0.5), 10, 5.0, 1.6, 0.8, Fx.SMOKE, -2.0, 0.0)
				G.spells.area(pos, 3.2, d * 0.35, "", {"raw": true})
			else:
				burn_t = 3.0 * (2.0 if P.spell_lv("ember") >= 4 else 1.0)
				burn_dps = maxf(burn_dps, 4.0 * P.power() * (1.0 + P.boon("burn") * 0.4))
		elif el == "ice":
			chill += 2 if P.staff == "rimeglass" else 1
			chill_t = 4.0
			if chill >= (4 if not is_boss() else 14) and freeze_t <= 0.0:
				_freeze()
		elif el == "earth" and freeze_t > 0.0:
			var k := G.spells.react("shatter", pos)
			d *= 2.4 * k
			reacted = true
			freeze_t = 0.0
			chill = 0
			Sfx.play("crit", 0.0, 1.3)
			G.fx.burst(pos + Vector3(0, 1, 0), Color("bff4ff"), 22, 12.0, 0.5, 0.7, Fx.SHARD, 14.0, 0.4)
			G.spells.area(pos, 4.2, d * 0.4, "", {"raw": true})
		elif el == "storm":
			if burn_t > 0.0:
				var k := G.spells.react("overload", pos)
				reacted = true
				burn_t = 0.0
				d *= 1.5 * k
				G.fx.explosion(pos + Vector3(0, 0.6, 0), Color("ffb0f0"), 3.2)
				G.spells.area(pos, 3.6, d * 0.45, "", {"raw": true, "push": 6.0})
			elif chill > 0:
				d *= 1.55 * G.spells.react("conduct", pos)
				reacted = true
	if freeze_t > 0.0:
		d *= 1.0 + P.boon("brittle") * 0.3
	if chill > 0 and P.has_relic("wyrmfang"):
		d *= 1.25
	if chill > 0 and P.staff == "rimeglass":
		d *= 1.2
	if G.spells.time_t > 0.0 and P.spell_lv("time") >= 5:
		d *= 1.25
	if G.director.has_mut("glass"):
		d *= 2.0
	if affix == "warded" and not reacted and spell != "parry":
		d *= 0.4
	if stun_t > 0.0 and is_boss():
		d *= 1.4
	var crit = randf() < P.crit() and not o.get("quiet", false)
	if crit:
		d *= 2.4 if P.has_relic("lens") else 1.9
	if not locks.is_empty():
		d *= 0.12
	hp -= d
	heat = 1.0
	if P.boon("leech") > 0:
		G.player.heal(d * 0.02 * P.boon("leech"), false)
	if not o.get("quiet", false) or randf() < 0.4:
		G.fx.number(pos + Vector3(0, height, 0), G.fmt(maxi(1, int(round(d)))), Color("ffd24d") if crit else (Color(0.7, 0.7, 0.75) if not locks.is_empty() else col), 1.45 if crit else 1.0)
		rig.hit_flash(Color.WHITE, 1.0)
		Sfx.play("crit" if crit else "hit", -2.0)
	if o.get("stun", 0.0) > 0.0 and locks.is_empty():
		stun_t = maxf(stun_t, o.stun * (0.25 if is_boss() else 1.0))
		_interrupt()
	var spark := 0.15 * P.boon("chain") if spell == "ember" else 0.0
	if P.staff == "stormfork" and spell != "":
		spark += 0.3
	if spark > 0.0 and not o.get("quiet", false) and randf() < spark:
		var e := G.spells.nearest(pos, 8.0, [self])
		if e:
			G.fx.beam(pos + Vector3(0, 1, 0), e.position + Vector3(0, 1, 0), Color("ffe95c"), 0.4, 0.2, 0.4)
			e.damage(d * 0.5, "", {"raw": true})
	if hp <= 0.0 and not dead:
		_killed(spell)


func _freeze() -> void:
	freeze_t = (1.9 if P.spell_lv("frost") < 4 else 2.8) * (0.45 if is_boss() else 1.0)
	chill = 1
	_interrupt()
	Sfx.play("frost", -4.0, 1.3)
	G.fx.burst(position + Vector3(0, 1, 0), Color("bff4ff"), 9, 4.0, 0.4, 0.5, Fx.SHARD, 6.0, 0.5)
	if P.has_relic("snowglobe"):
		for e: Enemy in G.director.enemies:
			if e != self and not e.dead and G.dist(e.position, position) < 4.0:
				e.chill = maxi(e.chill, 2)
				e.chill_t = 4.0


func _interrupt() -> void:
	if state != "idle" and not is_boss():
		G.director.cancel_hazards(self)
		if state in ["wind", "dash", "air"]:
			_go("chase")
			cd = maxf(cd, 0.8)


func stagger(t: float) -> void:
	stun_t = maxf(stun_t, t * (0.6 if is_boss() else 1.0))
	_interrupt()


func push(v: Vector3) -> void:
	knock += v * (0.12 if is_boss() else (0.45 if elite or radius > 1.0 else 1.0))


func pull(v: Vector3) -> void:
	var k := 0.0 if is_boss() else (0.5 if elite or radius > 1.0 else 1.0)
	position = G.world.slide(position, position + v * k, radius * 0.6)


func _killed(spell: String) -> void:
	dead = true
	G.director.cancel_hazards(self)
	if burn_t > 0.0 and P.boon("wildfire") > 0:
		G.spells.area(position, 4.0, 8.0 * P.power(), "", {"burn": true, "raw": true})
		G.fx.explosion(position, Color("ff8a3d"), 2.6)
	if affix == "volatile":
		G.director.hazard("circle", position, Vector3.ZERO, Vector2(3.6, 0), 0.8, dmg * 1.4, null)
	if id == "slime" and not mini:
		for i in 2:
			var e := G.director.spawn("slime", level, position + Vector3(i * 1.4 - 0.7, 0, randf_range(-0.5, 0.5)))
			e.make_mini()
			e.awake = true
			e.group = group
			e.push(Vector3(i * 2 - 1, 0, 0) * 6.0)
	G.director.killed(self, spell)


# ---------------------------------------------------------------- per frame
func update(dt: float) -> void:
	heat = maxf(heat - dt * 2.5, 0.0)
	var slow := 0.22 if G.spells.time_t > 0.0 else 1.0
	var edt := dt * slow
	if chill_t > 0.0:
		chill_t -= dt
		if chill_t <= 0.0:
			chill = 0
	if burn_t > 0.0:
		burn_t -= dt
		_burn_tick -= dt
		if randf() < 0.3:
			G.fx.p(Fx.GLOW, position + Vector3(randf_range(-.4, .4), randf() * height, randf_range(-.4, .4)), Vector3(0, 2, 0), 0.5, 0.0, 0.45, Color("ff8a3d"))
		if _burn_tick <= 0.0:
			_burn_tick = 0.5
			hp -= burn_dps * 0.5 * (0.15 if not locks.is_empty() else 1.0)
			heat = maxf(heat, 0.4)
			if hp <= 0.0 and not dead:
				_killed("ember")
				return
		if burn_t <= 0.0:
			burn_dps = 0.0
	var tint := Color.WHITE
	if freeze_t > 0.0:
		freeze_t -= dt
		tint = Color(0.55, 0.95, 1.6)
	elif chill > 0:
		tint = Color(0.75, 0.95, 1.25)
	elif slow < 1.0:
		tint = Color(0.8, 0.82, 1.2)
	if tint != _tint:
		_tint = tint
		rig.set_tint(tint)
	if _fade != _fade_to:
		_fade = move_toward(_fade, _fade_to, dt * 3.0)
		rig.set_fade(_fade)
	if knock.length_squared() > 0.05:
		position = G.world.slide(position, position + knock * dt, radius * 0.6)
		knock *= exp(-dt * 6.0)
	if freeze_t > 0.0:
		vel = Vector3.ZERO
		return
	if stun_t > 0.0:
		stun_t -= dt
		vel = Vector3.ZERO
		rig.windup = 0.0
		rig.rotation.z = sin(G.now * 30.0) * 0.06
		if randf() < 0.12:
			G.fx.p(Fx.STAR, position + Vector3(randf_range(-.6, .6), height + 0.2, 0), Vector3(0, 0.5, 0), 0.6, 0.1, 0.5, Color("ffe95c"))
		rig.animate(def.anim, dt, 0.0)
		return
	rig.rotation.z = 0.0
	if chill > 0:
		edt *= maxf(0.55, 1.0 - chill * 0.12)
	if affix == "swift":
		edt *= 1.15
	if G.director.has_mut("frenzy"):
		edt *= 1.35
	st += edt
	cd -= edt * (1.0 if is_boss() else 1.1 + minf(level, 20) * 0.025)
	vel = Vector3.ZERO
	_think(edt)
	if vel.length_squared() > 0.001:
		position = G.world.slide(position, position + vel * edt, radius * 0.7)
	_separate(edt)
	if _y > 0.0 or _vy != 0.0:
		_vy -= 26.0 * edt
		_y += _vy * edt
		if _y <= 0.0:
			_y = 0.0
			_vy = 0.0
			_landed()
	var base := G.world.ground(position.x, position.z)
	position.y = base + _y
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(face.x, face.z), minf(dt * 11.0, 1.0))
	rig.animate(def.anim, edt, vel.length())
	if affix != "" and randf() < 0.12:
		G.fx.p(Fx.GLOW, position + Vector3(randf_range(-.7, .7), 0.2, randf_range(-.7, .7)), Vector3(0, 1.8, 0), 0.4, 0.0, 0.8, DB.AFFIXES[affix].col)


func _separate(dt: float) -> void:
	for o: Enemy in G.director.enemies:
		if o == self or o.dead:
			continue
		var dx: float = position.x - o.position.x
		var dz: float = position.z - o.position.z
		var m: float = radius + o.radius
		var d2 := dx * dx + dz * dz
		if d2 < m * m and d2 > 0.0001 and not is_boss():
			var d := sqrt(d2)
			position.x += dx / d * (m - d) * minf(dt * 8.0, 1.0)
			position.z += dz / d * (m - d) * minf(dt * 8.0, 1.0)


func _go(s: String) -> void:
	state = s
	st = 0.0
	rig.windup = 0.0


func _dist() -> float:
	return G.dist(position, G.player.position)


func _to() -> Vector3:
	return G.dir_to(position, G.player.position)


## Aims where the player will be when something this fast arrives.
func _aim(spd: float) -> Vector3:
	return G.dir_to(position, G.player.position + G.player.vel * minf(_dist() / spd, 0.9) * randf_range(0.5, 1.0))


func _walk(d: Vector3, k := 1.0) -> void:
	vel = d * speed * k
	if d.length_squared() > 0.01:
		face = d


func _hop_up(v: float) -> void:
	_vy = v
	_y = 0.01


func _landed() -> void:
	if id == "slime":
		G.fx.burst(position, def.col, 5, 3.5, 0.3, 0.4, Fx.GLOW, 8.0, 0.2)
		if state == "air":
			if _dist() < radius + 1.0:
				G.player.hurt(dmg, self)
			_go("chase")
	elif id == "toad" and state == "air":
		G.fx.ring(position + Vector3(0, 0.3, 0), Color("cfe07a"), 0.5, 3.0)
		G.fx.add_shake(0.2)
		_go("chase")


func _wind(dt_ready: float) -> bool:
	rig.windup = clampf(st / dt_ready, 0.0, 1.0)
	return st >= dt_ready


func _think(dt: float) -> void:
	if not awake:
		if _dist() < (15.0 if G.world.night < 0.5 else 18.0) and G.player.alive and not G.director.safe():
			awake = true
			if randf() < 0.3:
				G.fx.number(position + Vector3(0, height, 0), "!", Color("ffd24d"), 1.6)
		else:
			if st > 2.5:
				st = 0.0
				target_pos = home + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
			if G.dist(position, target_pos) > 0.6 and target_pos != Vector3.ZERO:
				_walk(G.dir_to(position, target_pos), 0.3)
			return
	if not G.player.alive or G.director.safe():
		_walk(-_to(), 0.6)
		return
	if state == "idle":
		_go("chase")
	call("_ai_" + str(def.ai), dt)


# ---------------------------------------------------------------- behaviours
func _ai_hop(_dt: float) -> void:
	if state == "chase":
		face = _to()
		if _y <= 0.0 and st > 0.75:
			target_pos = _to()
			state = "air"
			st = 0.0
			_hop_up(8.5)
	elif state == "air":
		_walk(target_pos, 1.35)


func _ai_charge(_dt: float) -> void:
	match state:
		"chase":
			_walk(_to(), 1.0 if _dist() > 7.0 else 0.35)
			if cd <= 0.0 and _dist() < 11.0:
				target_pos = _to()
				_go("wind")
				G.director.hazard("line", position, target_pos, Vector2(1.9, 13.0), 0.85, 0.0, self, {"visual": true})
				Sfx.play("warn", -6.0)
		"wind":
			face = target_pos
			if randf() < 0.4:
				G.fx.ribbon_dust(position - target_pos)
			if _wind(0.85):
				_go("dash")
				_charge_hit = false
		"dash":
			vel = target_pos * 19.0
			rig.attack = 0.6
			G.fx.ribbon_dust(position)
			if not _charge_hit and _dist() < radius + 0.75:
				_charge_hit = true
				if G.player.hurt(dmg, self) == "hit":
					G.fx.add_shake(0.4)
			if st > 0.68:
				_go("chase")
				cd = randf_range(1.8, 3.0)


func _ai_lob(_dt: float) -> void:
	face = _to()
	if state == "chase":
		if _dist() > 12.0:
			_walk(_to())
		elif _dist() < 3.0 and cd < 1.5:
			_go("wind")
			G.director.hazard("circle", position, Vector3.ZERO, Vector2(3.4, 0), 0.8, dmg, self)
		elif cd <= 0.0:
			cd = randf_range(2.4, 3.4)
			rig.attack = 1.0
			Sfx.play("shoot", 0.0, 0.7)
			for i in (3 if elite else 1):
				G.director.lob(position + Vector3(0, 1.5, 0), G.player.position + G.player.vel * randf_range(0.5, 1.0) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * i * 2.2, 1.05, 2.1, dmg, self, def.col, "poison" if randf() < 0.35 else "")
	elif _wind(0.8):
		rig.attack = 1.0
		G.fx.burst(position + Vector3(0, 1, 0), def.col, 14, 6.0, 0.7, 0.7, Fx.SMOKE, -1.0, 0.1)
		_go("chase")
		cd = 1.6


func _ai_pack(_dt: float) -> void:
	match state:
		"chase":
			var d := _dist()
			var side := _to().rotated(Vector3.UP, PI / 2 * spin)
			if d > 7.5:
				_walk((_to() + side * 0.3).normalized())
			else:
				_walk((side + _to() * (d - 5.0) * 0.35).normalized(), 0.75)
				face = _to()
			if cd <= 0.0 and d < 8.0 and G.director.token(self):
				target_pos = _to()
				_go("wind")
				G.director.hazard("line", position, target_pos, Vector2(1.3, 7.0), 0.5, dmg, self)
		"wind":
			face = target_pos
			if _wind(0.5):
				_go("dash")
				_hop_up(5.0)
		"dash":
			vel = target_pos * 17.0
			rig.attack = 0.8
			if st > 0.36:
				_go("chase")
				spin = -spin
				cd = randf_range(1.4, 2.6)


func _ai_slam(_dt: float) -> void:
	match state:
		"chase":
			_walk(_to())
			if cd <= 0.0 and _dist() < 4.4:
				face = _to()
				if randf() < 0.5:
					_go("wind")
					G.director.hazard("circle", position + face * 2.4, Vector3.ZERO, Vector2(3.0, 0), 1.0, dmg, self)
				else:
					_go("wind")
					G.director.hazard("cone", position, face, Vector2(5.4, 0.85), 0.9, dmg * 0.85, self)
			elif cd <= -1.5 and _dist() < 14.0:
				face = _to()
				_go("throw")
		"wind":
			if _wind(0.95):
				rig.attack = 1.0
				G.fx.add_shake(0.4)
				G.fx.burst(position + face * 2.2, Color("cfe8f5"), 14, 8.0, 0.4, 0.6, Fx.SHARD, 14.0, 0.2)
				Sfx.play("stone", -2.0, 0.8)
				_go("chase")
				cd = randf_range(1.6, 2.6)
		"throw":
			if _wind(0.7):
				rig.attack = 1.0
				G.director.lob(position + Vector3(0, 2.6, 0), G.player.position + G.player.vel * 0.6, 0.9, 2.4, dmg * 0.8, self, Color("cfe8f5"))
				_go("chase")
				cd = 1.8


func _ai_snipe(_dt: float) -> void:
	match state:
		"chase":
			var d := _dist()
			face = _to()
			var side := _to().rotated(Vector3.UP, PI / 2 * spin)
			vel = (side * 0.6 + _to() * clampf((d - 10.0) * 0.4, -1.0, 1.0)) * speed
			if cd <= 0.0 and d < 17.0:
				_go("wind")
				target_pos = _to()
		"wind":
			if st < 0.62:
				target_pos = _to()
				face = target_pos
				if Engine.get_process_frames() % 3 == 0:
					G.fx.beam(position + Vector3(0, 1.3, 0), position + Vector3(0, 1.2, 0) + target_pos * 14.0, Color(0.5, 0.9, 1.0, 0.5), 0.10, 0.07)
			if _wind(0.9):
				Sfx.play("shoot", 0.0, 1.5)
				_shot(target_pos, 24.0, dmg, {"size": 1.0, "kind": Fx.SHARD, "life": 1.0})
				_go("chase")
				spin = -spin
				cd = randf_range(1.9, 3.0)


func _ai_leap(_dt: float) -> void:
	match state:
		"chase":
			_walk(_to(), 0.8)
			if cd <= 0.0 and _dist() < 11.0:
				if _dist() > 3.5 or randf() < 0.4:
					target_pos = G.player.position + G.player.vel * 0.75
					_go("wind")
					G.director.hazard("circle", target_pos, Vector3.ZERO, Vector2(2.5, 0), 1.05, dmg, self)
				else:
					target_pos = _to()
					_go("lick")
					G.director.hazard("line", position, target_pos, Vector2(1.0, 6.5), 0.55, dmg * 0.8, self)
		"wind":
			face = G.dir_to(position, target_pos)
			if _wind(0.45):
				_go("air")
				_hop_up(7.8)
				home = position
		"air":
			vel = G.dir_to(position, target_pos) * G.dist(home, target_pos) / 0.6 if G.dist(position, target_pos) > 0.4 else Vector3.ZERO
			cd = randf_range(1.4, 2.4)
		"lick":
			face = target_pos
			if _wind(0.55):
				G.fx.beam(position + Vector3(0, 0.8, 0), position + Vector3(0, 0.8, 0) + target_pos * 6.5, Color("ff8fb1"), 0.6, 0.22)
				_go("chase")
				cd = 1.6


func _ai_heal(_dt: float) -> void:
	face = _to()
	var side := _to().rotated(Vector3.UP, PI / 2 * spin)
	vel = (side * 0.5 + _to() * clampf((_dist() - 9.0) * 0.4, -1.0, 1.0)) * speed
	if _dist() < 4.0 and st > 2.2:
		st = 0.0
		G.fx.burst(position + Vector3(0, 1.2, 0), def.col, 10, 5.0, 0.5)
		position = G.world.slide(position, position - _to().rotated(Vector3.UP, randf_range(-0.8, 0.8)) * 8.0, radius)
		G.fx.burst(position + Vector3(0, 1.2, 0), def.col, 10, 5.0, 0.5)
		Sfx.play("warp", -8.0, 1.6)
	if cd <= 0.0:
		cd = randf_range(2.0, 2.8)
		var hurt: Enemy = null
		for e: Enemy in G.director.enemies:
			if e != self and not e.dead and e.hp < e.max_hp * 0.85 and G.dist(e.position, position) < 13.0 and not e.is_boss():
				hurt = e
		if hurt:
			hurt.hp = minf(hurt.hp + hurt.max_hp * 0.22, hurt.max_hp)
			G.fx.beam(position + Vector3(0, 1.2, 0), hurt.position + Vector3(0, 1, 0), def.col, 0.4, 0.4, 0.3)
			G.fx.number(hurt.position + Vector3(0, hurt.height, 0), "healed", def.col)
		else:
			_shot(_to(), 8.5, dmg, {"size": 1.3, "life": 2.6, "homing_p": 1.1})


func _ai_shaman(_dt: float) -> void:
	match state:
		"chase":
			face = _to()
			var d := _dist()
			if d > 10.0 or d < 6.0:
				_walk(_to() if d > 10.0 else -_to())
			else:
				_walk(_to().rotated(Vector3.UP, PI / 2 * spin), 0.6)
			face = _to()
			if cd <= 0.0:
				_go("wind")
		"wind":
			if _wind(0.7):
				rig.attack = 1.0
				cd = randf_range(2.8, 4.0)
				_go("chase")
				if randf() < 0.4 and G.director.enemies.size() < 9 and not G.director.rift_on:
					for i in 2:
						var e := G.director.spawn("bat", level, position + Vector3(i * 2 - 1, 0, 1))
						e.awake = true
						e.make_mini()
						e.group = group
				else:
					for i in 3:
						var a := i * TAU / 3.0
						G.director.hazard("circle", G.player.position + G.player.vel * 0.85 + Vector3(cos(a), 0, sin(a)) * (2.6 if i > 0 else 0.0), Vector3.ZERO, Vector2(1.9, 0), 1.0 + i * 0.22, dmg, self, {"col": def.col})


func _ai_burrow(_dt: float) -> void:
	match state:
		"chase":
			_walk(_to(), 0.7)
			if cd <= 0.0:
				_go("dig")
				hidden = true
				_fade_to = 1.0
			elif _dist() < 1.6 and st > 0.9:
				st = 0.0
				rig.attack = 1.0
				G.director.hazard("cone", position, _to(), Vector2(2.4, 0.8), 0.45, dmg * 0.7, self)
		"dig":
			_walk(_to(), 1.7)
			rig.position.y = -1.0
			if randf() < 0.7:
				G.fx.ribbon_dust(position)
			if (_dist() < 1.2 and st > 0.8) or st > 3.2:
				target_pos = position
				_go("pop")
				G.director.hazard("circle", position, Vector3.ZERO, Vector2(2.2, 0), 0.62, dmg, self)
		"pop":
			rig.position.y = -1.0
			if st > 0.62:
				hidden = false
				_fade_to = 0.0
				_hop_up(6.0)
				G.fx.burst(position, Color("e8bd78"), 16, 8.0, 0.4, 0.6, Fx.SHARD, 15.0, 0.0)
				_go("chase")
				cd = randf_range(2.6, 4.0)


func _ai_tornado(_dt: float) -> void:
	match state:
		"chase":
			var d := _dist()
			var side := _to().rotated(Vector3.UP, PI / 2 * spin)
			vel = (side + _to() * clampf((d - 8.0) * 0.4, -1.0, 1.0)).normalized() * speed
			face = _to()
			if st > 3.0:
				st = 0.0
				spin = -spin
			if cd <= 0.0:
				_go("wind")
		"wind":
			face = _to()
			if _wind(0.6):
				rig.attack = 1.0
				for i in 3:
					_shot(_aim(7.5).rotated(Vector3.UP, (i - 1) * 0.5), 7.5, dmg, {"size": 1.7, "life": 3.0, "r": 0.8, "curve": spin * (0.5 + i * 0.2)})
				_go("chase")
				cd = randf_range(2.4, 3.4)


func _ai_volley(_dt: float) -> void:
	match state:
		"chase":
			var d := _dist()
			_walk(_to() if d > 11.0 else -_to(), 0.9 if d > 13.0 or d < 7.0 else 0.0)
			face = _to()
			if cd <= 0.0 and d < 16.0:
				_go("wind")
		"wind":
			face = _to()
			if _wind(0.75):
				rig.attack = 1.0
				Sfx.play("shoot", 0.0, 1.1)
				var n := 5 if elite else 3
				for i in n:
					_shot(_aim(16.0).rotated(Vector3.UP, (i - (n - 1) / 2.0) * 0.17), 16.0, dmg, {"size": 0.8, "kind": Fx.SHARD, "life": 1.3})
				_go("chase")
				cd = randf_range(1.9, 2.9)


func _ai_stealth(_dt: float) -> void:
	match state:
		"chase":
			_fade_to = 0.8 if _dist() > 3.5 else 0.35
			_walk((_to() + _to().rotated(Vector3.UP, PI / 2 * spin) * 0.5).normalized())
			if cd <= 0.0 and _dist() < 9.0 and G.director.token(self):
				G.fx.burst(position + Vector3(0, 1, 0), Color("4a2f6a"), 8, 4.0, 0.9, 0.5, Fx.SMOKE, -1.0, 0.0)
				var back := G.player.position - G.player.face * 2.3
				position = G.world.slide(position, back, radius)
				G.fx.burst(position + Vector3(0, 1, 0), Color("4a2f6a"), 8, 4.0, 0.9, 0.5, Fx.SMOKE, -1.0, 0.0)
				_fade_to = 0.0
				_fade = 0.05
				target_pos = _to()
				_go("wind")
				G.director.hazard("cone", position, target_pos, Vector2(4.0, 0.75), 0.68, dmg, self)
		"wind":
			face = target_pos
			if _wind(0.68):
				rig.attack = 1.0
				_go("rest")
		"rest":
			if st > 0.8:
				_go("chase")
				spin = -spin
				cd = randf_range(1.6, 3.0)


func _ai_swarm(_dt: float) -> void:
	match state:
		"chase":
			var a := G.now * 1.7 * spin + get_instance_id() % 7
			var t := G.player.position + Vector3(cos(a), 0, sin(a)) * 5.0
			_walk(G.dir_to(position, t), clampf(G.dist(position, t) * 0.5, 0.2, 1.0))
			face = _to()
			if cd <= 0.0 and _dist() < 8.0 and G.director.token(self):
				_go("wind")
		"wind":
			face = _to()
			if _wind(0.42):
				target_pos = _aim(15.0)
				_charge_hit = false
				_go("dash")
		"dash":
			vel = target_pos * 15.0
			if not _charge_hit and _dist() < radius + 0.6:
				_charge_hit = true
				G.player.hurt(dmg, self)
			if st > 0.6:
				_go("chase")
				cd = randf_range(1.6, 3.2)


func _ai_root(_dt: float) -> void:
	match state:
		"chase":
			_walk(_to())
			if cd <= 0.0 and _dist() < 13.0:
				face = _to()
				target_pos = face
				_go("wind")
				if _dist() < 5.0:
					G.director.hazard("cone", position, face, Vector2(6.0, 1.15), 1.0, dmg, self)
				else:
					for i in 3:
						G.director.hazard("line", position, face.rotated(Vector3.UP, (i - 1) * 0.45), Vector2(1.6, 14.0), 1.05, dmg * 0.85, self, {"spikes": true})
		"wind":
			face = target_pos
			if _wind(1.0):
				rig.attack = 1.0
				G.fx.add_shake(0.35)
				Sfx.play("stone")
				_go("chase")
				cd = randf_range(2.2, 3.2)


func _ai_flee(_dt: float) -> void:
	var away := -_to()
	if st > 0.9:
		st = 0.0
		target_pos = away.rotated(Vector3.UP, randf_range(-0.9, 0.9))
		if G.world.blocked(position.x + target_pos.x * 4.0, position.z + target_pos.z * 4.0):
			target_pos = away.rotated(Vector3.UP, PI / 2 * spin)
			spin = -spin
	_walk(target_pos if target_pos.length() > 0.5 else away, 1.0 if _dist() < 16.0 else 0.5)
	if randf() < 0.3:
		G.fx.p(Fx.STAR, position + Vector3(0, 1, 0), Vector3(randf_range(-1, 1), 2, 0), 0.5, 0.0, 0.7, Color("ffd34d"), 6.0)


func _shot(d: Vector3, spd: float, power: float, o := {}) -> void:
	var hom: float = o.get("homing_p", 0.0)
	var curve: float = o.get("curve", 0.0)
	o.erase("homing_p")
	o.erase("curve")
	var s := G.spells.shoot(position + Vector3(0, minf(height * 0.55, 1.4), 0) + d * radius, d, spd, power, "", o)
	s.hostile = true
	s.col = def.col
	s.src = self
	if hom > 0.0 or curve != 0.0:
		G.director.steer.append([s, hom, curve])
