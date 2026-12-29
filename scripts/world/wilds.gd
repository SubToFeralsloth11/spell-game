class_name Wilds
extends Director
## Everything that keeps two hours from playing the same: style, omens, arcana at work, new events, rivals, Rift rooms.

const NO_REPEAT := ["blink", "haste", "grapple", "leap", "recall", "flight", "mirror", "guardian", "ward", "time", "mend", "dragon", "blades"]

var omen_t := 0.0              # left of this omen, or until the next one
var _recent: Array = []        # last few spells, for style
var _peak := 0
var _fight_kills := 0
var _was_fighting := false
var _moon_t := 0.0
var _winter_t := 0.0
var _stone_t := 0.0
var _sky_t := 0.0
var _count := 0                # paid casts, for Encore
var _last := {}                # last attacking spell cast, for The Last Word


func reset() -> void:
	super.reset()
	style = 0.0
	_fight_kills = 0
	_peak = 0
	_was_fighting = false
	_last = {}


func update(dt: float) -> void:
	super.update(dt)
	_update_style(dt)
	_update_omen(dt)
	_update_arcana(dt)
	if boss == null and not rift_on:
		G.world.storm = move_toward(G.world.storm, 0.7 if omen == "bloodmoon" else 0.0, dt)


# ---------------------------------------------------------------- style
func style_rank() -> int:
	return mini(int(style / 18.0), 5)


func style_mult() -> float:
	return 1.0 + style_rank() * (0.08 if P.has_arcana("crowd") else 0.04)


func add_style(n: float) -> void:
	if not in_combat() or P.level < 2:
		return
	var was := style_rank()
	style = minf(style + n * (1.6 if P.has_arcana("crowd") else 1.0), 104.0)
	var now := style_rank()
	_peak = maxi(_peak, now)
	if now > was and now >= 3:
		Sfx.play("res%d" % (now + 1), -4.0, 1.0, 0.0)


func _update_style(dt: float) -> void:
	if in_combat():
		_was_fighting = true
		style = maxf(style - dt * 3.5, 0.0)
		return
	if _was_fighting:
		_was_fighting = false
		if _fight_kills >= 3 and _peak >= 3 and G.player.alive:
			P.progress("rank", 1)
			var k := _peak - 2
			G.hud.toast("%s-rank fight. +%d gold, +%d essence" % [Lore.RANKS[_peak], P.add_gold((6 + P.level * 2) * k), P.add_essence((3 + P.level) * k)], Lore.RANK_COL[_peak])
			Sfx.play("chest", -6.0, 1.3)
		_fight_kills = 0
		_peak = 0
		_recent.clear()
	style = maxf(style - dt * 40.0, 0.0)


# ---------------------------------------------------------------- hooks
func on_cast(id: String, q: float, dir2: Vector2) -> void:
	var seen := _recent.count(id)
	add_style(3.0 if id == "ember" else [16.0, 5.0, 1.0][mini(seen, 2)])
	_recent.append(id)
	if _recent.size() > 5:
		_recent.pop_front()
	_count += 1
	if not id in NO_REPEAT:
		_last = {"id": id, "q": q, "d": dir2}
		if P.has_arcana("twin") and randf() < 1.0 / 6.0 or omen == "echoes" and not rift_on and randf() < 0.25 or P.run_n("third") > 0 and _count % 3 == 0:
			G.spells.later(0.3, func(): G.spells.cast(id, q, dir2, false, true, 0.8))
	if in_combat() and (P.has_arcana("wild") and randf() < 0.2 or omen == "wildtide" and not rift_on and randf() < 0.25):
		var other: String = DB.SPELL_ORDER.filter(func(s): return not s in NO_REPEAT and not s in DB.GRAND and s != id).pick_random()
		G.spells.later(0.35, func():
			G.fx.number(G.player.position + Vector3(0, 3.2, 0), DB.SPELLS[other].name + "!", DB.SPELLS[other].color, 1.2)
			G.spells.cast(other, 0.7, dir2, false, true, 0.55))
	if P.run_n("sparks") > 0:
		_sparks(G.player.position, 3 * P.run_n("sparks"), 9.0)


