class_name Player
extends Node3D
## The wizard: movement, dash, parry, health and the Resonance chain.

const PARRY := 0.34
const BEAT := 1.15             # seconds for the Resonance ring to close

var rig: Rig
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
var staff_node: MeshInstance3D
var _step := 0.0
var _broom_t := 0.0


func _ready() -> void:
	rig = Rig.make("wizard")
	rig.scale = Vector3.ONE * 1.05
	add_child(rig)
	broom = MeshInstance3D.new()
	broom.mesh = ModelLib.mesh("broom")
	broom.material_override = rig.mat
	broom.position.y = 0.55
	broom.visible = false
	add_child(broom)
	staff_node = MeshInstance3D.new()
	staff_node.material_override = rig.mat
	staff_node.position = Vector3(0.06, -0.23, 0.12)
	rig.parts["arm_r"].add_child(staff_node)
	hold_staff()
	refill()


## Shows the equipped staff. It grows a little as it is upgraded.
func hold_staff() -> void:
	staff_node.mesh = ModelLib.mesh("staff_" + P.staff)
	staff_node.scale = Vector3.ONE * (1.0 + P.staff_lv() * 0.025)


func refill() -> void:
	hp = P.max_hp()
	mana = P.max_mana()
	dash_n = P.dash_charges()


func update(dt: float) -> void:
	if not alive:
		rig.rotation.x = lerpf(rig.rotation.x, -1.5, minf(dt * 5.0, 1.0))
		return
	parry_t = maxf(parry_t - dt, 0.0)
	parry_cd = maxf(parry_cd - dt, 0.0)
	inv = maxf(inv - dt, 0.0)
	slow_t = maxf(slow_t - dt, 0.0)
	var drought := 0.5 if G.director.has_mut("drought") else 1.0
	var in_time := G.spells.time_t > 0.0 and P.spell_lv("time") >= 3
	mana = minf(mana + P.mana_regen() * drought * (2.0 if in_time else 1.0) * dt, P.max_mana())
	if regen_t > 0.0:
		regen_t -= dt
		hp = minf(hp + regen_rate * dt, P.max_hp())
	if not G.director.in_combat():
		hp = minf(hp + P.max_hp() * (0.05 if P.staff == "heartwood" else 0.022) * dt, P.max_hp())
	if dash_n < P.dash_charges():
		dash_cd -= dt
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
	var spd := P.speed() * (0.55 if slow_t > 0.0 else 1.0)
	_broom_t = _broom_t + dt if move.length() > 0.7 and not G.director.in_combat() and "bramblemaw" in P.bosses and G.main.stroke.is_empty() else 0.0
	riding = _broom_t > 1.2
	broom.visible = riding
	if riding:
		spd *= 1.75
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
		if dash_t <= 0.0 and move.length() > 0.1:
			face = face.slerp(want.normalized(), minf(dt * 12.0, 1.0)).normalized() if face.dot(want.normalized()) > -0.98 else want.normalized()
	else:
		position.y = G.world.ground(position.x, position.z)
	rig.rotation.y = atan2(face.x, face.z)
	var sp := vel.length()
	rig.animate("biped", dt, 0.0 if riding else sp)
	if riding:
		rig.position.y = 0.7 + sin(G.now * 4.0) * 0.08
		rig.rotation.x = 0.25
		broom.rotation.y = rig.rotation.y
		broom.position.y = rig.position.y + 0.25
		if randf() < 0.5:
			G.fx.p(Fx.STAR, position + Vector3(0, 0.9, 0) - face, Vector3(0, 0.4, 0), 0.4, 0.0, 0.6, Color("ffd98a"))
	elif sp > 2.0 and dash_t <= 0.0:
		_step -= dt * sp
		if _step <= 0.0:
			_step = 3.0
			Sfx.play("step", -8.0, 1.0, 0.2)
			if G.world.height(position.x, position.z) < 0.0:
				G.fx.burst(Vector3(position.x, 0.05, position.z), Color(0.8, 0.95, 1.0, 0.7), 4, 2.2, 0.18, 0.4)
			else:
				G.fx.ribbon_dust(position)


func dash() -> void:
	if not alive or dash_n <= 0 or dash_t > 0.0:
		return
	if dash_n == P.dash_charges():
		dash_cd = P.dash_time()
	dash_n -= 1
	dash_t = 0.17
	inv = maxf(inv, 0.3)
	dash_dir = Vector3(move.x, 0, move.y).normalized() if move.length() > 0.15 else face
	face = dash_dir
	mask_ready = P.has_relic("mask")
	Sfx.play("dash")


func try_parry() -> void:
	if not alive or parry_cd > 0.0:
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
	if inv > 0.0 or G.director.safe():
		return ""
	if shield > 0:
		shield -= 1
		inv = 0.5
		G.fx.ring(position + Vector3(0, 1, 0), Color("ff9dbb"), 0.5, 2.0)
		return ""
	dmg *= 1.0 - P.gear.robe * 0.02
	if P.has_relic("hollowcrown"):
		dmg *= 1.15
	if G.director.has_mut("glass"):
		dmg *= 2.0
	hp -= dmg
	inv = 0.55
	drop_chain()
	P.break_streak()
	rig.hit_flash(Color("ff4040"))
	Sfx.play("hurt")
	G.fx.add_shake(0.5)
	G.fx.number(position + Vector3(0, 2.2, 0), str(int(round(dmg))), Color("ff6b5e"), 1.2)
	G.hud.hurt_flash()
	if src is Enemy and P.has_relic("thornheart"):
		src.damage(20.0 * P.power(), "", {"raw": true})
	if hp <= 0.0:
		if P.has_relic("candle") and not candle_used:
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


func _parried(src, dmg: float) -> void:
	parry_t = maxf(parry_t, 0.12)
	parry_cd = 0.0
	inv = maxf(inv, 0.25)
	mana = minf(mana + 22.0, P.max_mana())
	P.stats.parries += 1
	P.progress("parry", 1)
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
