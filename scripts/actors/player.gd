class_name Player
extends Node3D
## The wizard: walking, dashing, leaping and flying, parries and dodges, health, Resonance and Surge.

const PARRY := 0.34
const BEAT := 1.15             # seconds for the Resonance ring to close

var rig: Hero
var hp := 100.0
var mana := 100.0
var move := Vector2.ZERO
var vel := Vector3.ZERO
var face := Vector3(0, 0, 1)
var alive := true
var parry_t := 0.0
var parry_cd := 0.0
var inv := 0.0
var dash_t := 0.0
var dash_dir := Vector3.ZERO
var dash_n := 1
var dash_cd := 0.0
var chain := 0
var beat_t := -1.0             # counts up to BEAT while a ring is closing, -1 when idle
var regen_t := 0.0
var regen_rate := 0.0
var shield := 0
var mask_ready := false
var free_casts := 0
var slow_t := 0.0
var candle_used := false
var broom: MeshInstance3D
var riding := false
var dodge_t := 0.0             # seconds since a dash began in which a hit counts as a perfect dodge
var flow_ready := false        # the next spell after a perfect dodge hits harder
var surge := 0.0               # 0..100
var surge_t := 0.0
var haste_t := 0.0
var swift_t := 0.0             # after a movement spell, for the Feather Anklet
var blink_up := false          # Blink level 4 readies the next spell
var fly_t := 0.0
var fly_speed := 1.0
var hop := {}                  # a leap or a pull in progress: {from, to, t, dur, high, f}
var echo_at := Vector3.INF     # where Echo Step will snap back to
var echo_hp := 0.0
var echo_t := 0.0
var reborn_t := 0.0
var crane_used := false
var buffs := {}                # potion -> seconds left
var hush := {}                 # spells a Hushed has silenced -> seconds left
var firm := Vector3.ZERO       # last solid ground, for falls
var blame := {}                # what last hurt you
var _alt := 0.0                # height above the ground
var _lean := 0.0
var _step := 0.0
var _broom_t := 0.0


func _ready() -> void:
	rig = Hero.wear(P.outfit)
	rig.scale = Vector3.ONE * 1.05
	add_child(rig)
	broom = MeshInstance3D.new()
	broom.mesh = ModelLib.mesh("broom")
	broom.material_override = rig.mat
	broom.position.y = 0.55
	broom.visible = false
	add_child(broom)
	refill()


## Shows the equipped staff. It grows a little as it is upgraded.
func hold_staff() -> void:
	rig.hold(P.staff, P.staff_lv())


## Two arcana change how big you are.
func resize() -> void:
	rig.scale = Vector3.ONE * 1.05 * (1.4 if P.has_arcana("giant") else (0.68 if P.has_arcana("sprite") else 1.0))


func blame_on(e: Enemy) -> void:
	blame = {} if e.is_boss() else {"type": e.id, "level": e.level, "nemesis": e.has_meta("nemesis")}


func refill() -> void:
	hp = P.max_hp()
	mana = P.max_mana()
	dash_n = P.dash_charges()
	buffs.clear()
	hush.clear()
	ground_me()


## Ends every leap, flight and echo, and puts both feet down.
func ground_me() -> void:
	G.fx.tele_free(hop.get("mark"))
	hop = {}
	fly_t = 0.0
	_alt = 0.0
	haste_t = 0.0
	echo_t = 0.0
	echo_at = Vector3.INF
	firm = position
	rig.set_mode("")
	rig.position.y = 0.0


func airborne() -> bool:
	return fly_t > 0.0 or not hop.is_empty()


func buff(id: String) -> bool:
	return float(buffs.get(id, 0.0)) > 0.0


