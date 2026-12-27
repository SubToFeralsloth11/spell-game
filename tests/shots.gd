extends SceneTree
## Windowed screenshots of the main moments. godot --path . -s res://tests/shots.gd -- out_dir [names]
var G
var P
var main
var dir := "/tmp/sw_shots/"
var want := []

func _initialize() -> void:
	_run.call_deferred()

func snap(n: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + n + ".png")
	print("shot ", n, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " fps ", Engine.get_frames_per_second())

func wait(t: float) -> void:
	await create_timer(t).timeout

func on(n: String) -> bool:
	return want.is_empty() or n in want

func at(x: float, z: float) -> void:
	G.director.reset()
	G.spells.clear()
	main.state = "play"
	G.hud.menus.close_all()
	main.warp(Vector3(x, 0, z))
	G.hud.flash = 0.0
	G.director.spawn_cd = 99.0

func foes(l: Array, lv := 3) -> void:
	for i in l.size():
		var e = G.director.spawn(l[i], lv, G.player.position + Vector3((i - (l.size() - 1) / 2.0) * 3.2, 0, -5.5 - (i % 2) * 2.0))
		e.awake = true

func _run() -> void:
	G = root.get_node("G")
	P = root.get_node("P")
	G.test_mode = true
	DirAccess.make_dir_recursive_absolute(dir)
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"): want.append(a)
	create_timer(80.0).timeout.connect(func(): quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	while main.state != "title":
		await process_frame
	await wait(1.0)
	if on("title"): await snap("title")
	main.start(true)
	await wait(0.6)
	if on("tut"): await snap("tut")
	P.tutorial = 3
	P.fill_contracts()
	for id in DB.SPELL_ORDER: P.spells[id] = {"lv": 3, "stars": 3}
	P.level = 12
	P.gold = 1500
	P.essence = 400
	at(0, 4)
	await wait(1.0)
	if on("hub"): await snap("hub")
	for r in [["meadow", -40, 60, ["slime", "boar", "spore", "slime"]], ["mire", -190, 10, ["toad", "wisp", "hexer"]], ["frost", 20, -190, ["wolf", "golem", "shardling"]], ["desert", 190, 20, ["scarab", "djinn", "archer"]], ["gloom", 20, 195, ["shade", "bat", "treant"]]]:
		if not on(r[0]): continue
		at(r[1], r[2])
		foes(r[3])
		P.level = 12
		await wait(1.5)
		G.player.hp = P.max_hp()
		await snap(r[0])
	if on("spells"):
		for s in ["gale", "stone", "storm", "meteor", "void", "star", "tide", "guardian", "dragon", "nova", "frost", "ward"]:
			at(-40, 60)
			foes(["boar", "slime", "spore", "slime", "boar"], 9)
			for e in G.director.enemies: e.stun_t = 9.0
			G.player.mana = 999
			G.spells.cds.clear()
			main.cast_sigil({"id": s, "q": 0.95, "dir": Vector2(0, -1), "ideal": PackedVector2Array()})
			await wait({"meteor": 1.02, "nova": 1.42, "star": 0.9, "void": 1.2, "gale": 1.0, "dragon": 0.8, "guardian": 1.0, "tide": 0.6}.get(s, 0.28))
			await snap("s_" + s)
	if on("stroke"):
		at(-40, 60)
		foes(["boar", "slime", "spore"])
		G.player.beat_t = 0.6
		G.player.chain = 3
		var pts := PackedVector2Array()
		for p in Recognizer.resample(Recognizer.shape("star"), 30).slice(0, 24): pts.append(Vector2(820, 300) + p * 120)
		main.stroke = pts
		await wait(0.12)
		await snap("stroke")
		main.stroke = PackedVector2Array()
	for b in DB.BOSSES:
		if not on(b) and not on("bosses"): continue
		var q: Dictionary = G.world.poi("arena") if b == "unspoken" else G.world.poi("boss", b)
		at(q.x, q.z + 9)
		G.director.start_boss(b, q)
		await wait(2.4)
		G.player.hp = P.max_hp()
		await snap("b_" + b)
	if on("menus"):
		at(0, 4)
		await wait(0.3)
		P.explored.fill(1)
		for i in 5: P.give_relic(["snowglobe", "lens", "candle", "mask", "bell"][i])
		P.bosses = ["bramblemaw", "mother_mire"]
		for m in ["spells", "satchel", "contracts", "map", "settings", "smith", "gate", "level", "rift"]:
			main.state = "play"
			G.hud.open(m)
			await wait(0.5)
			await snap("m_" + m)
			G.hud.resume()
	if on("trials"):
		for t in ["frost", "gale", "stone", "ward", "time"]:
			at(0, 4)
			G.hud.trial(t)
			await wait(0.4)
			if t == "frost": await snap("t_intro")
			G.hud.menus.close_all()
			G.hud.trial_ui.begin()
			await wait(2.2)
			await snap("t_" + t)
			G.hud.end_trial()
	quit(0)