func _sparks(from: Vector3, n: int, dmg: float) -> void:
	if G.spells.shots.size() > 90:
		return
	for i in n:
		var d := Vector3(1, 0, 0).rotated(Vector3.UP, randf() * TAU)
		G.spells.shoot(from + Vector3(0, 1.4, 0), d, 13.0, dmg * P.power(), "", {"life": 1.8, "homing": 7.0, "size": 0.6, "col": Color("fff0b0"), "opts": {"quiet": true}})


func on_crit(e: Enemy) -> void:
	if P.has_arcana("shards"):
		_sparks(e.position, 3, 6.0)


func on_dash() -> void:
	if not P.has_arcana("storm_step"):
		return
	var hit := []
	for i in 3:
		var e := G.spells.nearest(G.player.position, 12.0, hit)
		if e == null:
			break
		hit.append(e)
		G.fx.beam(G.player.position + Vector3(0, 1.4, 0), e.position + Vector3(0, 1, 0), Color("ffe95c"), 0.6, 0.25, 0.5)
		e.damage(20.0 * P.power(), "storm", {})


func on_parry() -> void:
	add_style(12.0)
	if P.has_arcana("answer") and not _last.is_empty():
		var l := _last
		G.spells.later(0.12, func(): G.spells.cast(l.id, l.q, l.d, false, true, 0.8))


func on_hurt(src) -> void:
	style = maxf(style - 30.0, 0.0)
	if P.run_n("thorns") > 0:
		G.fx.explosion(G.player.position, Color("d8436b"), 4.5)
		G.spells.area(G.player.position, 4.5, 45.0 * P.run_n("thorns") * P.power(), "", {"push": 9.0})


func _on_kill(e: Enemy) -> void:
	_fight_kills += 1
	add_style(4.0)
	if e.has_meta("nemesis"):
		P.nemesis = {}
	if e.group == "rain" and event.get("k", "") == "downpour":
		event.n += 1
	if P.has_arcana("thirst"):
		G.player.heal(P.max_hp() * 0.06, false)
	if P.has_arcana("thief"):
		for k in G.spells.cds:
			G.spells.cds[k] = maxf(G.spells.cds[k] - 1.0, 0.0)
	var boom := P.run_n("boom") + int(P.has_arcana("popcorn"))
	if boom > 0 and not e.is_boss():
		var pos := e.position
		var d := minf(e.max_hp * 0.35, 60.0 * P.power()) * boom
		G.spells.later(0.12, func():
			G.fx.explosion(pos + Vector3(0, 0.5, 0), Color("ff7a4d"), 3.0)
			G.spells.area(pos, 3.6, d, "", {"raw": true, "push": 4.0}))


func _spawned(e: Enemy) -> void:
	if rift_on or boss:
		return
	match omen:
		"bloodmoon":
			e.dmg *= 1.2
		"giants":
			_grow(e, 1.45, 1.8)
			e.set_meta("xp", 2.0)
		"swarm":
			e.max_hp *= 0.5
			e.hp = e.max_hp


func _grow(e: Enemy, size: float, hp_k: float) -> void:
	e.rig.scale *= size
	e.radius *= size
	e.height *= size
	e.max_hp *= hp_k
	e.hp = e.max_hp


func _loot_k() -> float:
	return 2.0 if omen == "bloodmoon" and not rift_on else 1.0


func _pack_k() -> float:
	return 1.0 if rift_on else {"swarm": 2.0, "giants": 0.7}.get(omen, 1.0)


func on_death() -> void:
	var b: Dictionary = G.player.blame
	if rift_on or boss or b.is_empty():
		return
	var again: bool = P.nemesis.get("name", "") != "" and b.get("nemesis", false)
	if again:
		P.nemesis.kills = int(P.nemesis.kills) + 1
		P.nemesis.level = P.level
	elif P.nemesis.is_empty():
		P.nemesis = {"name": Lore.NEMESIS.pick_random(), "type": b.type, "level": maxi(b.level, P.level), "kills": 1}
	if P.nemesis.get("name", "") != "":
		G.hud.toast("%s has your scent now." % P.nemesis.name, Color("ff6b5e"))