func update(dt: float) -> void:
	if not alive:
		rig.set_mode("dead")
		rig.update(dt, 0.0)
		return
	parry_t = maxf(parry_t - dt, 0.0)
	parry_cd = maxf(parry_cd - dt, 0.0)
	inv = maxf(inv - dt, 0.0)
	slow_t = maxf(slow_t - dt, 0.0)
	dodge_t = maxf(dodge_t - dt, 0.0)
	haste_t = maxf(haste_t - dt, 0.0)
	swift_t = maxf(swift_t - dt, 0.0)
	reborn_t = maxf(reborn_t - dt, 0.0)
	for d in [buffs, hush]:
		for k in d.keys():
			d[k] -= dt
			if d[k] <= 0.0:
				d.erase(k)
	if surge_t > 0.0:
		surge_t -= dt
		surge = 100.0 * maxf(surge_t, 0.0) / surge_len()
		var a := randf() * TAU
		G.fx.p(Fx.STREAK, position + Vector3(cos(a) * 0.9, 0.1, sin(a) * 0.9), Vector3(0, 6.0, 0), 0.22, 0.02, 0.5, Color("ffd34d"), 0.0, 0.0, 1.0, 5.0)
	var drought := 0.5 if G.director.has_mut("drought") else 1.0
	var in_time := G.spells.time_t > 0.0 and P.spell_lv("time") >= 3
	mana = minf(mana + P.mana_regen() * drought * (2.0 if in_time else 1.0) * (4.0 if buff("blue") else 1.0) * (3.0 if G.director.has_omen("deepwell") else 1.0) * dt, P.max_mana())
	if regen_t > 0.0:
		regen_t -= dt
		hp = minf(hp + regen_rate * dt, P.max_hp())
	hp = minf(hp, P.max_hp())
	if not G.director.in_combat() and (not P.has_arcana("thirst") or G.director.safe()):
		hp = minf(hp + P.max_hp() * (0.05 if P.staff == "heartwood" else 0.022) * dt, P.max_hp())
	if dash_n < P.dash_charges():
		dash_cd -= dt * (2.0 if haste_t > 0.0 and P.spell_lv("haste") >= 5 else 1.0) * (2.0 if G.director.has_omen("feather") else 1.0)
		if dash_cd <= 0.0:
			dash_n += 1
			dash_cd = P.dash_time()
	if beat_t >= 0.0:
		beat_t += dt
		if beat_t > BEAT + 0.32:
			beat_t = -1.0
			drop_chain()
	# movement
	var want := Vector3(move.x, 0, move.y)
	var spd := P.speed() * (0.55 if slow_t > 0.0 else 1.0) * (1.5 if haste_t > 0.0 else 1.0) * (1.25 if buff("swift") else 1.0) * (1.15 if G.director.has_omen("feather") else 1.0)
	_broom_t = _broom_t + dt if move.length() > 0.7 and not G.director.in_combat() and "bramblemaw" in P.bosses and G.main.stroke.is_empty() and not airborne() else 0.0
	riding = _broom_t > 1.2
	broom.visible = riding
	if riding:
		spd *= 1.75
	if not hop.is_empty():
		_hop(dt)
	elif fly_t > 0.0:
		_fly(dt, want, spd)
	else:
		if dash_t > 0.0:
			dash_t -= dt
			vel = dash_dir * (30.0 if P.has_relic("feather") else 25.0)
			if P.boon("dash_fire") > 0 and randf() < 0.5:
				G.spells.fire_patch(position, 1.4, 2.0, 5.0 * P.boon("dash_fire"))
			G.fx.p(Fx.GLOW, position + Vector3(0, 0.9, 0), Vector3.ZERO, 1.3, 0.2, 0.3, Color(0.55, 0.9, 1.0, 0.6))
		else:
			vel = vel.lerp(want * spd, 1.0 - exp(-dt * 13.0))
		if vel.length_squared() > 0.02:
			position = G.world.slide(position, position + vel * dt, 0.45)
			_turn_to(want, dt * 12.0)
		else:
			position.y = G.world.ground(position.x, position.z)
		if G.world.height(position.x, position.z) > 0.2:
			firm = position
		elif G.world.wid == 2 and G.world.height(position.x, position.z) < -0.05:
			# wading in lava
			hp = maxf(hp - P.max_hp() * 0.05 * dt, 1.0)
			G.fx.p(Fx.GLOW, position + Vector3(randf_range(-.4, .4), 0.1, randf_range(-.4, .4)), Vector3(0, 3, 0), 0.6, 0.0, 0.5, Color("ff8a3d"))
	if haste_t > 0.0 and vel.length() > 3.0:
		G.fx.p(Fx.STREAK, position + Vector3(randf_range(-.4, .4), randf_range(0.3, 1.7), 0), -vel * 0.2, 0.14, 0.02, 0.35, Color("fff27a"), 0.0, 0.0, 1.0, 9.0)
	if echo_t > 0.0:
		echo_t -= dt
		if echo_t <= 0.0:
			G.spells.echo_faded()
	rig.rotation.y = atan2(face.x, face.z)
	var sp := vel.length()
	var side := vel.normalized().cross(face).y if sp > 1.0 else 0.0
	_lean = lerpf(_lean, clampf(side * 2.0, -1.0, 1.0), minf(dt * 8.0, 1.0))
	if hop.get("pose", "") != "":
		rig.set_mode(hop.pose)
	elif fly_t > 0.0:
		rig.set_mode("fly")
	elif dash_t > 0.0:
		rig.set_mode("dash")
	elif parry_t > 0.05:
		rig.set_mode("parry")
	elif riding:
		rig.set_mode("ride")
	else:
		rig.set_mode("")
	rig.update(dt, 0.0 if riding or airborne() else sp, _lean)
	rig.position.y = move_toward(rig.position.y, 0.7 + sin(G.now * 4.0) * 0.08 if riding else 0.0, dt * 6.0)
	if riding:
		broom.rotation.y = rig.rotation.y
		broom.position.y = rig.position.y + 0.42
		if randf() < 0.5:
			G.fx.p(Fx.STAR, position + Vector3(0, 0.9, 0) - face, Vector3(0, 0.4, 0), 0.4, 0.0, 0.6, Color("ffd98a"))
	elif sp > 2.0 and dash_t <= 0.0 and not airborne():
		_step -= dt * sp
		if _step <= 0.0:
			_step = 3.0
			Sfx.play("step", -8.0, 1.0, 0.2)
			if G.world.height(position.x, position.z) < 0.0:
				G.fx.burst(Vector3(position.x, 0.05, position.z), Color(0.8, 0.95, 1.0, 0.7), 4, 2.2, 0.18, 0.4)
			else:
				G.fx.ribbon_dust(position)


