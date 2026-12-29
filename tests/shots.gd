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
	create_timer(150.0).timeout.connect(func(): quit(2))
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
	for id in DB.SPELL_ORDER: P.learn(id, 3)
	for id in P.spells: P.spells[id].lv = 3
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
		for s in DB.SPELL_ORDER:
			if s in ["ember", "serpent", "time", "mend"]: continue
			at(-40, 60)
			await wait(0.35)
			G.hud.banner_t = 9.0
			G.hud.toasts.clear()
			foes(["boar", "slime", "spore", "slime", "boar"], 9)
			for e in G.director.enemies: e.stun_t = 9.0
			G.player.mana = 999
			G.spells.cds.clear()
			main.cast_sigil({"id": s, "q": 0.95, "dir": Vector2(0, -1), "ideal": PackedVector2Array()})
			await wait({"meteor": 1.02, "nova": 1.42, "star": 0.9, "void": 1.2, "gale": 1.0, "dragon": 0.8, "guardian": 2.2, "tide": 0.6, "blink": 0.12, "leap": 0.4, "flight": 0.8, "grapple": 0.14, "haste": 0.5, "blades": 0.8, "prism": 0.7, "mirror": 0.7, "venom": 1.0, "mines": 0.45, "quake": 0.7, "thunderbird": 1.9, "worldtree": 1.5, "phoenix": 0.75, "blacksun": 1.8, "recall": 0.4}.get(s, 0.28))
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
	for w in [[6, 1, -40, 172], [7, 1, -150, 24], [8, 1, 118, -60], [9, 2, -165, -56], [10, 2, 4, 34], [11, 2, 165, 44], [12, 3, -185, 190], [13, 3, 0, 0], [14, 3, 0, 0]]:
		if not on("r%d" % w[0]) and not on("worlds"): continue
		main.cross(w[1])
		var q: Dictionary = {}
		for c in G.world.pois:
			if c.kind == "waystone" and c.region == w[0]: q = c
		at(q.x + 4, q.z + 5)
		var l: Array = G.director.types_for(w[0])
		foes(l + [l[0]], 40)
		for e in G.director.enemies: e.cd = 9.0
		P.level = 40
		await wait(1.6)
		G.player.hp = P.max_hp()
		G.hud.banner_t = 9.0
		await snap("r%d" % w[0])
	if on("landings"):
		for w in [1, 2, 3]:
			main.cross(w)
			at(G.world.hub.x, G.world.hub.z + 4)
			await wait(1.2)
			await snap("land%d" % w)
	if on("isle"):
		main.cross(1)
		at(G.world.hub.x + 45, G.world.hub.z + 40)
		G.spells.cds.clear()
		G.player.mana = 999
		G.player.face = Vector3(1, 0, 0.3).normalized()
		main.cast_sigil({"id": "flight", "q": 0.95, "dir": Vector2(0, -1), "ideal": PackedVector2Array()})
		G.player.move = Vector2(1, 0.2)
		await wait(1.6)
		await snap("flight_sea")
		G.player.move = Vector2.ZERO
	if on("outfits"):
		main.cross(0)
		for o in DB.OUTFITS:
			P.outfit = o
			G.player.rig.dress(o)
			at(0, 4)
			G.player.face = Vector3(0.3, 0, 1).normalized()
			main.set_process(false)
			for i in 20: G.player.update(0.016)
			main.cam.position = G.player.position + Vector3(0.6, 1.9, 3.4)
			main.cam.look_at(G.player.position + Vector3(0, 1.15, 0))
			await wait(0.1)
			await snap("o_" + o)
			main.set_process(true)
		P.outfit = "apprentice"
		G.player.rig.dress("apprentice")
	if on("poses"):
		at(-40, 60)
		main.set_process(false)
		for pose in ["thrust", "sweep", "spin", "slam", "throw", "cross", "raise", "pull", "run", "fly", "leap", "dash"]:
			G.player.face = Vector3(0.7, 0, 0.7)
			G.player.rig.rotation.y = 0.8
			for i in 14:
				if pose in ["fly", "leap", "dash"]:
					G.player.rig.set_mode(pose)
				elif pose != "run" and i == 4:
					G.player.rig.play(pose)
				G.player.rig.update(0.02, 7.0 if pose == "run" else 0.0)
			main.cam.position = G.player.position + Vector3(0.6, 1.9, 3.8)
			main.cam.look_at(G.player.position + Vector3(0, 1.15, 0))
			await wait(0.05)
			await snap("p_" + pose)
			G.player.rig.set_mode("")
			G.player.rig.act = ""
		main.set_process(true)
	for b in DB.BOSSES:
		if not on(b) and not on("bosses"): continue
		main.cross(DB.world_of(DB.BOSSES[b].region))
		var q: Dictionary = G.world.poi("arena") if b == "unspoken" else G.world.poi("boss", b)
		at(q.x, q.z + 9)
		G.director.start_boss(b, q)
		await wait(2.4)
		G.player.hp = P.max_hp()
		await snap("b_" + b)
	if on("menus"):
		main.cross(0)
		at(0, 4)
		await wait(0.3)
		P.herbs = 20
		for i in ["fam_fox", "fam_owl", "fam_jelly", "fam_turtle"]: P.pets[i] = 2
		P.pet = "fam_fox"
		P.inks = {"heavy": 2, "echo": 1}
		P.inked = {"stone": "viper"}
		P.give_potion("red", 3)
		P.explored.fill(1)
		for i in 5: P.give_relic(["snowglobe", "lens", "candle", "mask", "bell"][i])
		P.bosses = ["bramblemaw", "mother_mire"]
		for m in ["spells", "satchel", "contracts", "map", "settings", "smith", "gate", "level", "rift", "brewer", "tamer", "scribe", "outfitter", "worlds"]:
			main.state = "play"
			G.hud.open(m)
			await wait(0.5)
			await snap("m_" + m)
			G.hud.resume()
	if on("variety"):
		main.cross(0)
		P.level = 20
		P.gold = 9000
		P.essence = 9000
		P.arcana = ["moons", "giant", "winter"]
		P.nemesis = {"name": "Grix", "type": "boar", "level": 18, "kills": 2}
		G.player.resize()
		for k in ["titan", "nemesis", "rival", "echo", "ley", "cursed", "downpour"]:
			at(-40, 60)
			G.director._start_event(k)
			G.director.style = 60.0
			await wait(2.0)
			G.player.hp = P.max_hp()
			if not G.director.event.is_empty(): main.warp(G.director.event.pos + Vector3(0, 0, 5))
			await wait(0.6)
			G.hud.flash = 0.0
			await snap("v_" + k)
		at(-40, 60)
		G.director.start_omen("bloodmoon")
		foes(["boar", "slime", "spore", "slime"], 18)
		G.director.style = 95.0
		await wait(1.5)
		await snap("v_omen")
		G.director.omen = ""
		for f in [["ember", "lance", 0.2], ["frost", "crown", 0.25], ["meteor", "shower", 1.2], ["star", "morning", 1.0], ["storm", "skybolt", 0.35], ["ward", "fort", 0.8]]:
			at(-40, 60)
			foes(["boar", "slime", "spore", "slime", "boar"], 9)
			for e in G.director.enemies: e.stun_t = 9.0
			P.forms = {f[0]: f[1]}
			G.player.mana = 999
			G.spells.cds.clear()
			main.cast_sigil({"id": f[0], "q": 0.95, "dir": Vector2(0, -1), "ideal": PackedVector2Array()})
			await wait(f[2])
			await snap("v_f_" + f[1])
		for m in ["arcana", "news", "spells", "contracts", "satchel"]:
			main.state = "play"
			G.hud.open(m)
			await wait(0.5)
			await snap("v_m_" + m)
			G.hud.resume()
		P.bosses = ["bramblemaw"]
		G.director.enter_rift()
		main.state = "play"
		G.hud.open("rift")
		await wait(0.6)
		await snap("v_m_bless")
		G.hud.menus._pick_bless("power")
		G.director.room = {"k": "fight"}
		G.director.floor_n = 2
		G.hud.menus.rift()
		await wait(0.6)
		await snap("v_m_doors")
		G.hud.menus._pick_door("hold:")
		await wait(5.0)
		G.player.hp = P.max_hp()
		await snap("v_hold")
	if on("gallery"):
		main.cross(0)
		at(-40, 60)
		G.world.time = 0.45
		main.set_process(false)
		G.player.visible = false
		G.hud.visible = false
		await wait(0.4)
		var o: Vector3 = G.player.position
		var sets := {"g_rulers": [["bramblemaw", "quad"], ["mother_mire", "quad"], ["wyrm_head", "worm"], ["colossus", "biped"], ["hollow_king", "float"], ["unspoken", "float"]],
			"g_foes1": [["slime", "hop"], ["boar", "quad"], ["spore", "hop"], ["toad", "quad"], ["wisp", "float"], ["hexer", "biped"], ["wolf", "quad"], ["golem", "biped"]],
			"g_foes2": [["shardling", "float"], ["scarab", "quad"], ["djinn", "float"], ["archer", "biped"], ["shade", "float"], ["bat", "fly"], ["treant", "biped"]]}
		for id in sets:
			for i in sets[id].size():
				var m: String = sets[id][i][0]
				var r = Rig.make(m)
				root.add_child(r)
				r.position = o
				r.rotation.y = 0.45
				for k in 20: r.animate(sets[id][i][1], 0.03, 0.0)
				var tall: float = 5.6 if id == "g_rulers" else (3.2 if m in ["golem", "treant"] else 2.2)
				main.cam.position = o + Vector3(0, tall * 0.62, tall * 1.75)
				main.cam.look_at(o + Vector3(0, tall * 0.42, 0))
				await wait(0.05)
				await snap("%s_%d" % [id, i])
				r.queue_free()
		var k := 0
		for s in DB.STAVES:
			var st := MeshInstance3D.new()
			st.mesh = ModelLib.mesh("staff_" + s)
			st.material_override = G.spells._spikes.material_override
			root.add_child(st)
			st.position = o + Vector3(0, 1.6, 0)
			st.rotation = Vector3(0, 0.4, -0.12)
			main.cam.position = o + Vector3(0, 2.4, 2.2)
			main.cam.look_at(o + Vector3(0, 2.1, 0))
			await wait(0.05)
			await snap("g_staff_%02d" % k)
			k += 1
			st.queue_free()
		G.player.visible = true
		G.hud.visible = true
		main.set_process(true)
	for id in want:
		if not id.begins_with("cine_"): continue
		var what: String = id.trim_prefix("cine_")
		main.cross(0)
		at(0, 4)
		G.world.time = 0.45
		P.level = 30
		G.cinema.live = true
		var times := []
		if DB.BOSSES.has(what):
			main.cross(DB.world_of(DB.BOSSES[what].region))
			var q: Dictionary = G.world.poi("arena") if what == "unspoken" else G.world.poi("boss", what)
			at(q.x, q.z + 9)
			await wait(0.3)
			G.director.start_boss(what, q)
			for s in [0.8, 2.2, 3.0, 4.1]:
				while G.cinema.on and G.cinema.t < s: await process_frame
				await snap("c_%s_a%d" % [what, int(s * 10)])
			G.cinema.skip()
			await wait(0.3)
			G.director.boss.locks.clear()
			G.director.killed(G.director.boss, "ember")
			times = [0.35, 2.0, 3.0, 3.55, 4.2, 6.0]
		elif what == "opening":
			main.cross(0)
			G.cinema.opening()
			times = [1.8, 4.8, 8.0, 11.6]
		elif what == "staff":
			var q: Dictionary = G.world.poi("smith")
			at(q.x, q.z + 3)
			P.staff = "firstword"
			P.staves["firstword"] = 1
			await wait(0.4)
			G.cinema.new_staff("firstword", Callable())
			times = [1.0, 3.6, 5.6]
		elif what == "spell":
			at(-40, 60)
			G.cinema.new_spell("nova")
			times = [1.4, 3.0]
		elif what == "outfit":
			G.cinema.new_outfit("emberlord", Callable())
			times = [1.6]
		elif what == "hatch":
			at(-40, 60)
			G.cinema.hatch(G.player.position + Vector3(-2, 0, 0), "fam_dragon", Callable())
			times = [1.2, 2.6]
		elif what == "arrival":
			main.travel(1)
			times = [2.2, 6.0]
		elif what == "epilogue":
			main.cross(1)
			at(G.world.hub.x, G.world.hub.z)
			G.cinema.epilogue("author", Callable())
			times = [2.5, 7.6]
		for s in times:
			while G.cinema.on and G.cinema.t < s: await process_frame
			await snap("c_%s_%02d" % [what, int(s * 10)])
		G.cinema.skip()
		await wait(0.2)
		G.hud.menus.close_all()
		G.cinema.live = false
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
