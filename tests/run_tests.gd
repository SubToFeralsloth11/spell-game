extends SceneTree
## Headless checks for the parts players feel most: reading sigils, combat rules, saves, trials, bosses, long play.

var fails := 0
var checks := 0
var G
var P


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL: ", what)


func _initialize() -> void:
	_run.call_deferred()


func wobble(id: String, noise: float, rot: float, squash: Vector2, r: RandomNumberGenerator, rev := false, shift := 0.0) -> PackedVector2Array:
	var pts := Recognizer.resample(Recognizer.shape(id), 40)
	if shift > 0.0:
		pts = Recognizer.resample(Recognizer._shift(Recognizer.shape(id), shift), 40)
	if rev:
		pts.reverse()
	var out := PackedVector2Array()
	var o := Vector2.ZERO
	for p in pts:
		o = o * 0.7 + Vector2(r.randfn(), r.randfn()) * noise * 0.5
		out.append((p * squash + o).rotated(rot) * 110.0 + Vector2(700, 300))
	return out


func sigils() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var all: Array = DB.SPELL_ORDER
	var total := 0
	var right := 0
	var bad := {}
	for id in all:
		if id == "ember":
			continue
		var clean := Recognizer.read(wobble(id, 0.0, 0.0, Vector2.ONE, r), all)
		ok(clean.get("id", "") == id and clean.q > 0.9, "clean %s reads as itself (got %s)" % [id, clean.get("id", "none")])
		for i in 40:
			var sh := r.randf() if id in Recognizer.CLOSED else 0.0
			var g := Recognizer.read(wobble(id, 0.10, r.randf_range(-0.2, 0.2), Vector2(r.randf_range(0.7, 1.2), r.randf_range(0.7, 1.2)), r, r.randf() < 0.5, sh), all)
			total += 1
			if g.get("id", "") == id:
				right += 1
			else:
				var k := "%s->%s" % [id, g.get("id", "none")]
				bad[k] = bad.get(k, 0) + 1
	print("sloppy sigils read right: %d / %d  %s" % [right, total, bad])
	ok(right / float(total) > 0.95, "over 95%% of sloppy sigils are read right")
	for i in 20:
		var a := r.randf() * TAU
		var l := PackedVector2Array()
		for k in 12:
			l.append(Vector2(600, 300) + Vector2.from_angle(a) * k * 14 + Vector2(r.randfn(), r.randfn()) * 2)
		var g := Recognizer.read(l, all)
		ok(g.get("id", "") == "ember" and g.dir.dot(Vector2.from_angle(a)) > 0.95, "a swipe is Ember in its own direction")
	ok(Recognizer.read(PackedVector2Array([Vector2(5, 5), Vector2(9, 9)]), all).is_empty(), "a twitch casts nothing")
	ok(Recognizer.read(PackedVector2Array(), all).is_empty(), "an empty stroke casts nothing")
	ok(Recognizer.read(wobble("star", 0.0, 0.0, Vector2.ONE, r), ["ember"]).is_empty(), "unknown spells can't be cast")
	var t0 := Time.get_ticks_usec()
	for i in 20:
		Recognizer.read(wobble("star", 0.1, 0, Vector2.ONE, r), all)
	print("read time ms: ", (Time.get_ticks_usec() - t0) / 20000.0)


func step(n: int, dt := 0.033) -> void:
	for i in n:
		if P.tutorial >= 3: P.pending_levels = 0   # a level-up menu would pause the check
		G.main._process(dt)


func calm_menus() -> void:
	if G.main.state in ["menu"]:
		P.pending_levels = 0
		G.hud.resume()


func lap(what: String) -> void:
	print("[%5.1f s] %s" % [Time.get_ticks_msec() / 1000.0, what])


