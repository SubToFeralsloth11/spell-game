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
var prey := Vector3.ZERO       # what it is after: you, your golem or your mirror image
var lured := false
var venom := 0
var venom_t := 0.0
var venom_dps := 0.0
var root_t := 0.0
var poise := 0.0               # fills as a big monster is battered; at the top it breaks
var poise_max := 0.0           # 0 for small fry
var broken_t := 0.0
var shell := 0.0               # Shielded affix
var shell_t := 0.0
var title := ""                # a name of its own, for titans, rivals and nemeses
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
	rig.born = 0.0
	position = pos
	home = pos
	spin = 1.0 if randf() < 0.5 else -1.0
	# Arcana make you stronger in ways the numbers can't see, so monsters toughen a little with each.
	max_hp = def.hp * DB.hp_mult(level) * (1.35 if level > 2 else 1.0) * (1.0 + P.arcana.size() * 0.05)
	dmg = def.dmg * DB.dmg_mult(level) * (1.35 if level > 2 else 1.0) * (1.0 + P.arcana.size() * 0.03)
	speed = def.spd * (1.0 if is_boss() or id == "imp" else 1.18 + minf(level, 20) * 0.012)
	radius = def.r
	height = def.h
	hp = max_hp
	rig.scale = Vector3.ONE * float(def.s)
	cd = randf_range(0.6, 1.8)
	prey = G.player.position
	poise_max = 170.0 if is_boss() else (75.0 if radius >= 0.9 else 0.0)
	face = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()


func is_boss() -> bool:
	return false


