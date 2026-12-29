class_name Forms
extends Grimoire
## Alternate ways to cast. Each takes the same arguments as the spell it replaces.


func _f_scatter(m: float, _q: float, aim: Vector3, _lv: int) -> void:
	for i in 7:
		var d := aim.rotated(Vector3.UP, (i - 3) * 0.15)
		shoot(me() + Vector3(0, 1.2, 0) + d * 0.7, d, 25.0, 6.5 * m, "ember", {"life": 0.36, "size": 1.0})


func _f_lance(m: float, _q: float, aim: Vector3, _lv: int) -> void:
	shoot(me() + Vector3(0, 1.2, 0) + aim, aim, 30.0, 44.0 * m, "ember", {"life": 1.1, "pierce": 20, "size": 2.8, "r": 1.0})
	G.fx.add_shake(0.2)


func _f_comet(m: float, _q: float, aim: Vector3, _lv: int) -> void:
	shoot(me() + Vector3(0, 1.2, 0) + aim, aim, 15.0, 58.0 * m, "frost", {"life": 1.3, "size": 2.6, "r": 0.9, "kind": Fx.SHARD, "boom": 4.6, "opts": {"stun": 0.5}})


func _f_crown(m: float, _q: float, aim: Vector3, _lv: int) -> void:
	for i in 18:
		var d := aim.rotated(Vector3.UP, i * TAU / 18.0)
		shoot(me() + Vector3(0, 1.1, 0) + d * 0.6, d, 21.0, 13.0 * m, "frost", {"life": 0.5, "size": 0.8, "kind": Fx.SHARD, "pierce": 1})


func _f_twins(m: float, _q: float, aim: Vector3, _lv: int) -> void:
	for s in [-1.0, 1.0]:
		var z := _zone("gale", me() + aim.rotated(Vector3.UP, s * 0.7) * 5.0, 4.0, 3.6, 3.8 * m)
		z.follow = "foe"


func _f_eye(m: float, _q: float, _aim_d: Vector3, _lv: int) -> void:
	_zone("gale", me(), 5.4, 5.0, 4.4 * m).follow = "me"


func _f_ring(m: float, _q: float, _aim_d: Vector3, _lv: int) -> void:
	var c := me()
	for k in 2:
		later(k * 0.14, func(): _spike_ring(c, 2.4 + k * 2.4, 10 + k * 6, 26.0 * m, "stone", {"stun": 0.9, "push": 7.0, "once": "ring%d" % G.main.cast_no}))
	G.fx.add_shake(0.4)


func _f_fault(m: float, _q: float, aim: Vector3, _lv: int) -> void:
	var hit := []
	for i in 6:
		var e := nearest(me(), 17.0, hit)
		if e == null:
			break
		hit.append(e)
		var ref: WeakRef = weakref(e)
		later(i * 0.07, func():
			var o: Enemy = ref.get_ref()
			if o and not o.dead:
				var p := o.position
				for k in 3:
					_spike(p + Vector3(0.7, 0, 0).rotated(Vector3.UP, k * 2.1), aim)
				area(p, 1.2, 30.0 * m, "stone", {"stun": 1.0}))
	if hit.is_empty():
		_c_stone(m, _q, aim, 1)


func _f_great(m: float, _q: float, aim: Vector3, _lv: int) -> void:
	# Each bite leaves it free to come round again, so it hunts one big target as happily as a crowd.
	for i in 4:
		later(i * 0.4, func(): shoot(me() + Vector3(0, 1.8, 0), aim.rotated(Vector3.UP, i * 1.3), 15.0, 34.0 * m, "serpent", {"life": 3.0, "homing": 8.0, "pierce": 3, "size": 2.7, "r": 0.9}))


func _f_brood(m: float, _q: float, aim: Vector3, _lv: int) -> void:
	for i in 12:
		shoot(me() + Vector3(0, 1.3, 0), aim.rotated(Vector3.UP, i * TAU / 12.0), 11.0 + randf() * 5.0, 7.0 * m, "serpent", {"life": 3.6, "homing": 6.0, "size": 0.7})


func _f_march(m: float, q: float, aim: Vector3, lv: int) -> void:
	_c_ward(m, q, aim, lv)
	zones[-1].follow = "me"
	_resize(zones[-1], 2.7)


func _f_fort(m: float, q: float, aim: Vector3, lv: int) -> void:
	_c_ward(m, q, aim, lv)
	zones[-1].dur += 3.0
	_resize(zones[-1], 7.0)


func _resize(z: Zone, r: float) -> void:
	z.r = r
	if z.tele:
		z.tele.scale = Vector3(r * 2.0, 1, r * 2.0)