func _run() -> void:
	G = root.get_node("G")
	P = root.get_node("P")
	G.test_mode = true
	sigils()
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 60:
		await process_frame
		if main.state == "title":
			break
	ok(main.state == "title", "game reaches the title screen")
	main.set_process(false)
	main.start(true)
	ok(main.state == "play", "new game starts")
	step(30)
	# tutorial
	G.player.move = Vector2(1, 0)
	step(40)
	G.player.move = Vector2.ZERO
	ok(P.tutorial == 1, "walking finishes lesson one (at %d)" % P.tutorial)
	for i in 3:
		main.cast_sigil({"id": "ember", "q": 1.0, "dir": Vector2(0, -1), "ideal": PackedVector2Array()})
		step(8)
	ok(P.tutorial == 2, "three swipes finish lesson two")
	step(20)
	ok(G.director.enemies.size() > 0, "a practice slime appears")
	G.player.inv = 0.0
	G.player.try_parry()
	var hp0: float = G.player.hp
	ok(G.player.hurt(10.0, G.director.enemies[0]) == "parry" and G.player.hp >= hp0, "a timed tap parries")
	step(12)
	ok(P.tutorial == 3 and P.contracts.size() == 3, "tutorial ends with three contracts")
	G.player.inv = 0.0
	G.player.parry_t = 0.0
	G.director._safe = false
	ok(G.player.hurt(10.0) == "hit" and G.player.hp < hp0, "an untimed hit lands")
	# every spell, every level, on a crowd
	for id in DB.SPELL_ORDER:
		P.learn(id, 1)
	ok(P.deck.size() == DB.DECK, "the hand holds only so many sigils")
	ok(not P.ready_spell("blacksun"), "a full hand turns a new sigil away")
	P.rest_spell("nova")
	ok(P.ready_spell("blacksun") and "blacksun" in P.deck and not "nova" in P.deck, "a sigil can be swapped into the hand")
	for q in G.world.pois: P.camps[q.id] = 9e12
	main.warp(Vector3(-40, 0, 60))
	for lv in [1, 5]:
		for id in DB.SPELL_ORDER:
			G.director.clear_enemies()
			G.spells.clear()
			G.director.spawn_cd = 999.0
			P.pending_levels = 0
			calm_menus()
			P.spells[id].lv = lv
			for i in 5:
				var e = G.director.spawn("golem", 1, G.player.position + Vector3(i * 1.5 - 3, 0, -5))
				e.stun_t = 99.0
			G.player.mana = 999.0
			G.player.hp = 60.0
			G.spells.cds.clear()
			G.player.face = Vector3(0, 0, -1)
			main.cast_sigil({"id": id, "q": 0.9, "dir": Vector2(0, -1), "ideal": PackedVector2Array()})
			step(110)
			calm_menus()
			var dealt := 0.0
			for e in G.director.enemies: dealt += e.max_hp - e.hp
			if G.director.enemies.size() < 5: dealt += 1.0
			if id in ["mend", "time", "haste", "mirror", "recall", "flight"] or (id == "ward" and lv == 1):
				ok(id != "mend" or G.player.hp > 70.0, "mend heals")
			else:
				ok(dealt > 0.0, "%s level %d deals damage" % [id, lv])
	lap("reactions")
	# reactions
	for pair in [["frost", "stone", "shatter"], ["frost", "ember", "steam"], ["ember", "storm", "overload"], ["frost", "storm", "conduct"], ["venom", "ember", "combust"], ["venom", "storm", "plasma"], ["frost", "venom", "toxic"]]:
		G.director.clear_enemies()
		P.reactions.erase(pair[2])
		var e = G.director.spawn("golem", 5, G.player.position + Vector3(0, 0, -5))
		for k in (4 if pair[2] == "shatter" else 1):
			e.damage(1.0, pair[0])
		e.damage(5.0, pair[1])
		ok(pair[2] in P.reactions, "%s then %s makes %s" % pair)
	# seals
	G.director.clear_enemies()
	var se = G.director.spawn("boar", 3, G.player.position + Vector3(0, 0, -5))
	se.make_elite("sealed")
	ok(se.locks.size() > 0, "sealed elite carries sigils")
	while se.locks.size() > 0:
		ok(G.director.try_unlock(se.locks[0]), "drawing the shown sigil chips the seal")
	# all monsters behave for a while without errors
	for id in DB.ENEMIES:
		G.director.clear_enemies()
		G.spells.clear()
		main.warp(Vector3(-40, 0, 60))
		var e = G.director.spawn(id, 3, G.player.position + Vector3(6, 0, -7))
		e.awake = true
		var moved := false
		var p0: Vector3 = e.position
		for k in 16:
			G.player.hp = P.max_hp()
			if k == 8 and not moved and is_instance_valid(e):
				# marksmen hold their ground at range, so crowd them
				e.position = G.player.position + Vector3(2, 0, -2)
				p0 = e.position
			step(30)
			calm_menus()
			if is_instance_valid(e) and e.position.distance_to(p0) > 0.4:
				moved = true
		ok(moved or DB.ENEMIES[id].spd < 1.5, "%s moves" % id)
	mechanics()
	lap("events")
	# events
	for k in ["starfall", "imp", "race", "ambush", "merchant", "tear"]:
		G.director.reset()
		main.warp(Vector3(-40, 0, 60))
		G.director._start_event(k)
		ok(G.director.event.get("k", "") == k, "%s event starts" % k)
		for i in 10:
			G.player.hp = P.max_hp()
			step(20)
			calm_menus()
		if k == "tear" and not G.director.event.is_empty():
			var n0: int = P.stats.events
			while not G.director.event.is_empty() and G.director.event.seal.size() > 0:
				G.director.tear_cast(G.director.event.seal[0])
			ok(P.stats.events == n0 + 1, "closing the tear wins the event")
			calm_menus()
	G.director.reset()
	lap("bosses: fight")
	# bosses: fight each one to the end
	for b in DB.BOSSES:
		G.director.reset()
		G.spells.clear()
		calm_menus()
		main.state = "play"
		main.cross(DB.world_of(DB.BOSSES[b].region))
		var q: Dictionary = G.world.poi("arena") if b == "unspoken" else G.world.poi("boss", b)
		main.warp(Vector3(q.x, 0, q.z + 9))
		G.director.start_boss(b, q)
		var seals := 0
		var guard := 0
		while G.director.boss and guard < 600:
			guard += 1
			G.player.hp = P.max_hp()
			G.player.alive = true
			step(12)
			if main.state == "menu": calm_menus()
			var bs = G.director.boss
			if bs and is_instance_valid(bs):
				if bs.locks.size() > 0:
					seals += 1
					while G.director.boss and bs.locks.size() > 0:
						G.director.try_unlock(bs.locks[0])
				elif not bs.hidden:
					bs.damage(bs.max_hp * 0.012, "ember", {"quiet": true})
		ok(G.director.boss == null and b in P.bosses, "%s can be beaten (%d seals, %d steps)" % [b, seals, guard])
		ok(seals >= 2, "%s seals itself between phases" % b)
	ok(P.relics.size() >= 6, "bosses give relics")
	lap("worlds()")
	worlds()
	lap("Rift")
	# Rift
	G.director.enter_rift()
	step(60)
	calm_menus()
	G.director.next_floor("horde")
	for i in 80:
		G.player.hp = P.max_hp()
		step(10)
		calm_menus()
		for e in G.director.enemies.duplicate():
			e.locks.clear()
			e.damage(99999.0, "ember")
		if G.director.floor_clear: break
	ok(G.director.floor_clear and P.stats.rift_best >= 1, "a Rift floor can be cleared")
	G.director.leave_rift()
	lap("trials")
	# trials, played by a perfect hand
	for id in DB.TRIALS:
		P.spells.erase(id)
		main.state = "play"
		G.hud.trial(id)
		var tr = G.hud.trial_ui
		G.hud.menus.close_all()
		ok(tr.size.x > 100.0 and tr.size.y > 100.0, "trial fills the screen")
		tr.begin()
		var guard := 0
		while tr.phase != "end" and guard < 9000:
			guard += 1
			if tr.phase == "run":
				var s: Dictionary = tr.stages[tr.si]
				match s.k:
					"trace":
						_draw_on(tr, id)
					"follow":
						var w: Vector2 = tr._at(tr._eased(s))
						if not tr.down: tr.press(w)
						tr.drag(w)
					"pulse":
						for n in tr.nodes:
							if n.st == 0 and tr.clock >= n.t - 0.01:
								tr.press(n.p)
					"guard":
						_shield(tr, 0.0, 0.0)
			tr.update(0.016)
		ok(tr.passed and P.spells.has(id), "trial %s can be passed (stars %d)" % [id, tr.stars])
		G.hud.end_trial()
	# the shield trials: beatable by an ordinary hand, not by doing nothing
	for id in ["ward", "time"]:
		var wins := 0
		for i in 30:
			wins += int(_shield_run(id, 0.22, 0.2))
		var slow := 0
		for i in 30:
			slow += int(_shield_run(id, 0.4, 0.3))
		print("shield trial %s: ordinary hand passes %d / 30, slow hand %d / 30" % [id, wins, slow])
		ok(wins >= 15, "an ordinary hand usually passes %s" % id)
		ok(not _shield_run(id, 99.0, 0.0), "%s can't be passed by waiting" % id)
	lap("save codes")
	# save codes
	var before := JSON.stringify(P.to_dict())
	var code: String = P.to_code()
	print("save code length ", code.length())
	P.reset()
	ok(P.read_code("").is_empty() and P.read_code("hello").is_empty() and P.read_code("SW1.x.y").is_empty(), "junk is not a save code")
	ok(P.read_code(code.left(code.length() - 3)).is_empty(), "a cut-off code is refused")
	P.use_save(P.read_code(" " + code.insert(40, "\n") + "\n"))
	var after := JSON.stringify(P.to_dict())
	for k in JSON.parse_string(before):
		if JSON.parse_string(before)[k] != JSON.parse_string(after)[k]: print("DIFF ", k, " ", JSON.parse_string(before)[k], " -> ", JSON.parse_string(after)[k])
	ok(JSON.parse_string(after) == JSON.parse_string(before), "a save code brings everything back")
	# menus build
	for m in ["spells", "satchel", "contracts", "map", "settings", "smith", "gate", "level", "brewer", "tamer", "scribe", "outfitter", "worlds"]:
		main.state = "play"
		G.hud.open(m)
		await process_frame
		G.hud.resume()
	P.gold = 100000
	G.hud.menus.smith()
	var pw: float = P.power()
	P.staves["emberwood"] = 1
	P.staff = "emberwood"
	P.staves["emberwood"] = 5
	G.player.hold_staff()
	ok(P.power() > pw, "upgrading a staff raises damage")
	var mh: float = P.max_hp()
	P.gear.robe += 1
	ok(P.max_hp() > mh, "upgrading the robe raises health")
	# save round trip
	P.gold = 777
	var d = JSON.parse_string(JSON.stringify(P.to_dict()))
	P.reset()
	ok(P.gold == 0, "reset clears gold")
	P.from_dict(d)
	ok(P.gold == 777 and P.spells.size() == DB.SPELL_ORDER.size() and P.staff == "emberwood" and P.staff_lv() == 5 and P.bosses.size() == DB.BOSSES.size(), "a save comes back whole")
	# a save from before the gate opened: sixteen spells, no hand, no worlds
	var old: Dictionary = JSON.parse_string(JSON.stringify(P.to_dict()))
	for k in ["world", "deck", "maps", "beacons", "duets", "pets", "pet", "nests", "inks", "inked", "potions", "belt", "herbs", "outfits", "outfit"]:
		old.erase(k)
	for id in DB.SPELL_ORDER.slice(16):
		old.spells.erase(id)
	old.stats.erase("dodges")
	P.reset()
	P.from_dict(old)
	ok(P.deck.size() == 16 and "nova" in P.deck and P.world == 0 and P.outfit == "apprentice" and P.stats.dodges == 0, "an old save loads with every spell in hand")
	ok(P.objective().text.contains("Blink"), "an old save is pointed at the new spells")
	# death and getting up
	main.state = "play"
	G.director.reset()
	main.warp(Vector3(-40, 0, 60))
	G.director._safe = false
	G.player.inv = 0.0
	G.player.shield = 0
	G.player.candle_used = true
	G.player.hurt(99999.0)
	ok(main.state == "dead", "a killing blow kills")
	main.respawn()
	ok(G.player.alive and G.player.hp == P.max_hp(), "you get back up at full health")
	lap("ten minutes")
	# ten minutes of wandering, no leaks
	P.camps.clear()
	var r := RandomNumberGenerator.new()
	r.seed = 4
	G.director.reset()
	for i in 900:
		if i % 25 == 0:
			G.player.move = Vector2.from_angle(r.randf() * TAU)
		G.player.hp = P.max_hp()
		G.player.mana = P.max_mana()
		if i % 6 == 0:
			main.cast_sigil({"id": DB.SPELL_ORDER[r.randi() % 32], "q": r.randf(), "dir": Vector2.from_angle(r.randf() * TAU), "ideal": PackedVector2Array()})
		step(10, 0.05)
		if main.state == "menu": calm_menus()
	ok(G.director.enemies.size() < 40, "monster count stays sane (%d)" % G.director.enemies.size())
	ok(G.spells.zones.size() < 40 and G.spells.shots.size() < 200, "spell effects get cleaned up")
	ok(G.world.walkable(G.player.position.x, G.player.position.z), "the player never ends up in the sea")
	print("%d checks, %d failed" % [checks, fails])
	print("ALL PASS" if fails == 0 else "TESTS FAILED")
	quit(0 if fails == 0 else 1)