func make_elite(a := "") -> void:
	elite = true
	affix = a if a != "" else (DB.AFFIXES.keys() if P.level >= 20 else ["sealed", "swift", "volatile", "vampiric", "warded"]).pick_random()
	max_hp *= 2.6
	dmg *= 1.25
	radius *= 1.3
	height *= 1.32
	rig.scale *= 1.35
	if affix == "swift":
		speed *= 1.35
	if affix == "sealed":
		var k: Array = P.deck
		for i in clampi(1 + k.size() / 4, 1, 3):
			locks.append(k.pick_random())
		lock_max = locks.size()
	hp = max_hp
	poise_max = 85.0 if poise_max == 0.0 else 120.0
	if affix == "shielded":
		shell = max_hp * 0.35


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
		if _once.size() > 16:
			_once.erase(_once.keys()[0])
	awake = true
	var pos := position
	var reacted := false
	var col := Color("fff4d8")
	var el := ""
	if DB.SPELLS.has(spell):
		el = DB.SPELLS[spell].el
		col = DB.SPELLS[spell].color.lightened(0.25)
	var ink: String = P.inked.get(spell, "")
	var burns: bool = el == "fire" or o.get("burn", false) or ink == "ember" or el != "" and el != "ice" and P.run_n("burn") > 0
	if locks.is_empty():
		if venom > 0 and burns:
			var k := G.spells.react("combust", pos)
			d *= (1.0 + venom * 0.16) * k
			reacted = true
			G.fx.explosion(pos + Vector3(0, 0.6, 0), Color("c8ff5a"), 3.4)
			G.spells.area(pos, 3.8, d * 0.4, "", {"raw": true})
			venom = 0
			venom_t = 0.0
		elif el == "storm" and venom > 0:
			d *= (1.0 + venom * 0.08) * G.spells.react("plasma", pos)
			reacted = true
			stun_t = maxf(stun_t, 0.4 if not is_boss() else 0.0)
		elif (el == "venom" or ink == "viper") and chill > 0 and venom == 0:
			d *= 1.4 * G.spells.react("toxic", pos)
			reacted = true
			venom = 3
		if el == "venom" or ink == "viper":
			venom = mini(venom + 1, 10)
			venom_t = 5.0
			venom_dps = maxf(venom_dps, 1.5 * P.power() * (1.0 + P.boon("venomous") * 0.4) * (1.5 if P.has_relic("viper") else 1.0))
		if (ink == "frost" or el != "" and P.run_n("chill") > 0) and el != "ice" and freeze_t <= 0.0:
			chill = mini(chill + 1, 3)
			chill_t = 4.0
		if burns:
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
	if burn_t > 0.0 and P.has_relic("cinderfang"):
		d *= 1.2
	if broken_t > 0.0:
		d *= 1.5 * (1.3 if P.staff == "thundermaul" else 1.0)
	if affix == "warded" and not reacted and spell != "parry":
		d *= 0.4
	if stun_t > 0.0 and is_boss():
		d *= 1.4
	if def.get("ai", "") == "shield" and stun_t <= 0.0 and freeze_t <= 0.0 and state != "rest" and spell != "parry" and G.dir_to(pos, G.player.position).dot(face) > 0.35:
		d *= 0.3
		if not o.get("quiet", false):
			G.fx.impact(pos + face * 0.9 + Vector3(0, 1.2, 0), Color("d8ccff"), 0.7)
	var crit = randf() < P.crit() and not o.get("quiet", false)
	if crit:
		d *= (2.4 if P.has_relic("lens") else 1.9) * (1.4 if P.has_relic("glass_slipper") else 1.0)
		G.director.on_crit(self)
	if not locks.is_empty():
		d *= 0.12
	if shell > 0.0:
		var soak := minf(shell, d)
		shell -= soak
		d = maxf(d - soak, 0.0)
		shell_t = 0.0
		G.fx.ring(pos + Vector3(0, height * 0.5, 0), Color("b9c4ff"), radius, radius * 1.7, 0.18)
		if shell <= 0.0:
			G.fx.burst(pos + Vector3(0, height * 0.5, 0), Color("b9c4ff"), 16, 9.0, 0.5, 0.6, Fx.SHARD, 12.0, 0.4)
			Sfx.play("crit", -3.0, 1.4)
	hp -= d
	heat = 1.0
	if poise_max > 0.0 and locks.is_empty() and broken_t <= 0.0 and hp > 0.0:
		_batter(o.get("poise", 0.0) + (34.0 if spell == "parry" else 0.0) + (20.0 if reacted else 0.0) + (3.0 if o.get("quiet", false) else (11.0 if el == "earth" else 6.0)), ink)
	if ink == "blood":
		G.player.heal(minf(d * 0.04, P.max_hp() * 0.06), false)
	if P.staff == "cinderbrand" and el == "fire" and not o.get("quiet", false) and randf() < 0.18:
		G.fx.explosion(pos, Color("ff6a2a"), 2.8)
		G.spells.area(pos, 3.0, d * 0.5, "", {"raw": true})
	var leech := P.boon("leech") + P.run_n("leech")
	if leech > 0:
		G.player.heal(d * 0.02 * leech, false)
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