func _turn_to(want: Vector3, k: float) -> void:
	if dash_t <= 0.0 and move.length() > 0.1 and not rig.act in ["thrust", "sweep"]:
		var w := want.normalized()
		face = face.slerp(w, minf(k, 1.0)).normalized() if face.dot(w) > -0.98 else w


## Starts an arc through the air. Nothing on the ground can touch you until you land.
func launch(to: Vector3, dur: float, high: float, pose: String, landed: Callable, mark: MeshInstance3D = null) -> void:
	G.fx.tele_free(hop.get("mark"))
	hop = {"from": position, "to": to, "t": 0.0, "dur": dur, "high": high, "pose": pose, "f": landed, "mark": mark}
	dash_t = 0.0
	fly_t = 0.0
	inv = maxf(inv, dur + 0.15)
	if G.dist(position, to) > 0.3:
		face = G.dir_to(position, to)


func _hop(dt: float) -> void:
	hop.t += dt
	var k := clampf(hop.t / hop.dur, 0.0, 1.0)
	var p: Vector3 = hop.from.lerp(hop.to, k)
	var y0: float = hop.from.y
	var y1 := G.world.ground(hop.to.x, hop.to.z)
	position = Vector3(p.x, lerpf(y0, y1, k) + 4.0 * hop.high * k * (1.0 - k), p.z)
	vel = Vector3.ZERO
	if hop.high > 1.0:
		G.fx.p(Fx.STREAK, position + Vector3(randf_range(-.3, .3), 0.6, randf_range(-.3, .3)), Vector3(0, -3, 0), 0.2, 0.02, 0.4, Color("ffe0b0"), 0.0, 0.0, 0.8, 6.0)
	if k >= 1.0:
		var f: Callable = hop.f
		G.fx.tele_free(hop.mark)
		hop = {}
		position.y = y1
		f.call()
		if not G.world.walkable(position.x, position.z):
			_rescue()


