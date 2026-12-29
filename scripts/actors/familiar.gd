class_name Familiar
extends Node3D
## A small friend that trots or flutters behind you and does one useful trick.

var id := ""
var def: Dictionary
var rig: Rig
var t := 0.0
var _vel := Vector3.ZERO


func setup(pet: String) -> void:
	id = pet
	def = DB.PETS[id]
	rig = Rig.make(id)
	rig.scale = Vector3.ONE * (2.5 if P.has_arcana("pack") else 1.35)
	add_child(rig)
	position = G.player.position + Vector3(1.5, 0, 1)
	t = 1.0


## Tricks grow with the familiar's level and your own power.
func might() -> float:
	return P.power() * (1.0 + (P.pet_lv() - 1) * 0.35) * (1.0 + P.boon("kinship") * 0.25)


func update(dt: float) -> void:
	var pl := G.player
	var back := pl.position - pl.face * 1.5 + pl.face.rotated(Vector3.UP, PI / 2) * 1.3
	var gap := G.dist(position, back)
	if gap > 25.0:
		position = back
	var want := G.dir_to(position, back) * clampf(gap * 3.2, 0.0, 22.0) if gap > 0.4 else Vector3.ZERO
	_vel = _vel.lerp(want, minf(dt * 7.0, 1.0))
	position += _vel * dt
	position.y = maxf(G.world.ground(position.x, position.z), 0.0)
	if pl.airborne():
		position.y = maxf(position.y, pl.position.y - 0.4)
	var look := _vel if _vel.length() > 1.0 else pl.face
	rig.rotation.y = lerp_angle(rig.rotation.y, atan2(look.x, look.z), minf(dt * 8.0, 1.0))
	rig.animate(def.anim, dt, _vel.length())
	t -= dt * (1.4 if P.has_relic("whistle") else 1.0) * (2.0 if P.has_arcana("pack") else 1.0)
	if t <= 0.0 and pl.alive:
		t = def.every
		call("_" + id.trim_prefix("fam_"))


func _foe(reach := 15.0) -> Enemy:
	return G.spells.nearest(G.player.position, reach) if G.director.in_combat() else null


func _mouth() -> Vector3:
	return position + Vector3(0, 0.8, 0)


func _fox() -> void:
	var e := _foe()
	if e:
		rig.attack = 1.0
		G.spells.shoot(_mouth(), G.dir_to(position, e.position), 22.0, 9.0 * might(), "", {"life": 1.0, "size": 1.0, "col": def.col, "homing": 3.0, "opts": {"burn": true}})


func _owl() -> void:
	var e := _foe()
	if e:
		rig.attack = 1.0
		G.fx.burst(e.position + Vector3(0, 2.5, 0), Color("dff8ff"), 12, 3.0, 0.4, 0.7, Fx.SHARD, 9.0, 0.5)
		G.spells.area(e.position, 3.4, 9.0 * might(), "frost", {"quiet": true})


func _jelly() -> void:
	var pl := G.player
	if pl.hp < P.max_hp() - 1.0:
		var need := 1.0 - pl.hp / P.max_hp()
		pl.heal(P.max_hp() * (0.02 + 0.03 * need) * (1.0 + (P.pet_lv() - 1) * 0.2 + P.boon("kinship") * 0.25))
		G.fx.beam(_mouth(), pl.position + Vector3(0, 1, 0), def.col, 0.4, 0.35, 0.2)


func _crow() -> void:
	for d: Dictionary in G.director.drops:
		if d.t > 0.5 and G.dist(d.p, G.player.position) < 26.0:
			d.v = (G.player.position + Vector3(0, 1, 0) - d.p).normalized() * 20.0


func _turtle() -> void:
	if G.player.shield < 1 and G.director.in_combat():
		G.player.shield = 1
		G.fx.ring(G.player.position + Vector3(0, 1, 0), def.col, 0.5, 2.4, 0.5)
		G.fx.number(G.player.position + Vector3(0, 2.6, 0), "Shielded", def.col, 0.9)
		t = def.every / (1.0 + (P.pet_lv() - 1) * 0.15)


func _spark() -> void:
	var hit := []
	for i in 3:
		var e := G.spells.nearest(G.player.position, 13.0, hit) if G.director.in_combat() else null
		if e:
			hit.append(e)
			G.fx.beam(_mouth(), e.position + Vector3(0, 1, 0), def.col, 0.4, 0.22, 0.45)
			e.damage(8.0 * might(), "", {"raw": true})
			if hit.size() == 1:
				Sfx.play("storm", -14.0, 1.6)


func _moth() -> void:
	var k := 1.0 + (P.pet_lv() - 1) * 0.25 + P.boon("kinship") * 0.25
	G.player.mana = minf(G.player.mana + 5.0 * k, P.max_mana())
	if G.director.in_combat():
		G.player.gain_surge(0.8 * k)


func _dragon() -> void:
	var e := _foe(9.0)
	if e == null:
		t = 0.4
		return
	rig.attack = 1.0
	var d := G.dir_to(position, e.position)
	rig.rotation.y = atan2(d.x, d.z)
	for i in 16:
		var v := d.rotated(Vector3.UP, randf_range(-0.45, 0.45))
		G.fx.p(Fx.GLOW, _mouth(), v * randf_range(8.0, 16.0), 0.5, 2.0, 0.5, Color("ff8a3d") if i % 2 else Color("ffd25a"), 0.0, 1.0)
	Sfx.play("ember", -4.0, 1.3)
	for o: Enemy in G.director.enemies.duplicate():
		if not o.dead and G.dist(o.position, position) < 8.0 + o.radius and G.dir_to(position, o.position).angle_to(d) < 0.6:
			o.damage(26.0 * might(), "", {"burn": true})