## Every blow chips a big monster's balance. When it goes, it is stunned and wide open.
func _batter(n: float, ink: String) -> void:
	poise += n * (1.0 + P.boon("breaker") * 0.2) * (1.4 if P.has_relic("hammer") else 1.0) * (1.5 if P.staff == "thundermaul" else 1.0) * (2.0 if ink == "breaker" else 1.0)
	if poise < poise_max:
		return
	poise = 0.0
	poise_max *= 1.15       # it learns
	broken_t = 3.2 if is_boss() else 3.0
	stun_t = maxf(stun_t, broken_t)
	_interrupt()
	if is_boss():
		G.director.cancel_hazards(self)
		hidden = false
		_fade_to = 0.0
		_go("chase")
		cd = 1.0
	P.stats.breaks += 1
	G.director.add_style(18.0)
	P.progress("break", 1)
	G.player.gain_surge(14.0)
	G.main.hitstop(0.12)
	G.fx.add_shake(0.6)
	Sfx.play("crit", 3.0, 0.7)
	G.fx.explosion(position + Vector3(0, height * 0.4, 0), Color("ffe27a"), radius * 3.0)
	G.fx.burst(position + Vector3(0, height * 0.5, 0), Color("ffe9a0"), 20, 11.0, 0.5, 0.7, Fx.SHARD, 14.0, 0.5)
	G.fx.number(position + Vector3(0, height + 0.4, 0), "BROKEN", Color("ffe27a"), 1.7)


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
	if id in ["slime", "inkling"] and not mini:
		for i in 2:
			var e := G.director.spawn(id, level, position + Vector3(i * 1.4 - 0.7, 0, randf_range(-0.5, 0.5)))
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
	var bait := G.director.lure(self)
	lured = bait != Vector3.INF
	prey = bait if lured else G.player.position
	broken_t = maxf(broken_t - dt, 0.0)
	root_t = maxf(root_t - dt, 0.0)
	poise = maxf(poise - dt * (2.5 if is_boss() else 5.0), 0.0)
	if affix == "shielded":
		shell_t += dt
		if shell_t > 5.0 and shell <= 0.0:
			shell = max_hp * 0.25
			G.fx.ring(position + Vector3(0, 1, 0), Color("b9c4ff"), 0.5, radius * 3.0, 0.4)
	elif affix == "stormy" and awake and G.player.alive and G.dist(position, G.player.position) < 16.0:
		shell_t += edt
		if shell_t > 3.4:
			shell_t = 0.0
			G.director.hazard("circle", G.player.position + G.player.vel * 0.5, Vector3.ZERO, Vector2(2.2, 0), 1.0, dmg * 0.7, null, {"col": Color("ffe95c")})
	if venom_t > 0.0:
		venom_t -= dt
		hp -= venom_dps * venom * dt * (0.15 if not locks.is_empty() else 1.0)
		heat = maxf(heat, 0.3)
		if randf() < 0.12:
			G.fx.p(Fx.GLOW, position + Vector3(randf_range(-.4, .4), randf() * height, 0), Vector3(0, 1.2, 0), 0.4, 0.0, 0.6, Color("b6e04a"))
		if venom_t <= 0.0:
			venom = 0
			venom_dps = 0.0
		if hp <= 0.0 and not dead:
			_killed("venom")
			return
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
	elif broken_t > 0.0:
		tint = Color(1.5, 1.35, 0.8)
	elif venom > 0:
		tint = Color(0.85, 1.2, 0.6)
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
	elif affix == "frenzied":
		edt *= 1.0 + 0.6 * (1.0 - hp / max_hp)
	if G.director.has_mut("frenzy"):
		edt *= 1.35
	if P.has_arcana("gravity") and G.dist(position, G.player.position) < 9.0:
		edt *= 0.75
	st += edt
	cd -= edt * (1.0 if is_boss() else 1.1 + minf(level, 20) * 0.025)
	vel = Vector3.ZERO
	_think(edt)
	if root_t > 0.0 and not is_boss():
		vel *= 0.12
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


## True when the player is close enough to be bumped into, whoever this monster is chasing.
func _touch(pad: float) -> bool:
	return G.dist(position, G.player.position) < radius + pad and not G.player.airborne()


func _prey_vel() -> Vector3:
	return G.player.vel if not lured else Vector3.ZERO


func _dist() -> float:
	return G.dist(position, prey)


func _to() -> Vector3:
	return G.dir_to(position, prey)


## Aims where the player will be when something this fast arrives.
func _aim(spd: float) -> Vector3:
	return G.dir_to(position, prey + _prey_vel() * minf(_dist() / spd, 0.9) * randf_range(0.5, 1.0))


func _walk(d: Vector3, k := 1.0) -> void:
	vel = d * speed * k
	if d.length_squared() > 0.01:
		face = d


func _hop_up(v: float) -> void:
	_vy = v
	_y = 0.01