func fly(t: float, speed: float) -> void:
	fly_t = t
	fly_speed = speed
	_alt = maxf(_alt, 0.4)
	dash_t = 0.0


func _fly(dt: float, want: Vector3, spd: float) -> void:
	fly_t -= dt
	inv = maxf(inv, 0.12)
	vel = vel.lerp((want if want.length() > 0.1 else face * 0.35) * spd * 1.65 * fly_speed, 1.0 - exp(-dt * 6.0))
	var p := position + vel * dt
	p.x = clampf(p.x, -372.0, 372.0)
	p.z = clampf(p.z, -372.0, 372.0)
	_turn_to(want, dt * 7.0)
	_alt = move_toward(_alt, 2.6 if fly_t > 0.45 else 0.3, dt * 6.0)
	var floor_y := maxf(G.world.ground(p.x, p.z), 0.0)
	p.y = lerpf(position.y, floor_y + _alt + sin(G.now * 5.0) * 0.12, minf(dt * 9.0, 1.0))
	position = p
	if fly_t <= 0.0:
		fly_t = 0.0
		position.y = G.world.ground(position.x, position.z)
		if G.world.walkable(position.x, position.z):
			G.fx.explosion(position, Color("ffb05a"), 2.2)
			G.spells.landed_flight()
		else:
			_rescue()


## Fell in. Fished out where the ground last held, a little worse for it.
func _rescue() -> void:
	G.fx.burst(Vector3(position.x, 0.2, position.z), Color(0.9, 0.97, 1.0, 0.8), 18, 8.0, 0.5, 0.7)
	position = firm
	position.y = G.world.ground(firm.x, firm.z)
	vel = Vector3.ZERO
	hp = maxf(hp - P.max_hp() * 0.12, 1.0)
	inv = 1.2
	G.hud.toast("You fell short.", Color("b8c0cc"))
	Sfx.play("warp", -4.0)


func surge_len() -> float:
	return 16.0 if P.has_relic("final_page") else 8.0


## Skill fills Surge: clean sigils, parries, dodges, breaks and kills.
func gain_surge(n: float) -> void:
	if surge_t > 0.0 or P.level < 3:
		return
	var was := surge
	surge = minf(surge + n * (1.0 + P.boon("surge") * 0.2) * (1.4 if P.has_relic("drum") else 1.0) * (3.0 if G.director.has_mut("unbound") else 1.0) * (1.0 + P.run_n("surge")), 100.0)
	if surge >= 100.0 and was < 100.0:
		Sfx.play("learn", -6.0, 1.3)
		G.hud.surge_ready()


## Spells cost nothing, recharge at once and always resonate, for a few seconds.
func start_surge() -> void:
	if not alive or surge < 100.0 or surge_t > 0.0:
		return
	surge_t = surge_len()
	P.stats.surges += 1
	chain = P.max_chain()
	G.spells.cds.clear()
	inv = maxf(inv, 1.0)
	rig.play("raise")
	G.main.hitstop(0.12)
	G.fx.add_shake(0.6)
	G.fx.explosion(position, Color("ffd34d"), 6.0)
	for i in 3:
		G.fx.ring(position + Vector3(0, 0.6, 0), Color("ffe9a0"), 0.5, 6.0 + i * 3.0, 0.5 + i * 0.15)
	G.spells.area(position, 7.0, 30.0 * P.power(), "", {"push": 12.0, "stun": 1.0})
	Sfx.play("level")
	G.hud.banner("Surge", "Everything is free. Go", Color("ffd34d"))