# ---------------------------------------------------------------- omens
func _update_omen(dt: float) -> void:
	if rift_on or boss or P.level < 3 or P.tutorial < 3:
		return
	omen_t -= dt
	if omen_t <= 0.0 and not in_combat():
		if omen != "":
			omen = ""
			omen_t = randf_range(70.0, 120.0)
			G.hud.toast("The omen passes.", Color("b8c0cc"))
		elif not _safe and event.is_empty() and trial_b.is_empty():
			start_omen()
	if omen == "starfall" and not _safe:
		_sky_t -= dt
		if _sky_t <= 0.0:
			_sky_t = 1.5
			var foe := G.spells.nearest(G.player.position, 14.0) if randf() < 0.6 else null
			var p := (foe.position if foe else G.player.position) + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			hazard("circle", p, Vector3.ZERO, Vector2(2.6, 0), 1.2, P.max_hp() * 0.09, null, {"meteor": true, "col": Color("fff0b0")})
			G.spells.later(1.2, func(): G.spells.area(p, 2.8, 38.0 * P.power(), "", {"stun": 0.4}))


func start_omen(id := "") -> void:
	var pool := Lore.OMENS.keys()
	pool.erase(P.get_meta("last_omen", ""))
	omen = id if id != "" else pool.pick_random()
	P.set_meta("last_omen", omen)
	omen_t = 150.0
	G.hud.banner(Lore.OMENS[omen].name, Lore.OMENS[omen].desc, Lore.OMENS[omen].col)
	Sfx.play("warn")


# ---------------------------------------------------------------- arcana at work
func _update_arcana(dt: float) -> void:
	P.arcana_wait = maxf(P.arcana_wait - dt, 0.0)
	var pl := G.player
	if not pl.alive or _safe:
		return
	if P.has_arcana("moons"):
		_moon_t -= dt
		if _moon_t <= 0.0:
			_moon_t = 0.3
			for i in 3:
				G.spells.area(_moon(i), 1.0, 7.0 * P.power(), "ember", {"quiet": true})
	if P.has_arcana("winter") and in_combat():
		_winter_t -= dt
		if _winter_t <= 0.0:
			_winter_t = 1.3
			G.fx.ring(pl.position + Vector3(0, 0.4, 0), Color("8fe9ff"), 1.0, 5.0, 0.5)
			G.spells.area(pl.position, 5.0, 3.0 * P.power(), "frost", {"quiet": true})
	if P.has_arcana("stoneskin") and pl.shield < 1:
		_stone_t += dt
		if _stone_t >= 12.0:
			_stone_t = 0.0
			pl.shield = 1
			G.fx.ring(pl.position + Vector3(0, 1, 0), Color("b0a088"), 0.5, 2.4, 0.5)


func _moon(i: int) -> Vector3:
	return G.player.position + Vector3(2.5, 0.0, 0).rotated(Vector3.UP, G.now * 2.6 + i * TAU / 3.0)


## Runs between begin_orbs and end_orbs, so the moons are drawn with the pickups.
func draw_drops() -> void:
	super.draw_drops()
	if P.has_arcana("moons") and G.player.alive:
		for i in 3:
			var p := _moon(i) + Vector3(0, 1.0, 0)
			G.fx.orb(p, Vector3.ZERO, Color("ff8a3d"), 1.6)
			G.fx.orb(p, Vector3.ZERO, Color("fff0b0"), 0.6)


# ---------------------------------------------------------------- new events
func _more_events() -> Array:
	var out := ["downpour", "ley", "cursed"]
	if P.level >= 4:
		out.append("titan")
	if P.level >= 6:
		out.append("rival")
	if P.deck.size() >= 5:
		out.append("echo")
	if not P.nemesis.is_empty():
		out.append_array(["nemesis", "nemesis", "nemesis"])
	return out