func _landed() -> void:
	if def.get("ai", "") == "hop":
		G.fx.burst(position, def.col, 5, 3.5, 0.3, 0.4, Fx.GLOW, 8.0, 0.2)
		if state == "air":
			if _touch(1.0):
				G.player.hurt(dmg, self)
			_go("chase")
	elif def.get("ai", "") == "leap" and state == "air":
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
			if not _charge_hit and _touch(0.75):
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
				G.director.lob(position + Vector3(0, 1.5, 0), prey + _prey_vel() * randf_range(0.5, 1.0) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * i * 2.2, 1.05, 2.1, dmg, self, def.col, "poison" if randf() < 0.35 else "")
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
				G.director.lob(position + Vector3(0, 2.6, 0), prey + _prey_vel() * 0.6, 0.9, 2.4, dmg * 0.8, self, Color("cfe8f5"))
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
					target_pos = prey + _prey_vel() * 0.75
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
						var e := G.director.spawn("bat" if G.world.wid == 0 else ["bat", "glassmoth", "cinder", "crane"][G.world.wid], level, position + Vector3(i * 2 - 1, 0, 1))
						e.awake = true
						e.make_mini()
						e.group = group
				else:
					for i in 3:
						var a := i * TAU / 3.0
						G.director.hazard("circle", prey + _prey_vel() * 0.85 + Vector3(cos(a), 0, sin(a)) * (2.6 if i > 0 else 0.0), Vector3.ZERO, Vector2(1.9, 0), 1.0 + i * 0.22, dmg, self, {"col": def.col})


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
				var back := prey - G.player.face * 2.3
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
			var t := prey + Vector3(cos(a), 0, sin(a)) * 5.0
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
			if not _charge_hit and _touch(0.6):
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


# ---------------------------------------------------------------- behaviours from beyond the gate
## Circles overhead and drops things.
func _ai_bomber(_dt: float) -> void:
	var a := G.now * 0.9 * spin + get_instance_id() % 7
	var t := prey + Vector3(cos(a), 0, sin(a)) * 6.0
	_walk(G.dir_to(position, t), clampf(G.dist(position, t) * 0.4, 0.25, 1.0))
	if cd <= 0.0 and _dist() < 12.0:
		cd = randf_range(1.7, 2.6)
		rig.attack = 1.0
		for i in (3 if elite else 2):
			G.director.lob(position + Vector3(0, 2.2, 0), prey + _prey_vel() * (0.3 + i * 0.5) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * i * 1.5, 0.85 + i * 0.15, 2.0, dmg, self, def.col)
		Sfx.play("shoot", -3.0, 0.8)


## Hides behind a tower shield. Spells from the front barely scratch it: get behind, parry, or break it.
func _ai_shield(_dt: float) -> void:
	match state:
		"chase":
			_walk(_to(), 1.0 if _dist() > 3.5 else 0.2)
			if cd <= 0.0 and _dist() < 9.0 and G.director.token(self):
				target_pos = _to()
				_go("wind")
				if _dist() < 5.0:
					G.director.hazard("cone", position, target_pos, Vector2(5.0, 0.9), 0.8, dmg, self, {"col": def.col})
				else:
					G.director.hazard("line", position, target_pos, Vector2(2.4, 11.0), 0.8, dmg, self, {"col": def.col})
					home = position
		"wind":
			face = target_pos
			if _wind(0.8):
				rig.attack = 1.0
				_go("dash" if G.dist(home, position) < 0.5 and _dist() > 4.5 else "rest")
		"dash":
			vel = target_pos * 17.0
			G.fx.ribbon_dust(position)
			if st > 0.45:
				_go("rest")
		"rest":
			if st > 1.0:
				_go("chase")
				home = Vector3.INF
				cd = randf_range(1.4, 2.4)


## Rooted to the spot, turning rings of sparks with a gap to slip through.
func _ai_turret(_dt: float) -> void:
	match state:
		"chase":
			face = _to()
			if cd <= 0.0 and _dist() < 17.0:
				_go("wind")
				_shots_left = 3 if not elite else 5
		"wind":
			if _wind(0.7):
				st = 0.25
				_shots_left -= 1
				rig.attack = 1.0
				Sfx.play("shoot", -4.0, 1.3)
				var n := 12
				var gap := randi() % n
				for i in n:
					if i != gap and i != (gap + 1) % n:
						_shot(Vector3.FORWARD.rotated(Vector3.UP, i * TAU / n + _shots_left * 0.2), 9.0, dmg * 0.8, {"size": 1.0, "life": 1.9})
				if _shots_left <= 0:
					_go("chase")
					cd = randf_range(2.6, 3.6)