func _f_skybolt(m: float, _q: float, _aim_d: Vector3, _lv: int) -> void:
	var c := crowd(18.0, 4.0)
	G.fx.tele_free(G.fx.tele(0, c, Vector3.FORWARD, Vector2.ONE * 6.0, Color("ffe95c")))
	later(0.25, func():
		var p := Vector3(c.x, G.world.ground(c.x, c.z), c.z)
		for i in 3:
			G.fx.beam(p + Vector3(randf_range(-2, 2), 17, -3), p, Color("fff3a0"), 1.5, 0.35, 0.6)
		G.fx.explosion(p, Color("ffe95c"), 4.2)
		G.fx.add_shake(0.6)
		Sfx.play("boom", -4.0, 1.5)
		area(p, 3.4, 82.0 * m, "storm", {"stun": 0.8, "poise": 12.0}))


func _f_field(m: float, _q: float, _aim_d: Vector3, _lv: int) -> void:
	for i in 10:
		later(i * 0.5, func():
			var pl := G.player
			if not pl.alive:
				return
			G.fx.ring(pl.position + Vector3(0, 0.8, 0), Color("ffe95c"), 1.0, 5.5, 0.3)
			for e: Enemy in G.director.enemies.duplicate():
				if not e.dead and not e.hidden and G.dist(e.position, pl.position) < 5.5 + e.radius:
					G.fx.beam(pl.position + Vector3(0, 1.4, 0), e.position + Vector3(0, 1, 0), Color("ffe95c"), 0.4, 0.2, 0.5)
					e.damage(12.0 * m, "storm", {}))


func _f_spring(_m: float, q: float, _aim_d: Vector3, lv: int) -> void:
	var pl := G.player
	pl.regen_t = 9.0
	pl.regen_rate = P.max_hp() * (0.055 + 0.025 * q) * (1.25 if lv >= 2 else 1.0)
	if lv >= 4:
		pl.shield = 1
	G.fx.ring(pl.position + Vector3(0, 0.6, 0), Color("9dfcc0"), 0.5, 4.0, 0.7)


func _f_bloom(m: float, q: float, _aim_d: Vector3, _lv: int) -> void:
	var pl := G.player
	pl.heal(P.max_hp() * (0.12 + 0.08 * q))
	G.fx.explosion(pl.position, Color("ff4f7a"), 6.5)
	G.fx.add_shake(0.4)
	area(pl.position, 6.5, 66.0 * m, "mend", {"push": 8.0, "stun": 0.4})


func _f_shower(m: float, _q: float, _aim_d: Vector3, _lv: int) -> void:
	var c := crowd(20.0, 6.0)
	for i in 9:
		var p := c + Vector3(randf_range(-5.5, 5.5), 0, randf_range(-5.5, 5.5)) * (0.0 if i == 0 else 1.0)
		later(i * 0.16, func(): _meteor(p, 2.7, 26.0 * m, 0.6, false))


func _f_moon(m: float, _q: float, _aim_d: Vector3, _lv: int) -> void:
	_meteor(crowd(20.0, 7.0), 8.0, 175.0 * m, 1.9, true)


func _f_pockets(m: float, _q: float, aim: Vector3, _lv: int) -> void:
	for i in 3:
		_zone("void", me() + aim.rotated(Vector3.UP, (i - 1) * 0.75) * 7.0, 4.2, 2.2, 42.0 * m)


func _f_hunter(m: float, _q: float, aim: Vector3, _lv: int) -> void:
	_zone("void", me() + aim * 3.0, 5.0, 5.0, 70.0 * m).follow = "foe"


func _f_morning(m: float, _q: float, _aim_d: Vector3, lv: int) -> void:
	var c := crowd(20.0, 6.0)
	var mark := G.fx.tele(4, c, Vector3.FORWARD, Vector2.ONE * 13.0, Color("fff0b0"))
	later(0.9, func():
		G.fx.tele_free(mark)
		var p := Vector3(c.x, G.world.ground(c.x, c.z), c.z)
		G.fx.beam(p + Vector3(6, 20, -4), p, Color("fff6d0"), 3.0, 0.4)
		G.fx.explosion(p, Color("ffe9a0"), 7.0)
		G.fx.add_shake(1.0)
		G.main.hitstop(0.1)
		Sfx.play("boom", 0.0, 1.2)
		area(p, 6.5, 250.0 * m, "star", {"push": 10.0, "stun": 1.2 if lv >= 3 else 0.6})
		_eclipse(p, m))


func _f_drizzle(m: float, _q: float, _aim_d: Vector3, _lv: int) -> void:
	for i in 40:
		later(i * 0.25, func():
			var e: Enemy = null
			var near := G.director.enemies.filter(func(o): return not o.dead and not o.hidden and G.dist(o.position, G.player.position) < 18.0)
			if near.size() > 0:
				e = near.pick_random()
			var p := e.position if e else G.player.position + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))
			G.fx.beam(p + Vector3(2, 12, -2), p + Vector3(0, 0.4, 0), Color("fff0b0"), 0.45, 0.25)
			G.fx.impact(p + Vector3(0, 0.5, 0), Color("ffe9a0"), 0.8)
			area(p, 1.5, 17.0 * m, "star", {}))