func drink() -> void:
	var id := P.belt
	if not alive or int(P.potions.get(id, 0)) <= 0:
		return
	var d: Dictionary = DB.POTIONS[id]
	var k := 1.5 if P.has_relic("honey") else 1.0
	P.potions[id] -= 1
	match id:
		"red":
			heal(P.max_hp() * 0.5 * k)
		"blue":
			mana = P.max_mana()
		"star":
			surge = 99.0
			gain_surge(5.0)
	if d.dur > 0.0:
		buffs[id] = d.dur * k
	Sfx.play("mend", -3.0, 1.3)
	G.fx.burst(position + Vector3(0, 1.2, 0), d.col, 18, 5.0, 0.5, 0.8)
	G.fx.number(position + Vector3(0, 2.6, 0), d.name, d.col)
	if P.potions[id] <= 0:
		for o in DB.POTIONS:
			if int(P.potions.get(o, 0)) > 0:
				P.belt = o
				break


func dash() -> void:
	if not alive or dash_n <= 0 or dash_t > 0.0 or airborne():
		return
	if dash_n == P.dash_charges():
		dash_cd = P.dash_time()
	dash_n -= 1
	dash_t = 0.17
	inv = maxf(inv, 0.3)
	dodge_t = 0.22 + P.boon("flow") * 0.05
	dash_dir = Vector3(move.x, 0, move.y).normalized() if move.length() > 0.15 else face
	face = dash_dir
	mask_ready = P.has_relic("mask")
	Sfx.play("dash")
	G.director.on_dash()


func try_parry() -> void:
	if not alive or parry_cd > 0.0:
		return
	if airborne():
		return
	parry_t = PARRY
	parry_cd = 0.55
	G.fx.ring(position + Vector3(0, 1, 0), Color(0.8, 0.95, 1.0, 0.7), 0.5, 1.5, 0.28)
	Sfx.play("ward_tap", -3.0)


## True when the finger lands inside the golden part of the ring.
func on_beat() -> bool:
	if beat_t < 0.0:
		return false
	var w := 0.17 + P.boon("echo") * 0.05 + (0.06 if P.staff == "baton" else 0.0)
	return absf(beat_t - BEAT) <= w


func add_chain() -> void:
	chain = mini(chain + 1, P.max_chain())
	P.stats.best_chain = maxi(P.stats.best_chain, chain)
	P.progress("chain", chain)
	Sfx.play("res%d" % clampi(chain, 1, 6), 0.0, 1.0, 0.0)
	G.fx.ring(position + Vector3(0, 1.0, 0), Color("ffc65c"), 0.6, 2.4, 0.35)


func drop_chain() -> void:
	if chain > 0 and P.has_relic("metronome"):
		chain -= 1
		if chain > 0:
			beat_t = 0.0
	else:
		chain = 0


func heal(n: float, show := true) -> void:
	if not alive or n <= 0.0:
		return
	hp = minf(hp + n, P.max_hp())
	if show and n >= 1.0:
		G.fx.number(position + Vector3(0, 2.4, 0), "+%d" % int(round(n)), Color("8df59a"))