## Blinks in, three quick cuts, then a breath. Parry any of them.
func _ai_duel(_dt: float) -> void:
	match state:
		"chase":
			var side := _to().rotated(Vector3.UP, PI / 2 * spin)
			_walk((_to() * clampf((_dist() - 6.0) * 0.4, -1.0, 1.0) + side * 0.7).normalized())
			face = _to()
			if cd <= 0.0 and _dist() < 12.0 and G.director.token(self):
				G.fx.burst(position + Vector3(0, 1, 0), def.col, 12, 6.0, 0.4, 0.4, Fx.SHARD, 4.0, 0.6)
				position = G.world.slide(position, prey - _to() * 2.8, radius)
				G.fx.burst(position + Vector3(0, 1, 0), def.col, 12, 6.0, 0.4, 0.4, Fx.SHARD, 4.0, 0.6)
				Sfx.play("warp", -8.0, 1.8)
				_shots_left = 3
				_slash()
		"wind":
			face = target_pos
			if _wind(0.5):
				rig.attack = 1.0
				vel = target_pos * 10.0
				_shots_left -= 1
				if _shots_left > 0:
					_slash()
				else:
					_go("rest")
		"rest":
			if st > 1.2:
				spin = -spin
				_go("chase")
				cd = randf_range(1.6, 2.8)


func _slash() -> void:
	target_pos = _to()
	_go("wind")
	G.director.hazard("cone", position, target_pos, Vector2(3.8, 0.8), 0.5, dmg * 0.7, self, {"col": def.col})


## Skips backwards, seeding the ground.
func _ai_miner(_dt: float) -> void:
	_walk(_to() if _dist() > 9.0 else -_to().rotated(Vector3.UP, 0.7 * spin), 0.8)
	face = _to()
	if cd <= 0.0:
		cd = randf_range(2.0, 3.0)
		rig.attack = 1.0
		for i in 3:
			var a := i * TAU / 3.0 + randf()
			G.director.lob(position + Vector3(0, 1.4, 0), prey + _prey_vel() * 0.5 + Vector3(cos(a), 0, sin(a)) * 3.2, 1.0 + i * 0.3, 2.1, dmg * 0.8, self, def.col, "poison" if i == 0 else "")


## Lights its own fuse and runs at you. Kill it early and it takes its friends with it.
func _ai_kamikaze(_dt: float) -> void:
	if state == "chase":
		_walk(_to(), 1.25)
		if randf() < 0.4:
			G.fx.p(Fx.STAR, position + Vector3(0, 1.4, 0), Vector3(randf_range(-1, 1), 2, 0), 0.5, 0.0, 0.3, Color("ffe27a"))
		if _dist() < 2.6:
			_go("wind")
			G.director.hazard("circle", position, Vector3.ZERO, Vector2(3.4, 0), 0.75, dmg, null, {"col": Color("ff8a3d")})
	elif _wind(0.75):
		G.spells.area(position, 3.4, max_hp, "", {"raw": true, "quiet": true})
		if not dead:
			hp = 0.0
			_killed("")


## Plants its feet and sweeps a cone of flame.
func _ai_breath(_dt: float) -> void:
	match state:
		"chase":
			_walk(_to(), 0.9)
			if cd <= 0.0 and _dist() < 7.0 and G.director.token(self):
				target_pos = _to()
				_go("wind")
				G.director.hazard("cone", position, target_pos, Vector2(7.5, 0.5), 0.8, 0.0, self, {"visual": true})
		"wind":
			face = target_pos
			if _wind(0.8):
				_go("breath")
				Sfx.play("ember", 0.0, 0.6)
		"breath":
			rig.windup = 0.7
			target_pos = target_pos.slerp(_to(), 0.012).normalized()
			face = target_pos
			for i in 3:
				var d := face.rotated(Vector3.UP, randf_range(-0.42, 0.42))
				G.fx.p(Fx.GLOW, position + Vector3(0, 0.9, 0) + d * 1.3, d * 13.0, 0.6, 2.2, 0.5, Color("ff8a3d") if i else Color("ffd25a"), 0.0, 1.0)
			var rel := G.dir_to(position, G.player.position)
			if G.dist(position, G.player.position) < 7.5 and rel.angle_to(face) < 0.5:
				G.player.hurt(dmg * 0.7, self, false)
			if st > 1.6:
				_go("chase")
				cd = randf_range(2.0, 3.0)