func quiet_field() -> void:
	G.director.reset()
	G.spells.clear()
	calm_menus()
	G.main.state = "play"
	G.main.warp(Vector3(-40, 0, 60))
	G.player.refill()
	G.player.inv = 0.0
	G.player.surge = 0.0
	G.player.surge_t = 0.0
	G.spells.cds.clear()
	G.director.spawn_cd = 999.0
	G.director.event_cd = 999.0


func cast(id: String) -> void:
	G.player.mana = 999.0
	G.main.cast_sigil({"id": id, "q": 0.9, "dir": Vector2(0, -1), "ideal": PackedVector2Array()})


func mechanics() -> void:
	# the summoned golem stands on the ground, in plain sight, and fights
	quiet_field()
	var e = G.director.spawn("golem", 20, G.player.position + Vector3(0, 0, -7))
	e.awake = true
	cast("guardian")
	step(45)
	var g = G.spells.zones.filter(func(z): return z.kind == "guardian")
	ok(g.size() > 0, "the golem is there")
	if g.size() > 0:
		var top: float = g[0].node.position.y - G.world.ground(g[0].pos.x, g[0].pos.z)
		ok(absf(top) < 0.05 and g[0].node.visible, "the golem stands on the ground (%.2f off)" % top)
		var before: float = e.hp
		for i in 20:
			G.player.hp = P.max_hp()
			step(12)
		ok(e.dead or e.hp < before, "the golem hurts monsters")
		ok(e.dead or e.lured, "monsters near the golem go for it, not you")
	quiet_field()
	P.spells.guardian.lv = 5
	cast("guardian")
	step(150)
	g = G.spells.zones.filter(func(z): return z.kind == "guardian")
	ok(g.size() == 2 and G.dist(g[0].pos, g[1].pos) > 3.0 and G.dist(g[0].pos, G.player.position) > 1.5, "two golems stand apart, and not on top of you")
	# movement spells
	quiet_field()
	var p0: Vector3 = G.player.position
	G.player.face = Vector3(1, 0, 0)
	G.player.move = Vector2(1, 0)
	cast("blink")
	ok(G.player.position.x > p0.x + 5.0, "Blink moves you")
	step(60)
	cast("leap")
	ok(G.player.airborne() and G.player.hurt(50.0) == "", "nothing hits you mid-leap")
	var high := 0.0
	for i in 40:
		step(1)
		high = maxf(high, G.player.position.y - G.world.ground(G.player.position.x, G.player.position.z))
	ok(high > 3.0 and not G.player.airborne(), "Skyleap goes up and comes down (%.1f m)" % high)
	G.player.move = Vector2.ZERO
	quiet_field()
	cast("recall")
	var home: Vector3 = G.player.position
	var hp0: float = G.player.hp
	G.player.position += Vector3(6, 0, 0)
	G.player.hp = 10.0
	step(10)
	cast("recall")
	ok(G.player.position.distance_to(home) < 0.5 and G.player.hp > hp0 - 1.0, "Echo Step takes you back, health and all")
	ok(G.spells.ready_state("recall") == "cd", "and then it has to recharge")
	quiet_field()
	G.player.move = Vector2(0, -1)
	e = G.director.spawn("slime", 1, G.player.position + Vector3(0, 0, -11))
	e.max_hp = 9999.0
	e.hp = 9999.0
	G.player.move = Vector2.ZERO
	cast("grapple")
	step(16)
	ok(G.dist(e.position, G.player.position) < 4.5, "Thornlash drags small monsters in")
	quiet_field()
	e = G.director.spawn("golem", 1, G.player.position + Vector3(0, 0, -11))
	e.max_hp = 9999.0
	e.hp = 9999.0
	cast("grapple")
	step(16)
	ok(G.dist(e.position, G.player.position) < 5.0 and not G.player.airborne(), "and drags you to big ones")
	# flying out to sea and falling short
	quiet_field()
	G.main.warp(Vector3(0, 0, 9))
	G.player.firm = G.player.position
	G.player.position = Vector3(-372, 2, 372)
	G.player.fly_t = 0.02
	step(4)
	ok(G.world.walkable(G.player.position.x, G.player.position.z), "running out of wings over the sea puts you back on land")
	# perfect dodge
	quiet_field()
	G.director._safe = false
	G.player.dash()
	ok(G.player.hurt(30.0) == "" and G.player.flow_ready and G.spells.time_t > 0.5, "dashing through a hit is a perfect dodge")
	ok(G.player.hurt(30.0) == "" and P.stats.dodges == 1, "one dash gives one perfect dodge")
	# breaking a big monster
	quiet_field()
	e = G.director.spawn("golem", 1, G.player.position + Vector3(0, 0, -5))
	e.max_hp = 99999.0
	e.hp = 99999.0
	for i in 14:
		e.damage(1.0, "stone")
	ok(e.broken_t > 0.0 and e.stun_t > 0.0 and P.stats.breaks >= 1, "enough blows break a big monster")
	e = G.director.spawn("slime", 1, G.player.position + Vector3(3, 0, -5))
	e.hp = 99999.0
	for i in 20:
		e.damage(1.0, "stone")
	ok(e.broken_t == 0.0, "small ones have no balance to break")
	# surge
	quiet_field()
	P.level = maxi(P.level, 5)
	G.player.start_surge()
	ok(G.player.surge_t <= 0.0, "Surge can't start empty")
	G.player.surge = 99.0
	G.player.gain_surge(5.0)
	G.player.start_surge()
	G.player.mana = 0.0
	ok(G.player.surge_t > 0.0 and G.spells.ready_state("nova") == "", "in a Surge even Worldbreaker is free")
	step(300)
	ok(G.player.surge_t <= 0.0 and G.player.surge < 100.0, "and then it ends")
	# duets, every one of them
	for d in DB.DUETS:
		quiet_field()
		P.duets.erase(d)
		for i in 4:
			var o = G.director.spawn("golem", 1, G.player.position + Vector3(i * 2 - 3, 0, -5))
			o.stun_t = 99.0
		G.spells.cds.clear()
		cast(DB.DUETS[d].a)
		step(20)
		G.spells.cds.clear()
		cast(DB.DUETS[d].b)
		ok(d in P.duets, "%s is found" % d)
		step(90)
		calm_menus()
	quiet_field()
	P.duets.clear()
	cast("blink")
	step(120)
	cast("ember")
	ok(P.duets.is_empty(), "too slow is no duet")
	# inks
	for ink in DB.INKS:
		quiet_field()
		P.inked = {"stone": ink}
		G.director.spawn("golem", 1, G.player.position + Vector3(0, 0, -5)).hp = 9999.0
		G.player.face = Vector3(0, 0, -1)
		cast("stone")
		step(50)
	P.inked = {"stone": "quick"}
	var quick: float = G.spells.cooldown("stone")
	P.inked = {}
	ok(quick < G.spells.cooldown("stone") * 0.7, "Quicksilver Ink recharges faster")
	# familiars
	for id in DB.PETS:
		quiet_field()
		P.pets[id] = 2
		P.pet = id
		G.player.hp = P.max_hp() * 0.5
		var o = G.director.spawn("golem", 1, G.player.position + Vector3(0, 0, -5))
		o.awake = true
		o.stun_t = 99.0
		G.director.drop("gold", G.player.position + Vector3(9, 0, 0), 1)
		step(200)
		if id in ["fam_fox", "fam_owl", "fam_spark", "fam_dragon"]:
			ok(o.dead or o.hp < o.max_hp, "%s fights" % id)
		ok(is_instance_valid(G.director.pet) and G.director.pet.id == id, "%s follows" % id)
	P.pet = ""
	step(2)
	ok(G.director.pet == null, "a familiar can be sent home")
	# potions
	quiet_field()
	for id in DB.POTIONS:
		P.give_potion(id)
		P.belt = id
		G.player.hp = 20.0
		G.player.drink()
		ok(P.potions[id] == 0, "%s is drunk" % id)
		ok(id != "red" or G.player.hp > 60.0, "a Crimson Draught heals")
	ok(G.player.surge >= 100.0 and G.player.buff("stone"), "potions do what they say")
	G.player.drink()
	# outfits
	for id in DB.OUTFITS:
		P.outfit = id
		G.player.rig.dress(id)
		for pose in G.player.rig.LENGTH:
			G.player.rig.play(pose)
			step(6)
		for m in ["ride", "fly", "leap", "dash", "parry", "dead", ""]:
			G.player.rig.set_mode(m)
			G.player.rig.update(0.03, 4.0)
	P.outfit = "apprentice"
	G.player.rig.dress("apprentice")
	P.stats.dodges = 0
	quiet_field()