func _more_event(k: String, p: Vector3) -> Dictionary:
	var reg := G.world.region_at(p)
	if reg == 5:
		reg = 4
	match k:
		"downpour":
			var types := types_for(reg).filter(func(t): return DB.ENEMIES[t].spd > 0.0)
			types.sort_custom(func(a, b): return DB.ENEMIES[a].hp < DB.ENEMIES[b].hp)
			return {"t": 45.0, "tick": 0.2, "n": 0, "type": types[0], "text": "It's raining %ss" % DB.ENEMIES[types[0]].name, "col": DB.ENEMIES[types[0]].col, "won": "Umbrella weather", "lost": "The rain stops."}
		"ley":
			return {"t": 60.0, "tick": 2.0, "held": 0.0, "text": "A ley storm. Stand in the ring and hold it", "col": Color("7fe9ff"), "won": "The storm is yours", "lost": "The storm blows itself out.",
				"mark": G.fx.tele(3, p, Vector3.FORWARD, Vector2.ONE * 12.0, Color("7fe9ff"))}
		"cursed":
			var r := Rig.make("chest")
			add_child(r)
			r.position = p
			r.set_tint(Color(1.3, 0.6, 1.5))
			return {"t": 60.0, "node": r, "wave": 0, "relic": 1.0, "text": "A cursed chest. Open it if you dare", "col": Color("c06bff"), "won": "The curse is broken", "lost": "The chest sinks out of sight.", "act": {"text": "Break the curse", "f": _open_cursed}}
		"titan":
			var types := types_for(reg)
			var e := spawn(types.pick_random(), P.level + 1, p)
			e.make_elite("" if P.level >= 8 else "swift")
			_grow(e, 1.55, 1.9)
			e.title = "Titan %s" % e.def.name
			e.awake = true
			e.group = "event"
			Sfx.play("roar", 0.0, 0.7)
			G.fx.add_shake(0.8)
			return {"t": 110.0, "e": e, "tick": 5.0, "relic": 0.6, "text": "A titan walks", "col": Color("ffb43a"), "won": "The titan falls", "lost": "The titan wanders off."}
		"rival":
			var e := spawn("doppel", P.level, p)
			e.def = e.def.duplicate()
			e.def.name = "Vesper"
			e.title = "Vesper, your rival"
			e.elite = true
			e.affix = "swift"
			e.dmg *= 0.75
			e.poise_max = 90.0
			_grow(e, 1.0, 1.0 + 0.15 * mini(P.rival, 10))
			e.awake = true
			e.group = "event"
			G.fx.explosion(p, Color("ff4f6a"), 3.0)
			return {"t": 120.0, "e": e, "relic": 1.0 if P.rival % 3 == 2 else 0.2, "text": "Vesper: " + Lore.RIVAL_LINES[mini(P.rival, Lore.RIVAL_LINES.size() - 1)], "col": Color("ff4f6a"), "won": "Vesper: \"...Next time.\"", "lost": "Vesper yawns and leaves."}
		"nemesis":
			var n: Dictionary = P.nemesis
			var e := spawn(n.type, maxi(int(n.level), P.level) + int(n.kills), p)
			e.make_elite("vampiric" if int(n.kills) % 2 == 1 else "frenzied")
			_grow(e, 1.2, 1.4)
			e.title = "%s the Wizard-Eater" % n.name
			e.set_meta("nemesis", true)
			e.awake = true
			e.group = "event"
			Sfx.play("roar", 0.0, 0.85)
			return {"t": 120.0, "e": e, "relic": 1.0, "text": "%s is back for you" % n.name, "col": Color("ff6b5e"), "won": "%s is finished" % n.name, "lost": "%s slips away. For now." % n.name}
		"echo":
			var kn := P.deck.filter(func(s): return s != "ember")
			kn.shuffle()
			var seq := kn.slice(0, 4 if P.level < 25 else 5)
			var node := Node3D.new()
			add_child(node)
			node.position = p
			_mesh(node, "runestone").scale = Vector3.ONE * 1.5
			return {"t": 60.0, "node": node, "seq": seq, "i": 0, "show": 1.5 + seq.size(), "relic": 0.4, "text": "An echo stone. Remember, then draw", "col": Color("8ff2ff"), "won": "Perfect memory", "lost": "The stone forgets you."}
	return {}