## Revs up, then ricochets around the field.
func _ai_bounce(_dt: float) -> void:
	match state:
		"chase":
			_walk(_to(), 0.7)
			if cd <= 0.0 and _dist() < 13.0:
				target_pos = _to()
				_go("wind")
				G.director.hazard("line", position, target_pos, Vector2(1.6, 12.0), 0.7, 0.0, self, {"visual": true})
				Sfx.play("warn", -8.0, 1.4)
		"wind":
			face = target_pos
			rig.parts["head"].rotation.x += 0.7
			if _wind(0.7):
				_go("dash")
				_shots_left = 3
				_charge_hit = false
		"dash":
			var was := position
			vel = target_pos * 16.0
			face = target_pos
			rig.parts["head"].rotation.x += 0.9
			if randf() < 0.6:
				G.fx.p(Fx.STREAK, position + Vector3(0, 0.2, 0), Vector3(randf_range(-3, 3), 4, randf_range(-3, 3)), 0.15, 0.0, 0.3, Color("ffd27a"), 12.0)
			if not _charge_hit and _touch(0.6):
				_charge_hit = true
				G.player.hurt(dmg, self)
			var ahead := was + target_pos * 1.6
			if G.world.blocked(ahead.x, ahead.z) or st > 0.75:
				_shots_left -= 1
				st = 0.0
				_charge_hit = false
				target_pos = _to().rotated(Vector3.UP, randf_range(-0.25, 0.25))
				G.fx.impact(position + Vector3(0, 0.6, 0), Color("ffe27a"), 0.8)
				if _shots_left <= 0:
					_go("rest")
		"rest":
			if st > 1.1:
				_go("chase")
				cd = randf_range(1.6, 2.6)


## Spins up, then hoses a slow turning stream. Run round it.
func _ai_gatling(dt: float) -> void:
	match state:
		"chase":
			_walk(_to() if _dist() > 10.0 else -_to(), 0.8 if _dist() > 12.0 or _dist() < 6.0 else 0.0)
			face = _to()
			if cd <= 0.0 and _dist() < 16.0:
				target_pos = _to().rotated(Vector3.UP, -0.6 * spin)
				_go("wind")
		"wind":
			face = target_pos
			if Engine.get_process_frames() % 3 == 0:
				G.fx.beam(position + Vector3(0, 1.2, 0), position + Vector3(0, 1.2, 0) + target_pos * 13.0, Color(1.0, 0.7, 0.3, 0.5), 0.12, 0.07)
			if _wind(0.8):
				_go("fire")
				home.y = 0.0
		"fire":
			target_pos = target_pos.rotated(Vector3.UP, dt * 0.75 * spin)
			face = target_pos
			home.y += dt
			if home.y > 0.10:
				home.y = 0.0
				rig.attack = 0.5
				Sfx.play("hit", -12.0, 1.5)
				_shot(target_pos.rotated(Vector3.UP, randf_range(-0.05, 0.05)), 19.0, dmg * 0.6, {"size": 0.7, "life": 1.0})
			if st > 1.7:
				spin = -spin
				_go("chase")
				cd = randf_range(2.0, 3.0)


## Throws a chain. If it catches you, you go to it.
func _ai_hook(_dt: float) -> void:
	match state:
		"chase":
			_walk(_to())
			if cd <= 0.0 and _dist() < 13.0 and G.director.token(self):
				target_pos = _to()
				if _dist() < 4.0:
					_go("chop")
					G.director.hazard("circle", position + target_pos * 2.0, Vector3.ZERO, Vector2(2.8, 0), 0.75, dmg, self)
				else:
					_go("wind")
					G.director.hazard("line", position, target_pos, Vector2(1.4, 13.0), 0.8, 0.0, self, {"visual": true})
		"wind":
			face = target_pos
			if _wind(0.8):
				rig.attack = 1.0
				var up := Vector3(0, 1.2, 0)
				G.fx.beam(position + up, position + up + target_pos * 13.0, Color("ff8a5a"), 0.5, 0.3, 0.1)
				Sfx.play("parry", -6.0, 0.6)
				var rel := G.flat(G.player.position - position)
				var along := rel.dot(target_pos)
				if along > 0.0 and along < 13.0 and (rel - target_pos * along).length() < 1.1:
					if G.player.hurt(dmg * 0.5, self) == "hit":
						var to := G.world.slide(position, position + target_pos * 2.2, 0.45)
						G.player.launch(to, 0.35, 0.6, "leap", func(): pass)
						cd = 0.15
						_go("chase")
						return
				_go("chase")
				cd = randf_range(1.6, 2.6)
		"chop":
			face = target_pos
			if _wind(0.75):
				rig.attack = 1.0
				G.fx.add_shake(0.3)
				_go("chase")
				cd = randf_range(1.4, 2.2)