func worlds() -> void:
	G.player.alive = true      # the last ruler may have landed a blow on its way out
	for w in [1, 2, 3, 0]:
		G.director.reset()
		calm_menus()
		G.main.state = "play"
		G.main.travel(w)
		ok(G.world.wid == w and P.world == w and G.world.walkable(G.player.position.x, G.player.position.z), "you can stand in %s" % DB.WORLDS[w].name)
		ok(P.world_open(w), "%s is open" % DB.WORLDS[w].name)
		step(5)
		ok(G.director.safe(), "its landing is safe")
		var kinds := {}
		for q in G.world.pois:
			kinds[q.kind] = kinds.get(q.kind, 0) + 1
			G.player.position = Vector3(q.x, 0, q.z + 2.0)
			P.camps[q.id] = 9e12
			G.director._scan_pois()
			calm_menus()
			G.player.hp = P.max_hp()
			G.director.clear_enemies()
		if w > 0:
			ok(kinds.get("beacon", 0) == 6 and kinds.get("boss", 0) == 3 and kinds.get("nest", 0) == 3, "%s has its beacons, rulers and nests" % DB.WORLDS[w].name)
	# hold a beacon through three waves
	G.main.travel(1)
	var q: Dictionary = G.world.poi("beacon")
	P.beacons.clear()
	P.bosses.erase("roc_queen")
	G.main.warp(Vector3(q.x, 0, q.z + 5))
	step(10)
	ok(G.director.action.get("text", "") == "Light the beacon", "a beacon can be lit")
	G.director._start_beacon(q)
	for i in 80:
		G.player.hp = P.max_hp()
		G.player.inv = 9.0
		step(10)
		calm_menus()
		for e in G.director.enemies.duplicate():
			e.locks.clear()
			e.shell = 0.0
			e.damage(e.max_hp * 9.0, "ember")
		if G.director.trial_b.is_empty(): break
	ok(P.lit_beacons(6) == 1, "three waves later it burns")
	var b: Dictionary = G.world.poi("boss", "roc_queen")
	ok(G.director._offer(b).text.begins_with("Sealed"), "one beacon is not enough to wake a ruler")
	P.beacons.append("r6_other")
	ok(G.director._offer(b).text.begins_with("Wake"), "two are")
	P.bosses.append("roc_queen")
	var n0: int = P.pets.size() + P.nests.size()
	G.director._hatch(G.world.poi("nest"))
	ok(P.nests.size() == 1 and P.pets.size() + P.nests.size() > n0, "a nest hatches a familiar")
	calm_menus()
	G.main.state = "play"
	# being killed far from home brings you back to the same world
	P.home = G.world.hub + Vector3(0, 0, 4)
	G.main.respawn()
	ok(G.world.wid == 1, "you get up in the world you fell in")
	G.main.show_home()
	ok(G.world.wid == 0 and P.world == 1, "the title shows home without moving your save")
	G.main.state = "play"
	G.main.respawn()
	ok(G.world.wid == 1 and G.dist(G.player.position, P.home) < 3.0, "and continuing goes back")
	G.main.cross(0)
	G.main.respawn()