func _open_cursed() -> void:
	event.erase("act")
	event.t = 100.0
	event.text = "Survive the curse"
	event.node.parts["lid"].rotation.x = -1.9
	G.fx.explosion(event.pos, Color("c06bff"), 5.0)
	G.fx.add_shake(0.6)
	Sfx.play("roar", -2.0, 1.2)
	_curse_wave()


func _curse_wave() -> void:
	event.wave += 1
	event.note = "Wave %d of 3" % event.wave
	Sfx.play("spawn")
	for i in 2:
		var a := randf() * TAU
		for e in _pack(event.pos + Vector3(cos(a), 0, sin(a)) * 7.0, mini(region, 4) if region < 6 else region, 2 + int(P.level > 12), "event", 1.0 if i == 0 and event.wave > 1 else 0.0):
			e.awake = true
			G.fx.explosion(e.position, Color("c06bff"), 1.6)


func _group_done(g: String, pos: Vector3) -> void:
	if g != "event":
		super._group_done(g, pos)
	elif event.get("k", "") == "cursed" and event.wave < 3:
		G.spells.later(0.8, func():
			if event.get("k", "") == "cursed":
				_curse_wave())
	elif event.get("k", "") in ["cursed", "titan", "rival", "nemesis"]:
		if event.k == "rival":
			P.rival += 1
			drop("ink", pos, 1)
		_event_win()


func _more_event_update(dt: float) -> void:
	var pp := G.player.position
	var e = event.get("e")
	if e != null and is_instance_valid(e) and not e.dead:
		event.pos = e.position
	match event.k:
		"downpour":
			event.pos = pp
			event.note = "%d of 18" % event.n
			event.tick -= dt
			if event.tick <= 0.0 and enemies.size() < 15:
				event.tick = 0.7
				for i in 2:
					var q := _spot_near(pp, 8.0)
					var s := spawn(event.type, P.level, q)
					s.make_mini()
					s.awake = true
					s.group = "rain"
					s._hop_up(0.0)
					s._y = 9.0
					s.cd = 1.4
			if event.n >= 18:
				_event_win()
		"titan":
			event.tick -= dt
			if event.tick <= 0.0 and is_instance_valid(e) and not e.dead and G.dist(e.position, pp) < 14.0 and e.stun_t <= 0.0:
				event.tick = 6.0
				shockwave(e.position, 9.0, e.dmg * 0.7, e)
				G.fx.add_shake(0.4)
				Sfx.play("boom", -4.0, 0.7)
		"ley":
			G.fx.tele_set(event.mark, 1.0)
			if randf() < 0.6:
				var a := randf() * TAU
				G.fx.p(Fx.STREAK, event.pos + Vector3(cos(a), 0, sin(a)) * 6.0, Vector3(0, 6, 0), 0.25, 0.0, 0.6, Color("7fe9ff"), 0.0, 0.0, 1.0, 5.0)
			if G.dist(pp, event.pos) < 6.0:
				event.held += dt
				G.player.mana = minf(G.player.mana + 25.0 * dt, P.max_mana())
				for k in G.spells.cds:
					G.spells.cds[k] = maxf(G.spells.cds[k] - dt, 0.0)
			event.note = "%d%%" % int(event.held / 0.16)
			event.tick -= dt
			if event.tick <= 0.0 and enemies.size() < 12:
				event.tick = 6.0
				var a := randf() * TAU
				for o in _pack(event.pos + Vector3(cos(a), 0, sin(a)) * 11.0, mini(region, 4) if region < 6 else region, 2 + mini(P.level / 10, 3), "ley"):
					o.awake = true
			if event.held >= 16.0:
				G.fx.explosion(event.pos, Color("7fe9ff"), 9.0)
				G.spells.area(event.pos, 13.0, 90.0 * P.power(), "", {"push": 10.0})
				_event_win()
		"echo":
			event.show = maxf(event.show - dt, 0.0)
			event.note = "Remember" if event.show > 0.0 else "Draw them in order"