## Strafes in a line, breathing fire along the ground.
func _ai_strafe(_dt: float) -> void:
	match state:
		"chase":
			var a := G.now * 0.8 * spin + get_instance_id() % 7
			var t := prey + Vector3(cos(a), 0, sin(a)) * 8.0
			_walk(G.dir_to(position, t), clampf(G.dist(position, t) * 0.4, 0.2, 1.0))
			face = _to()
			if cd <= 0.0 and _dist() < 14.0:
				target_pos = _to()
				_go("wind")
				G.director.hazard("line", position, target_pos, Vector2(3.0, 16.0), 0.9, 0.0, self, {"visual": true})
		"wind":
			face = target_pos
			if _wind(0.9):
				_go("dash")
				_shots_left = 0
		"dash":
			vel = target_pos * 18.0
			if st > _shots_left * 0.11:
				_shots_left += 1
				G.director.hazard("circle", position, Vector3.ZERO, Vector2(1.9, 0), 0.35, dmg * 0.8, null, {"col": Color("ff8a3d")})
			if st > 0.9:
				spin = -spin
				_go("chase")
				cd = randf_range(1.8, 3.0)


## Puts a finger to its lips. One of your spells stops working for a while.
func _ai_silence(_dt: float) -> void:
	match state:
		"chase":
			var side := _to().rotated(Vector3.UP, PI / 2 * spin)
			vel = (side * 0.5 + _to() * clampf((_dist() - 9.0) * 0.4, -1.0, 1.0)) * speed
			face = _to()
			if cd <= 0.0 and _dist() < 15.0:
				_go("wind")
				_shots_left = randi() % 2
				if _shots_left:
					G.director.hazard("circle", prey + _prey_vel() * 0.7, Vector3.ZERO, Vector2(3.2, 0), 1.1, dmg * 0.6, self, {"col": def.col, "hush": true})
		"wind":
			if _wind(1.1):
				rig.attack = 1.0
				if not _shots_left:
					for i in 4:
						_shot(_to().rotated(Vector3.UP, (i - 1.5) * 0.4), 8.0, dmg * 0.8, {"size": 1.3, "life": 2.8, "homing_p": 1.0})
				_go("chase")
				spin = -spin
				cd = randf_range(1.8, 2.8)


## Holds a line of starlight on you and drags it across the field.
func _ai_beam(dt: float) -> void:
	match state:
		"chase":
			_walk(_to(), 1.0 if _dist() > 7.0 else 0.0)
			face = _to()
			if cd <= 0.0 and _dist() < 14.0 and G.director.token(self):
				target_pos = _to().rotated(Vector3.UP, 0.8 * spin)
				_go("wind")
		"wind":
			face = target_pos
			if Engine.get_process_frames() % 3 == 0:
				G.fx.beam(position + Vector3(0, 1.6, 0), position + Vector3(0, 1.0, 0) + target_pos * 15.0, Color(0.7, 0.8, 1.0, 0.5), 0.2, 0.07)
			if _wind(0.9):
				_go("fire")
				Sfx.play("void", -4.0, 1.8)
		"fire":
			rig.windup = 0.5
			target_pos = target_pos.rotated(Vector3.UP, -dt * 0.85 * spin)
			face = target_pos
			G.fx.beam(position + Vector3(0, 1.6, 0), position + Vector3(0, 0.9, 0) + target_pos * 15.0, Color("cfe0ff"), 0.9, 0.06)
			var rel := G.flat(G.player.position - position)
			var along := rel.dot(target_pos)
			if along > 0.0 and along < 15.0 and (rel - target_pos * along).length() < 0.8:
				G.player.hurt(dmg * 0.8, self, false)
			if st > 2.0:
				spin = -spin
				_go("chase")
				cd = randf_range(1.8, 2.8)