## Returns "parry", "hit", "" (dodged) so attackers can react.
func hurt(dmg: float, src = null, parryable := true) -> String:
	if not alive:
		return ""
	if parry_t > 0.0 and parryable:
		_parried(src, dmg)
		return "parry"
	if dodge_t > 0.0 and not G.director.safe():
		_dodged()
		return ""
	if inv > 0.0 or airborne() or G.director.safe():
		return ""
	if shield > 0:
		shield -= 1
		inv = 0.5
		G.fx.ring(position + Vector3(0, 1, 0), Color("ff9dbb"), 0.5, 2.0)
		return ""
	dmg *= P.armour() * (0.6 if buff("stone") else 1.0)
	if P.has_relic("hollowcrown"):
		dmg *= 1.15
	if G.director.has_mut("glass"):
		dmg *= 2.0
	if G.director.has_mut("champions"):
		dmg *= 1.33
	hp -= dmg
	inv = 0.55
	if src is Enemy:
		blame_on(src)
	G.director.on_hurt(src)
	drop_chain()
	P.break_streak()
	rig.hit_flash(Color("ff4040"))
	rig.flinch = 1.0
	Sfx.play("hurt")
	G.fx.add_shake(0.5)
	G.fx.number(position + Vector3(0, 2.2, 0), str(int(round(dmg))), Color("ff6b5e"), 1.2)
	G.hud.hurt_flash()
	if src is Enemy and P.has_relic("thornheart"):
		src.damage(20.0 * P.power(), "", {"raw": true})
	if hp <= 0.0:
		if reborn_t > 0.0 or P.has_relic("paper_crane") and not crane_used:
			if reborn_t > 0.0:
				reborn_t = 0.0
			else:
				crane_used = true
			hp = P.max_hp() * 0.5
			inv = 2.5
			G.main.hitstop(0.2)
			G.fx.explosion(position, Color("ffb05a"), 7.0)
			G.spells.area(position, 8.0, 60.0 * P.power(), "", {"burn": true, "push": 12.0})
			G.hud.banner("Not yet", "You rise again", Color("ffb05a"))
			Sfx.play("learn")
		elif P.has_relic("candle") and not candle_used:
			candle_used = true
			hp = 1.0
			inv = 2.0
			G.fx.explosion(position, Color("ffcf5a"), 3.0)
			G.hud.toast("The Grave Candle flickers. You live.", Color("ffcf5a"))
		else:
			hp = 0.0
			alive = false
			G.main.player_died()
	return "hit"


## A dash through the very moment of a hit. Time trips over itself, and the next spell lands harder.
func _dodged() -> void:
	dodge_t = 0.0
	inv = maxf(inv, 0.45)
	flow_ready = true
	P.stats.dodges += 1
	P.progress("dodge", 1)
	G.director.add_style(14.0)
	gain_surge(12.0)
	G.spells.time_t = maxf(G.spells.time_t, 1.0 + P.boon("flow") * 0.35)
	G.hud.time_flash(G.spells.time_t)
	if P.has_relic("dewdrop"):
		heal(P.max_hp() * 0.08)
	Sfx.play("time", -6.0, 1.7)
	G.fx.ring(position + Vector3(0, 1, 0), Color("b6f5ff"), 0.5, 5.0, 0.5)
	G.fx.number(position + Vector3(0, 2.6, 0), "FLOW", Color("b6f5ff"), 1.4)


func _parried(src, dmg: float) -> void:
	parry_t = maxf(parry_t, 0.12)
	parry_cd = 0.0
	inv = maxf(inv, 0.25)
	mana = minf(mana + 22.0, P.max_mana())
	P.stats.parries += 1
	P.progress("parry", 1)
	G.director.on_parry()
	gain_surge(10.0)
	rig.play("strike")
	Sfx.play("parry")
	G.main.hitstop(0.09)
	G.fx.add_shake(0.25)
	var c := position + Vector3(0, 1.1, 0)
	G.fx.ring(c, Color("ffffff"), 0.4, 2.6, 0.3)
	G.fx.burst(c, Color("fff0b0"), 14, 9.0, 0.3, 0.4, Fx.STREAK)
	G.fx.number(position + Vector3(0, 2.6, 0), "PARRY", Color("fff0b0"), 1.3)
	if P.boon("parry_heal") > 0:
		heal(5.0 * P.boon("parry_heal"))
	if P.has_relic("bell"):
		dash_n = P.dash_charges()
	if src is Enemy and is_instance_valid(src):
		src.stagger(1.1)
		src.damage((16.0 + dmg * 0.6) * P.power(), "parry", {})
	if P.boon("parry_nova") > 0:
		G.fx.explosion(position, Color("dff6ff"), 4.0)
		G.spells.area(position, 4.5, 20.0 * P.boon("parry_nova") * P.power(), "parry", {"push": 7.0})
	if beat_t < 0.0 and chain > 0:
		beat_t = 0.0