## Echo stones listen to the same casts that close tears.
func tear_cast(id: String) -> bool:
	if event.get("k", "") != "echo":
		return super.tear_cast(id)
	if event.show > 0.0 or id == "ember" or G.dist(G.player.position, event.pos) > 25.0:
		return false
	if event.seq[event.i] != id:
		event.i = 0
		event.show = 1.0 + event.seq.size() * 0.7
		Sfx.play("fizzle")
		G.hud.toast("That wasn't it. Look again.", Color("b8c0cc"))
		return false
	event.i += 1
	G.fx.beam(G.player.position + Vector3(0, 1.5, 0), event.pos + Vector3(0, 1.5, 0), DB.SPELLS[id].color, 0.7, 0.3)
	Sfx.play("res%d" % event.i, 0.0, 1.0, 0.0)
	if event.i >= event.seq.size():
		_event_win()
	return true


# ---------------------------------------------------------------- Rift rooms
func _room_start(c: Vector3, lim: float) -> void:
	match room.k:
		"altar":
			P.run["toll"] = P.run_n("toll") + 1
			G.player.hp = minf(G.player.hp, P.max_hp())
			G.fx.explosion(G.player.position, Color("c06bff"), 5.0)
			Sfx.play("void")
		"spring":
			G.player.heal(P.max_hp() * 0.6)
			G.fx.ring(G.player.position + Vector3(0, 0.6, 0), Color("8df59a"), 0.5, 6.0, 0.8)
			Sfx.play("mend")
		"vault":
			for i in 10:
				drop("gold", G.player.position, 8 + P.level * 2 + floor_n * 2)
				drop("essence", G.player.position, 3 + P.level / 2 + floor_n)
			if randf() < 0.3:
				drop("ink", G.player.position, 1)
			var id := P.roll_relic()
			if id != "" and randf() < 0.3:
				P.give_relic(id)
				G.hud.toast("Found %s" % DB.RELICS[id].name, DB.RELICS[id].col)
			Sfx.play("chest")
		"hunt":
			room.t = 25.0
			for i in 6:
				var a := i * TAU / 6.0
				var e := spawn("imp", maxi(P.level, 3), c + Vector3(cos(a), 0, sin(a)) * lim * 0.6)
				e.awake = true
				e.group = "rift"
		"hold":
			room.t = 28.0


func _room_update(dt: float, c: Vector3, lim: float) -> void:
	if room.get("t", 0.0) <= 0.0 or floor_clear:
		return
	room.t -= dt
	if room.k == "hunt":
		if enemies.size() <= 2:
			room.t = 0.0
		if room.t <= 0.0:
			if enemies.size() > 2:
				bless = 0
				G.hud.toast("Too slow. No blessing this time.", Color("b8c0cc"))
			clear_enemies()
			floor_wait = 0.0
	elif room.k == "hold":
		floor_wait = 0.2
		room.tick -= dt
		if room.tick <= 0.0 and enemies.size() < 10 and room.t > 3.0:
			room.tick = 2.4
			for i in 2:
				var a := randf() * TAU
				var e := spawn(room.types.pick_random(), rift_level(), c + Vector3(cos(a), 0, sin(a)) * lim * 0.85)
				e.awake = true
				e.group = "rift"
				G.fx.explosion(e.position, Color("ff5d8f"), 1.6)
		if room.t <= 0.0:
			G.fx.explosion(G.player.position, Color("ffd34d"), 12.0)
			for e: Enemy in enemies.duplicate():
				if not e.dead:
					e.locks.clear()
					e.shell = 0.0
					e.damage(e.max_hp * 20.0, "parry", {"raw": true})
			clear_enemies()