## Strikes things out: long crossing lines.
func _ai_cross(_dt: float) -> void:
	match state:
		"chase":
			var side := _to().rotated(Vector3.UP, PI / 2 * spin)
			vel = (side * 0.7 + _to() * clampf((_dist() - 8.0) * 0.4, -1.0, 1.0)) * speed
			face = _to()
			if cd <= 0.0 and _dist() < 16.0:
				_go("wind")
				target_pos = _to()
				for i in (3 if elite else 2):
					var a := randf_range(-0.4, 0.4) + i * PI / 2
					var d := Vector3.FORWARD.rotated(Vector3.UP, a)
					G.director.hazard("line", prey + _prey_vel() * 0.4 - d * 9.0, d, Vector2(1.7, 18.0), 0.9 + i * 0.3, dmg * 0.9, null, {"beam": Color("ffd166")})
		"wind":
			if _wind(1.0):
				rig.attack = 1.0
				spin = -spin
				_go("chase")
				cd = randf_range(1.8, 2.8)


## Your own tricks, back at you.
func _ai_mage(_dt: float) -> void:
	match state:
		"chase":
			var side := _to().rotated(Vector3.UP, PI / 2 * spin)
			_walk((side + _to() * clampf((_dist() - 8.0) * 0.4, -1.0, 1.0)).normalized())
			face = _to()
			if cd <= 0.0:
				_shots_left = randi() % 4
				if _shots_left == 0 and _dist() > 13.0:
					_shots_left = 1
				_go("wind")
				if _shots_left == 2:
					G.director.hazard("circle", prey + _prey_vel() * 0.8, Vector3.ZERO, Vector2(3.6, 0), 1.1, dmg * 1.2, self, {"meteor": true})
		"wind":
			face = _to()
			if _wind(0.55):
				rig.attack = 1.0
				match _shots_left:
					0:
						for i in 7:
							_shot(_to().rotated(Vector3.UP, (i - 3) * 0.13), 17.0, dmg * 0.6, {"size": 0.8, "kind": Fx.SHARD, "life": 0.8})
					1:
						for i in 3:
							_shot(_aim(21.0).rotated(Vector3.UP, (i - 1) * 0.16), 21.0, dmg * 0.8, {"size": 1.1, "life": 1.1})
					3:
						G.fx.burst(position + Vector3(0, 1, 0), def.col, 12, 6.0, 0.5, 0.4)
						position = G.world.slide(position, prey + _to().rotated(Vector3.UP, PI * 0.5 * spin) * 6.0, radius)
						G.fx.burst(position + Vector3(0, 1, 0), def.col, 12, 6.0, 0.5, 0.4)
						Sfx.play("warp", -8.0, 1.4)
				_go("chase")
				spin = -spin
				cd = randf_range(1.0, 1.8) if _shots_left != 3 else 0.2


## Falls on its fists. The floor carries it to you.
func _ai_shock(_dt: float) -> void:
	match state:
		"chase":
			_walk(_to())
			if cd <= 0.0 and _dist() < 12.0:
				target_pos = _to()
				_go("wind")
				if _dist() < 5.0:
					G.director.hazard("circle", position + target_pos * 2.2, Vector3.ZERO, Vector2(3.6, 0), 0.95, dmg, self)
					_shots_left = 0
				else:
					_shots_left = 1
		"wind":
			face = target_pos
			if _wind(0.95):
				rig.attack = 1.0
				G.fx.add_shake(0.5)
				Sfx.play("stone", 0.0, 0.7)
				if _shots_left:
					G.director.shockwave(position, 10.0, dmg * 0.7, self)
				_go("chase")
				cd = randf_range(2.0, 3.0)
