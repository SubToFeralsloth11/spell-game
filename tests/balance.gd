extends SceneTree
## An average player (decent sigils, parries a third of hits, dodges some) fights on-level packs and bosses.
var G
var P
var main

func _initialize() -> void:
	_run.call_deferred()

func gear(lv: int) -> void:
	P.reset()
	P.tutorial = 3
	P.level = lv
	var order: Array = DB.SPELL_ORDER.slice(0, clampi(2 + lv / 2, 3, 12))
	for id in order: P.spells[id] = {"lv": clampi(1 + lv / 6, 1, 5), "stars": 2}
	P.boons = {"power": lv / 5, "hp": lv / 6, "crit": lv / 8}
	P.gear = {"robe": lv / 3, "hat": lv / 4, "boots": lv / 5}
	P.staves = {"oak": 1 + lv / 4}
	G.player.refill()

func play(limit: float) -> Dictionary:
	var t := 0.0
	var cast_t := 0.0
	var lost := 0.0
	var downs := 0
	var casts := 0
	var last: float = G.player.hp
	while t < limit and (G.director.enemies.size() > 0):
		t += 0.033
		cast_t -= 0.033
		P.pending_levels = 0
		if main.state == "menu": G.hud.resume()
		var e = G.spells.nearest(G.player.position, 30.0)
		if e:
			var d: Vector3 = G.dir_to(G.player.position, e.position)
			var gap: float = G.dist(G.player.position, e.position)
			var side := d.rotated(Vector3.UP, PI / 2)
			var m := (side + d * clampf((gap - 8.0) * 0.4, -1, 1)).normalized()
			G.player.move = Vector2(m.x, m.z)
			if cast_t <= 0.0:
				cast_t = randf_range(1.15, 1.9)
				var ready: Array = P.known().filter(func(s): return G.spells.ready_state(s) == "" and (s != "mend" or G.player.hp < P.max_hp() * 0.55))
				var id: String = ready.pick_random() if ready.size() > 0 else "ember"
				for x in G.director.enemies:
					if x.locks.size() > 0 and randf() < 0.7: id = x.locks[0]
				casts += 1
				main.stroke_beat = G.player.beat_t >= 0.0 and randf() < 0.4
				main.cast_sigil({"id": id, "q": clampf(randfn(0.62, 0.17), 0.0, 1.0), "dir": Vector2(d.x, d.z), "ideal": PackedVector2Array()})
		if G.player.inv <= 0.0:
			for h in G.director.hazards:
				if h.dur - h.t < 0.05 and h.dmg > 0.0 and G.director._inside(h, G.player.position):
					var r := randf()
					if r < 0.3: G.player.try_parry()
					elif r < 0.6: G.player.dash()
		main._process(0.033)
		if G.player.hp < last: lost += last - G.player.hp
		if not G.player.alive:
			downs += 1
			G.player.alive = true
			main.state = "play"
			G.player.hp = P.max_hp()
		last = G.player.hp
	return {"t": t, "lost": lost / P.max_hp(), "downs": downs, "casts": casts}

func _run() -> void:
	G = root.get_node("G")
	P = root.get_node("P")
	G.test_mode = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	while main.state != "title": await process_frame
	main.set_process(false)
	main.start(true)
	var spots := [Vector3(-40, 0, 60), Vector3(-190, 0, 10), Vector3(20, 0, -190), Vector3(190, 0, 20), Vector3(20, 0, 195)]
	for r in 5:
		var sum := {"t": 0.0, "lost": 0.0, "downs": 0}
		for k in 8:
			gear(DB.REGION_LEVEL[r] + 1)
			G.director.reset()
			G.spells.clear()
			main.warp(spots[r])
			for q in G.world.pois: P.camps[q.id] = 9e12
			G.director.event_cd = 999.0
			G.director.spawn_cd = 999.0
			for e in G.director._pack(G.player.position + Vector3(0, 0, -9), r, 3 + k % 4, "", 0.5): e.awake = true
			var o := play(90.0)
			for x in sum: sum[x] += o[x]
		print("region %d  level %d: %.1f s per pack, loses %.0f%% health, %d downs in 8" % [r, DB.REGION_LEVEL[r] + 1, sum.t / 8, sum.lost / 8 * 100, sum.downs])
	for b in DB.BOSSES:
		var res := []
		for k in 3:
			gear(DB.BOSSES[b].lv)
			G.director.reset()
			G.spells.clear()
			var q: Dictionary = G.world.poi("arena") if b == "unspoken" else G.world.poi("boss", b)
			main.warp(Vector3(q.x, 0, q.z + 10))
			G.director.start_boss(b, q)
			for z in G.world.pois: P.camps[z.id] = 9e12
			var o := play(400.0)
			res.append("%.0fs/%d downs" % [o.t, o.downs])
		print("boss %s level %d: %s" % [b, DB.BOSSES[b].lv, res])
	quit()