## Plays a shield trial. react is how long each new spark takes to notice, slip is aiming error in radians.
func _shield(tr, react: float, slip: float) -> void:
	var s: Dictionary = tr.stages[tr.si]
	for n in tr.nodes:
		if n.st != 0 or n.gold:
			continue
		if not n.has("slip"):
			n.slip = randfn(0.0, slip) if slip > 0.0 else 0.0
		var prev := 0.0
		for m in tr.nodes:
			if m.t < n.t: prev = maxf(prev, m.t)
		if tr.clock < maxf(n.t - s.lead, prev) + react:
			return
		var p: Vector2 = tr._c() + Vector2.from_angle(n.a + n.slip) * 200.0
		if not tr.down: tr.press(p)
		tr.drag(p)
		return


func _shield_run(id: String, react: float, slip: float) -> bool:
	G.main.state = "play"
	G.hud.trial(id)
	var tr = G.hud.trial_ui
	G.hud.menus.close_all()
	tr.begin()
	for i in 9000:
		if tr.phase == "end": break
		if tr.phase == "run": _shield(tr, react, slip)
		tr.update(0.016)
	var won: bool = tr.passed
	G.hud.end_trial()
	return won


func _draw_on(tr, id: String) -> void:
	var pts := Recognizer.resample(Recognizer.shape(id), 40)
	tr.press(tr._c() + pts[0] * 150.0)
	for p in pts:
		tr.drag(tr._c() + p * 150.0)
	tr.release(tr._c() + pts[39] * 150.0)
