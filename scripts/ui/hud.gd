class_name Hud
extends CanvasLayer
## In-game overlay and touch input. Left thumb walks, right thumb draws, a tap parries.

const PANEL_STEP := 1.0 / 15.0

var panel: Panel15              # bars, minimap and spell strip, redrawn 15 times a second
var pad: Pad                    # everything that has to move smoothly
var menus: Menus
var trial_ui: Trial
var cover: ColorRect
var load_label: Label


class Pad extends Control:
	var hud: Hud
	func _draw() -> void:
		hud.paint(self)


class Panel15 extends Control:
	var hud: Hud
	func _draw() -> void:
		hud.paint_panel(self)


var joy_id := -99
var joy_from := Vector2.ZERO
var joy_at := Vector2.ZERO
var draw_id := -99
var draw_from := Vector2.ZERO
var draw_t := 0.0
var icon_tap := ""
var keys := {}
var banner_text := ""
var banner_sub := ""
var banner_col := Color.WHITE
var banner_t := 99.0
var toasts: Array = []
var hurt_a := 0.0
var cue_t := -1.0
var cue_dur := 0.5
var ghosts: Array = []          # finished sigils animating out
var fail_pts := PackedVector2Array()
var fail_t := 9.0
var fail_text := ""
var guide := ""
var guide_t := 0.0
var time_fx := 0.0
var time_max := 1.0
var hp_show := 1.0
var map_tex: Texture2D
var flash := 0.0
var S := Vector2(1200, 600)
var _fps_show := false
var warm := false               # draws every glyph once behind the loading cover
var _panel_t := 0.0
var _panel_state := ""


func _ready() -> void:
	layer = 5
	process_mode = PROCESS_MODE_ALWAYS
	UI.setup()
	panel = Panel15.new()
	panel.hud = self
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	pad = Pad.new()
	pad.hud = self
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pad)
	menus = Menus.new()
	menus.set_anchors_preset(Control.PRESET_FULL_RECT)
	menus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menus.theme = UI.theme
	add_child(menus)
	cover = ColorRect.new()
	cover.color = UI.INK
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	load_label = UI.label("Waking the island", 34, UI.TEXT, UI.display)
	load_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	load_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	load_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover.add_child(load_label)
	new_map()
	_fps_show = OS.has_feature("web") and str(JavaScriptBridge.eval("location.hash")) == "#fps"
	if _fps_show:
		get_tree().create_timer(1.0).timeout.connect(_report)
	P.leveled.connect(func():
		toast("Level %d" % P.level, UI.GOLD)
		Sfx.play("level")
		if G.player:
			G.player.hp = minf(G.player.hp + P.max_hp() * 0.35, P.max_hp())
			G.fx.ring(G.player.position + Vector3(0, 0.5, 0), UI.GOLD, 0.5, 4.0, 0.7)
			G.fx.burst(G.player.position + Vector3(0, 1, 0), UI.GOLD, 26, 8.0, 0.5, 0.9, Fx.STAR))
	P.contract_done.connect(func(c):
		toast("Contract done: +%d gold, +%d essence" % [c.gold, c.essence], UI.GOLD)
		Sfx.play("chest", -3.0))
	P.deed_finished.connect(func(reg: int, kind: String):
		if P.proven(reg):
			var b: String = DB.BOSS_ORDER.filter(func(x): return DB.BOSSES[x].region == reg)[0]
			if not b in P.bosses:
				banner("%s stirs" % DB.BOSSES[b].name, "%s knows your name now" % DB.REGIONS[reg], UI.GOLD)
		else:
			toast("Deed done: %s. %d of %d" % [Lore.DEEDS[kind].t, P.deeds_done(reg), P.deeds_need(reg)], UI.GOLD))
	P.reaction_found.connect(func(id): banner("New reaction: %s" % DB.REACTIONS[id].name, DB.REACTIONS[id].hint, DB.REACTIONS[id].color))


## With #fps in the address, publishes live numbers for testing on real devices.
func _report() -> void:
	get_tree().create_timer(1.0).timeout.connect(_report)
	if G.player:
		JavaScriptBridge.eval("window.swStat=" + JSON.stringify({"fps": G.main.fps, "q": G.main.quality, "scale": G.main._scale_3d, "state": G.main.state, "x": G.player.position.x, "z": G.player.position.z,
			"hp": G.player.hp, "tut": P.tutorial, "casts": P.stats.casts, "kills": P.stats.kills, "foes": G.director.enemies.size(), "size": [S.x, S.y], "level": P.level}), true)


func new_map() -> void:
	map_tex = load("res://assets/map%s.png" % (str(P.world) if G.world and G.world.wid > 0 else ""))


func surge_ready() -> void:
	toast("Surge is ready", UI.GOLD)


func pet_card(id: String, fresh: bool) -> void:
	_later_menu(func(): menus.pet_card(id, fresh))


func loaded() -> void:
	var tw := create_tween()
	tw.tween_property(cover, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func(): cover.visible = false)
	menus.title()


func show_play() -> void:
	menus.close_all()
	_release_all()
	banner_t = 99.0


func fade_flash() -> void:
	flash = 1.0


func open(what: String) -> void:
	if G.main.state != "play":
		return
	_release_all()
	G.main.state = "menu"
	Sfx.play("open")
	menus.open(what)


func resume() -> void:
	menus.close_all()
	if G.main.state in ["menu", "trial"]:
		G.main.state = "play"
	G.player.hold_staff()


func died() -> void:
	_release_all()
	get_tree().create_timer(1.5).timeout.connect(func(): menus.death())


func relic_card(id: String) -> void:
	_later_menu(func(): menus.relic_card(id))


func boss_won(id: String) -> void:
	_later_menu(func(): menus.boss_card(id))


func _later_menu(f: Callable) -> void:
	if G.test_mode and G.main.state != "play":
		return
	if G.main.state == "play":
		_release_all()
		G.main.state = "menu"
	f.call()


func trial(id: String) -> void:
	_release_all()
	G.main.state = "trial"
	trial_ui = Trial.new()
	add_child(trial_ui)
	move_child(trial_ui, 2)
	trial_ui.open(id)
	trial_ui.finished.connect(func(ok: bool, stars: int):
		var isnew := not P.spells.has(id)
		if ok:
			P.learn(id, stars)
			Sfx.play("learn")
			P.add_xp(25 + P.level * 5)
		else:
			Sfx.play("die", -6.0)
		menus.trial_end(id, ok, stars, isnew))
	menus.trial_intro(id)


func end_trial() -> void:
	if trial_ui:
		trial_ui.queue_free()
		trial_ui = null
	resume()


# ---------------------------------------------------------------- messages
func banner(t: String, sub := "", col := Color.WHITE) -> void:
	banner_text = t
	banner_sub = sub
	banner_col = col
	banner_t = 0.0


func toast(t: String, col := Color.WHITE) -> void:
	toasts.append([t, col, 0.0])
	if toasts.size() > 3:
		toasts.pop_front()


func hurt_flash() -> void:
	hurt_a = 1.0


func time_flash(t: float) -> void:
	time_fx = t
	time_max = t


func parry_cue(t: float) -> void:
	if cue_t < 0.0:
		cue_t = 0.0
		cue_dur = t


func sigil(r: Dictionary, pts: PackedVector2Array, grade: String) -> void:
	if pts.size() < 2:
		return
	ghosts.append({"from": r.get("from", Recognizer.resample(pts, Recognizer.N)), "to": r.ideal, "col": DB.SPELLS[r.id].color, "t": 0.0, "text": grade, "id": r.id})


func stroke_failed(pts: PackedVector2Array, why := "", _id := "") -> void:
	fail_pts = pts
	fail_t = 0.0
	fail_text = why


# ---------------------------------------------------------------- input
func _release_all() -> void:
	joy_id = -99
	draw_id = -99
	icon_tap = ""
	keys.clear()
	if G.player:
		G.player.move = Vector2.ZERO
	if G.main:
		G.main.stroke_cancel()


func _dash_c() -> Vector2:
	return Vector2(S.x - 104, S.y - 92)


func _surge_c() -> Vector2:
	return Vector2(S.x - 104, S.y - 206)


func _potion_c() -> Vector2:
	return Vector2(S.x - 104, S.y - 298)


func _map_c() -> Vector2:
	return Vector2(S.x - 104, 94)


func _book_c() -> Vector2:
	return Vector2(S.x - 222, 52)


func _action_rect() -> Rect2:
	var w := maxf(UI.heavy.get_string_size(G.director.action.get("text", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 56, 190)
	return Rect2(S.x * 0.5 - w / 2, S.y - (190 if P.deck.size() > 9 else 142), w, 62)


func _strip() -> Array:
	var kn: Array = P.deck
	var x0 := S.x * 0.35
	var x1 := S.x - 190
	var rows := 2 if kn.size() > 9 else 1
	var per := ceili(kn.size() / float(rows))
	var w := minf(56.0, (x1 - x0) / per)
	var out := []
	for i in kn.size():
		var row := i / per
		var n := mini(per, kn.size() - row * per)
		out.append([kn[i], Vector2((x0 + x1) / 2 + w * (i % per - (n - 1) / 2.0), S.y - 38 - (rows - 1 - row) * 55), w * 0.5])
	return out


func _input(e: InputEvent) -> void:
	if G.main == null or G.main.state == "load":
		return
	if e is InputEventKey and not e.echo:
		_key(e)
		return
	var id := -1
	var pos := Vector2.ZERO
	var kind := ""
	if e is InputEventScreenTouch:
		id = e.index
		pos = e.position
		kind = "down" if e.pressed else "up"
	elif e is InputEventScreenDrag:
		id = e.index
		pos = e.position
		kind = "move"
	elif e is InputEventMouse and e.device != InputEvent.DEVICE_ID_EMULATION:
		id = 100
		pos = e.position
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_LEFT:
				kind = "down" if e.pressed else "up"
			elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed and G.main.state == "play":
				G.player.try_parry()
		elif e is InputEventMouseMotion:
			kind = "move"
	if kind == "":
		return
	if G.main.state == "cine":
		if kind == "down":
			G.cinema.skip()
		return
	if G.main.state == "trial" and trial_ui:
		if trial_ui.phase == "run" or trial_ui.phase == "gap":
			match kind:
				"down": trial_ui.press(pos)
				"move": trial_ui.drag(pos)
				"up": trial_ui.release(pos)
		return
	if G.main.state != "play":
		return
	match kind:
		"down": _down(id, pos)
		"move": _move(id, pos)
		"up": _up(id, pos)


func _down(id: int, p: Vector2) -> void:
	if p.distance_to(_dash_c()) < 62:
		G.player.dash()
		return
	if p.distance_to(_surge_c()) < 46 and G.player.surge >= 100.0:
		G.player.start_surge()
		return
	if p.distance_to(_potion_c()) < 38 and int(P.potions.get(P.belt, 0)) > 0:
		G.player.drink()
		return
	if p.distance_to(_map_c()) < 74:
		open("map")
		return
	if p.distance_to(_book_c()) < 38:
		open("pause")
		return
	if not G.director.action.is_empty() and _action_rect().grow(8).has_point(p):
		Sfx.play("click")
		var f: Callable = G.director.action.f
		f.call()
		return
	if p.x < S.x * 0.36 and id != 100:
		if joy_id == -99:
			joy_id = id
			joy_from = p
			joy_at = p
		return
	if draw_id == -99:
		draw_id = id
		draw_from = p
		draw_t = Time.get_ticks_msec() / 1000.0
		icon_tap = ""
		for s in _strip():
			if absf(p.x - s[1].x) < s[2] and absf(p.y - s[1].y) < 28:
				icon_tap = s[0]
		G.main.stroke = PackedVector2Array([p])
		G.main.stroke_begin()


func _move(id: int, p: Vector2) -> void:
	if id == joy_id:
		joy_at = p
		var d := p - joy_from
		if d.length() > 74.0:
			joy_from = p - d.normalized() * 74.0
		G.player.move = (d / 62.0).limit_length(1.0) if d.length() > 9.0 else Vector2.ZERO
	elif id == draw_id and G.main.stroke.size() > 0:
		if G.main.stroke[-1].distance_to(p) > 5.0:
			G.main.stroke.append(p)


func _up(id: int, p: Vector2) -> void:
	if id == joy_id:
		joy_id = -99
		G.player.move = Vector2.ZERO
	elif id == draw_id:
		draw_id = -99
		var l := Recognizer.path_len(G.main.stroke)
		var held := Time.get_ticks_msec() / 1000.0 - draw_t
		if l < 26.0 and held < 0.35:
			G.main.stroke_cancel()
			if icon_tap != "":
				guide = icon_tap
				guide_t = 3.2
			else:
				G.player.try_parry()
		else:
			G.main.stroke_end()


func _key(e: InputEventKey) -> void:
	var k := e.physical_keycode
	if G.main.state == "cine":
		if e.pressed and k in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_E]:
			G.cinema.skip()
		return
	if e.pressed and k == KEY_ESCAPE:
		if G.main.state == "play":
			open("pause")
		elif G.main.state == "menu" and menus.closable:
			resume()
		return
	if G.main.state != "play":
		return
	if e.pressed:
		keys[k] = true
		if k == KEY_SPACE or k == KEY_SHIFT:
			G.player.dash()
		elif k == KEY_F:
			G.player.try_parry()
		elif k == KEY_R:
			G.player.start_surge()
		elif k == KEY_Q:
			G.player.drink()
		elif k == KEY_E and not G.director.action.is_empty():
			var f: Callable = G.director.action.f
			f.call()
		elif k == KEY_M:
			open("map")
	else:
		keys.erase(k)
	var v := Vector2(int(keys.has(KEY_D) or keys.has(KEY_RIGHT)) - int(keys.has(KEY_A) or keys.has(KEY_LEFT)),
		int(keys.has(KEY_S) or keys.has(KEY_DOWN)) - int(keys.has(KEY_W) or keys.has(KEY_UP)))
	if joy_id == -99:
		G.player.move = v.normalized()


# ---------------------------------------------------------------- per frame
func update(dt: float) -> void:
	S = pad.size
	banner_t += dt
	fail_t += dt
	guide_t = maxf(guide_t - dt, 0.0)
	hurt_a = maxf(hurt_a - dt * 2.0, 0.0)
	time_fx = maxf(time_fx - dt, 0.0)
	flash = maxf(flash - dt * 2.0, 0.0)
	if cue_t >= 0.0:
		cue_t += dt * G.main.time_scale
		if cue_t > cue_dur + 0.12:
			cue_t = -1.0
	for t in toasts.duplicate():
		t[2] += dt
		if t[2] > 3.4:
			toasts.erase(t)
	for g in ghosts.duplicate():
		g.t += dt
		if g.t > 0.75:
			ghosts.erase(g)
	for n in G.fx.numbers.duplicate():
		n.t += dt
		if n.t > 0.85:
			G.fx.numbers.erase(n)
	hp_show = lerpf(hp_show, G.player.hp / P.max_hp(), minf(dt * 5.0, 1.0))
	if trial_ui:
		trial_ui.update(dt)
	pad.queue_redraw()
	_panel_t += dt
	if _panel_t >= PANEL_STEP or _panel_state != G.main.state or P.tutorial < 3 or hurt_a > 0.0:
		_panel_t = 0.0
		_panel_state = G.main.state
		panel.queue_redraw()


# ---------------------------------------------------------------- painting
func _t(ci: Control, p: Vector2, s: String, sz: int, c: Color, f: Font = null, center := true, outline := 6) -> void:
	f = f if f else UI.heavy
	if center:
		p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x / 2.0
	if outline > 0:
		ci.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, outline, Color(UI.INK, 0.85 * c.a))
	ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)


func _bar(ci: Control, r: Rect2, k: float, c: Color, back := Color(0.05, 0.1, 0.13, 0.75)) -> void:
	ci.draw_rect(r.grow(2), back)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y)), c)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y * 0.35)), Color(1, 1, 1, 0.18))


func _world(p: Vector3) -> Vector2:
	return G.main.cam.unproject_position(p)


const GLYPHS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,:;!?'()+-/%"


func _paint_warm(ci: Control) -> void:
	for sz in [19, 21, 22, 23, 24, 25, 26, 27, 30, 32]:
		_t(ci, Vector2(10, 40 + sz * 2), GLYPHS, sz, Color.WHITE, UI.heavy, false)
	_t(ci, Vector2(10, 100), GLYPHS, 19, Color.WHITE, null, false, 5)
	_t(ci, Vector2(10, 130), GLYPHS, 25, Color.WHITE, null, false, 8)
	for a in [[76, 16], [44, 12], [40, 8], [30, 8], [27, 6]]:
		_t(ci, Vector2(10, 200), GLYPHS, a[0], Color.WHITE, UI.display, false, a[1])
	for id in DB.SPELL_ORDER:
		UI.sigil(ci, id, Vector2(100, 300), 30, Color.WHITE)


## Text that changes size every frame is scaled from one glyph size, so nothing new is ever rasterised mid-fight.
func _pop(ci: Control, p: Vector2, s: String, k: float, c: Color, f: Font, base := 30) -> void:
	ci.draw_set_transform(p, 0.0, Vector2(k, k))
	_t(ci, Vector2.ZERO, s, base, c, f)
	ci.draw_set_transform(Vector2.ZERO)


func paint_panel(ci: Control) -> void:
	if warm or G.main == null or not G.main.state in ["play", "dead"]:
		return
	_paint_status(ci)
	_paint_strip(ci)


func paint(ci: Control) -> void:
	if warm:
		_paint_warm(ci)
		return
	if G.main and G.main.state == "cine":
		_paint_cine(ci)
		return
	if G.main == null or not G.main.state in ["play", "dead", "menu"]:
		return
	if G.cinema.bars > 0.0:      # the bars slide away as play resumes
		G.cinema.bars = maxf(G.cinema.bars - get_process_delta_time() * 4.0, 0.0)
		_paint_bars(ci)
	_paint_world(ci)
	_paint_player(ci)
	if G.main.state == "menu":
		return
	_paint_controls(ci)
	_paint_stroke(ci)
	_paint_messages(ci)
	if flash > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, S), Color(UI.INK, flash))


func _paint_bars(ci: Control) -> void:
	var b := S.y * 0.115 * smoothstep(0.0, 1.0, G.cinema.bars)
	ci.draw_rect(Rect2(0, 0, S.x, b), Color.BLACK)
	ci.draw_rect(Rect2(0, S.y - b, S.x, b), Color.BLACK)


func _paint_cine(ci: Control) -> void:
	var c := G.cinema
	if c.white > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, S), Color(1, 0.98, 0.92, c.white * c.white))
	if c.black > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, S), Color(0, 0, 0, c.black))
	_paint_bars(ci)
	if c.title != "" and c.title_t < 3.4:
		# the name lands big and settles, with a rule drawing itself underneath
		var a := clampf(c.title_t * 5.0, 0.0, 1.0) * clampf((3.4 - c.title_t) * 2.5, 0.0, 1.0)
		var land := 1.0 + 0.55 * pow(1.0 - clampf(c.title_t * 3.2, 0.0, 1.0), 3.0)
		var y := S.y * 0.73
		_pop(ci, Vector2(S.x / 2, y), c.title, land, Color(c.title_col.lightened(0.25), a), UI.display, 76)
		var w := S.x * 0.24 * smoothstep(0.15, 0.7, c.title_t)
		ci.draw_rect(Rect2(S.x / 2 - w, y + 16, w * 2.0, 3), Color(c.title_col, a))
		_t(ci, Vector2(S.x / 2, y + 50), c.sub, 26, Color(UI.TEXT, a * smoothstep(0.35, 0.8, c.title_t)), UI.body, true, 8)
	if c.caption != "":
		_t(ci, Vector2(S.x / 2, S.y * 0.84), c.caption, 30, Color(UI.TEXT, clampf(c.cap_t * 2.5, 0.0, 1.0) * clampf((3.0 - c.cap_t) * 2.5, 0.0, 1.0)), UI.display, true, 8)
	if c.t > 0.8:
		_t(ci, Vector2(S.x - 84, S.y - 22), "Tap to skip", 19, Color(UI.DIM, 0.75), UI.body, true, 0)


func _paint_world(ci: Control) -> void:
	for e: Enemy in G.director.enemies:
		if e.hidden or not e.awake:
			continue
		var p := _world(e.position + Vector3(0, e.height + 0.35, 0))
		if p.x < -60 or p.x > S.x + 60 or p.y < -40 or p.y > S.y + 40:
			continue
		if not e.is_boss():
			if e.hp < e.max_hp or e.elite:
				var w := 74.0 if e.elite else 46.0
				_bar(ci, Rect2(p.x - w / 2, p.y, w, 7 if e.elite else 5), e.hp / e.max_hp, Color("ff6b5e").lerp(Color.WHITE, e.heat * 0.7))
			if e.shell > 0.0:
				_bar(ci, Rect2(p.x - 37, p.y - 5, 74, 4), e.shell / (e.max_hp * 0.35), Color("b9c4ff"))
			if e.poise > 1.0 or e.broken_t > 0.0:
				_bar(ci, Rect2(p.x - 30, p.y + 9, 60, 4), 1.0 if e.broken_t > 0.0 else e.poise / e.poise_max, Color("ffe27a") if e.broken_t <= 0.0 or fmod(G.now, 0.2) < 0.1 else Color.WHITE)
			if e.title != "":
				_t(ci, Vector2(p.x, maxf(p.y - 6.0, 100.0)), e.title, 22, Color("ffb43a"))
			elif e.elite:
				_t(ci, p + Vector2(0, -6), "%s %s" % [DB.AFFIXES[e.affix].name, e.def.name], 19, DB.AFFIXES[e.affix].col)
			elif e.level > P.level + 4:
				_t(ci, p + Vector2(0, -6), "Lv %d" % e.level, 19, UI.BAD)
		var n: int = e.locks.size()
		if n > 0:
			var y := p.y - (46.0 if e.elite else 24.0)
			y = maxf(y, 118.0) if e.is_boss() else y
			for i in n:
				var c := Vector2(p.x + (i - (n - 1) / 2.0) * 58.0, y)
				var first := i == 0
				ci.draw_circle(c, 27.0 if first else 21.0, Color(UI.INK, 0.88))
				if first:
					ci.draw_arc(c, 27.0 + sin(G.now * 6.0) * 1.5, 0, TAU, 32, Color("ffe27a"), 3.0, true)
				UI.sigil(ci, e.locks[i], c, 14.0 if first else 11.0, DB.SPELLS[e.locks[i]].color, 3.5 if first else 2.5)
	var ev: Dictionary = G.director.event
	if ev.get("k", "") == "tear":
		var p := _world(ev.pos + Vector3(0, 4.6, 0))
		for i in ev.seal.size():
			var c := Vector2(clampf(p.x, 160, S.x - 160) + (i - (ev.seal.size() - 1) / 2.0) * 58.0, clampf(p.y, 130, S.y - 160))
			ci.draw_circle(c, 27.0 if i == 0 else 21.0, Color(UI.INK, 0.88))
			if i == 0:
				ci.draw_arc(c, 27.0, 0, TAU, 32, Color("c06bff"), 3.0, true)
			UI.sigil(ci, ev.seal[i], c, 14.0 if i == 0 else 11.0, DB.SPELLS[ev.seal[i]].color, 3.0)
	elif ev.get("k", "") == "echo":
		var p := _world(ev.pos + Vector3(0, 3.8, 0))
		for i in ev.seq.size():
			var c := Vector2(clampf(p.x, 180, S.x - 180) + (i - (ev.seq.size() - 1) / 2.0) * 58.0, clampf(p.y, 130, S.y - 160))
			ci.draw_circle(c, 25.0, Color(UI.INK, 0.88))
			if ev.show > 0.0 or i < ev.i:
				UI.sigil(ci, ev.seq[i], c, 13.0, DB.SPELLS[ev.seq[i]].color, 3.0)
			else:
				_t(ci, c + Vector2(0, 10), "?", 30, Color("8ff2ff"))
	for n in G.fx.numbers:
		var k: float = n.t / 0.85
		var p := _world(n.pos) + Vector2(n.vx * k, -46.0 * (1.0 - pow(1.0 - k, 3.0)))
		var pop := 1.0 + maxf(0.0, 0.12 - n.t) * 5.0
		_pop(ci, p, n.text, 0.85 * n.size * pop, Color(n.col, 1.0 - maxf(k - 0.6, 0.0) * 2.5), UI.heavy)


func _paint_player(ci: Control) -> void:
	if not G.player.alive or G.main.state != "play":
		return
	var c := _world(G.player.position + Vector3(0, 1.0, 0))
	var pl := G.player
	if pl.beat_t >= 0.0:
		var k := clampf(pl.beat_t / Player.BEAT, 0.0, 1.2)
		var hot := pl.on_beat()
		var rr := lerpf(128.0, 50.0, k)
		ci.draw_arc(c, 50.0, 0, TAU, 44, Color(UI.GOLD, 0.95 if hot else 0.35), 9.0 if hot else 5.0, true)
		ci.draw_arc(c, rr, 0, TAU, 52, Color("fff2c4") if hot else Color(UI.GOLD, 0.35 + 0.5 * k), 4.0, true)
	if pl.chain > 0:
		_pop(ci, c + Vector2(88, -30), "x%d" % pl.chain, 1.1 + pl.chain * 0.07, UI.GOLD, UI.heavy)
	if cue_t >= 0.0:
		var k := clampf(cue_t / cue_dur, 0.0, 1.0)
		ci.draw_arc(c, lerpf(112.0, 40.0, k), 0, TAU, 48, Color(1, 1, 1, 0.45 + 0.55 * k), 6.0, true)
		ci.draw_arc(c, 40.0, 0, TAU, 40, Color(1.0, 0.45, 0.36, 0.8), 3.0, true)
		if P.stats.parries < 3:
			_t(ci, c + Vector2(0, -122), "TAP" if k > 0.55 else "Wait", 32, Color.WHITE if k > 0.55 else UI.DIM)
	# way to the current goal
	if not G.director.in_combat() and G.director.boss == null and not G.director.rift_on and P.tutorial >= 3:
		var o := goal()
		if o != Vector3.INF and G.dist(o, pl.position) > 14.0:
			var d := G.dir_to(pl.position, o)
			var v := Vector2(d.x, d.z * 0.8).normalized()
			var q := c + v * 108.0
			var s := v.rotated(PI / 2)
			var bob := sin(G.now * 4.0) * 5.0
			q += v * bob
			ci.draw_colored_polygon(PackedVector2Array([q + v * 17, q - v * 9 + s * 13, q - v * 2, q - v * 9 - s * 13]), Color(UI.GOLD, 0.9))


func goal() -> Vector3:
	if not G.director.event.is_empty() and not G.director.event.k in ["ambush", "downpour"]:
		return G.director.event.pos
	var o := P.objective()
	if o.is_empty():
		return Vector3.INF
	if o.w != G.world.wid:
		o = {"kind": "gate" if G.world.wid == 0 else "skygate", "key": ""}
	var q := {}
	if o.kind == "deed":
		# the nearest place in that region where a deed is still waiting
		var bd := 1e9
		for b: Dictionary in G.world.pois:
			if b.region != o.key or not b.kind in ["camp", "runes", "chest"] or P.deed_done(o.key, b.kind) or b.id in P.chests or b.id in P.runes:
				continue
			if b.kind == "camp" and Time.get_unix_time_from_system() - float(P.camps.get(b.id, 0.0)) < 900.0:
				continue
			var d := Vector2(b.x - G.player.position.x, b.z - G.player.position.z).length()
			if d < bd:
				bd = d
				q = b
	elif o.kind == "beacon":
		var bd := 1e9
		for b: Dictionary in G.world.pois:
			var d := Vector2(b.x - G.player.position.x, b.z - G.player.position.z).length()
			if b.kind == "beacon" and b.region == o.key and not G.director.beacon_key(b) in P.beacons and d < bd:
				bd = d
				q = b
	else:
		q = G.world.poi(o.kind, o.key)
	return Vector3(q.x, 0, q.z) if not q.is_empty() else Vector3.INF


func _paint_status(ci: Control) -> void:
	var pl := G.player
	var mx := 34.0
	# level badge
	var lc := Vector2(mx + 30, 48)
	ci.draw_circle(lc, 33, Color(UI.INK, 0.85))
	ci.draw_arc(lc, 30, -PI / 2, -PI / 2 + TAU * P.xp / DB.xp_for(P.level), 40, UI.GOLD, 5.0, true)
	_t(ci, lc + Vector2(0, 11), str(P.level), 31, UI.TEXT, UI.display, true, 0)
	var x := mx + 72
	var hr := Rect2(x, 24, 236, 21)
	_bar(ci, hr, hp_show, Color("ffe2c4"))
	ci.draw_rect(Rect2(hr.position, Vector2(hr.size.x * clampf(pl.hp / P.max_hp(), 0, 1), hr.size.y)), Color("f0564a") if pl.hp > P.max_hp() * 0.3 else Color("ff2f3f").lerp(Color.WHITE, absf(sin(G.now * 7.0)) * 0.4))
	_t(ci, hr.position + Vector2(hr.size.x / 2, 18), "%d / %d" % [ceili(pl.hp), int(P.max_hp())], 19, Color.WHITE, null, true, 5)
	_bar(ci, Rect2(x, 52, 196, 13), pl.mana / P.max_mana(), Color("4f8fe8"))
	ci.draw_circle(Vector2(x + 7, 84), 7, UI.GOLD)
	_t(ci, Vector2(x + 20, 91), G.fmt(P.gold), 21, UI.TEXT, null, false)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 97, 75), Vector2(x + 105, 84), Vector2(x + 97, 93), Vector2(x + 89, 84)]), UI.BLUE)
	_t(ci, Vector2(x + 112, 91), G.fmt(P.essence), 21, UI.TEXT, null, false)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 183, 92), Vector2(x + 174, 82), Vector2(x + 183, 73), Vector2(x + 192, 82)]), Color("8df05a"))
	_t(ci, Vector2(x + 198, 91), str(P.herbs), 21, UI.TEXT, null, false)
	# what is working on you right now
	var bx := mx + 12
	for b in [["Shield", Color("ff9dbb"), 1.0 if pl.shield > 0 else 0.0, 1.0], ["Flow", Color("b6f5ff"), 1.0 if pl.flow_ready else 0.0, 1.0], ["Haste", Color("fff27a"), pl.haste_t, 10.0], ["Wings", Color("ffb05a"), pl.fly_t, 8.0],
			["Echo", Color("b9a4ff"), pl.echo_t, 14.0], ["Rebirth", Color("ff9a3d"), pl.reborn_t, 40.0]] + pl.buffs.keys().map(func(k): return [DB.POTIONS[k].name.get_slice(" ", 0), DB.POTIONS[k].col, pl.buffs[k], DB.POTIONS[k].dur]):
		if b[2] <= 0.0:
			continue
		var w := UI.body.get_string_size(b[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18
		ci.draw_rect(Rect2(bx, 104, w, 24), Color(UI.INK, 0.75))
		ci.draw_rect(Rect2(bx, 126, w * clampf(b[2] / b[3], 0.0, 1.0), 3), b[1])
		_t(ci, Vector2(bx + 9, 122), b[0], 19, b[1], UI.body, false, 0)
		bx += w + 6
	if G.director.style > 1.0:
		var rk := G.director.style_rank()
		var rc: Color = Lore.RANK_COL[rk]
		_t(ci, Vector2(mx + 8, 176), Lore.RANKS[rk], 44, rc, UI.display, false, 12)
		_bar(ci, Rect2(mx + 8, 186, 92, 6), 1.0 if rk == 5 else fmod(G.director.style, 18.0) / 18.0, rc)
	# minimap
	var c := _map_c()
	ci.draw_circle(c, 74, Color(UI.INK, 0.9))
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var span := 78.0
	var pp := pl.position
	for i in 40:
		var a := i * TAU / 40.0
		var d := Vector2(cos(a), sin(a))
		pts.append(c + d * 69)
		uvs.append((Vector2(pp.x, pp.z) + d * span + Vector2(384, 384)) / 768.0)
	ci.draw_colored_polygon(pts, Color.WHITE, uvs, map_tex)
	for q: Dictionary in G.world.pois:
		var d := Vector2(q.x - pp.x, q.z - pp.z) / span * 69.0
		if d.length() < 64.0:
			_poi_dot(ci, q, c + d, 5.5)
	for e: Enemy in G.director.enemies:
		var d := Vector2(e.position.x - pp.x, e.position.z - pp.z) / span * 69.0
		if d.length() < 66.0 and e.awake and not e.hidden:
			ci.draw_circle(c + d, 5.0 if e.elite or e.is_boss() else 3.0, UI.BAD)
	var o := goal()
	if o != Vector3.INF:
		var d := Vector2(o.x - pp.x, o.z - pp.z) / span * 69.0
		ci.draw_circle(c + d.limit_length(68.0), 6.5, UI.INK)
		ci.draw_circle(c + d.limit_length(68.0), 5.0, UI.GOLD)
	var f := Vector2(pl.face.x, pl.face.z).normalized()
	ci.draw_colored_polygon(PackedVector2Array([c + f * 9, c - f * 6 + f.orthogonal() * 6, c - f * 6 - f.orthogonal() * 6]), Color.WHITE)
	ci.draw_arc(c, 71, 0, TAU, 56, DB.REGION_COLOR[maxi(G.director.region, 0)], 4.0, true)
	# book button
	var b := _book_c()
	ci.draw_circle(b, 32, Color(UI.INK, 0.8))
	ci.draw_rect(Rect2(b.x - 15, b.y - 12, 14, 23), UI.TEXT)
	ci.draw_rect(Rect2(b.x + 1, b.y - 12, 14, 23), UI.TEXT)
	for i in 3:
		ci.draw_line(b + Vector2(-12, -6 + i * 6), b + Vector2(-4, -6 + i * 6), UI.INK, 2)
	if _news():
		ci.draw_circle(b + Vector2(23, -23), 8, UI.GOLD)
	# boss bar, event or goal
	var bs := G.director.boss
	if bs and is_instance_valid(bs):
		var w := minf(S.x * 0.36, 460.0)
		var r := Rect2(S.x / 2 - w / 2, 44, w, 16)
		_t(ci, Vector2(S.x / 2, 34), bs.def.name, 27, UI.TEXT, UI.display)
		_bar(ci, r, bs.hp / bs.max_hp, bs.def.col.lerp(Color.WHITE, bs.heat * 0.5))
		var parts: int = bs.def.get("phases", 3)
		for i in range(1, parts):
			ci.draw_rect(Rect2(r.position.x + w * i / parts - 1.5, r.position.y, 3, r.size.y), UI.INK)
		if bs.locks.is_empty():
			_bar(ci, Rect2(r.position.x, 64, w, 5), 1.0 if bs.broken_t > 0.0 else bs.poise / bs.poise_max, Color("ffe27a") if bs.broken_t <= 0.0 else Color.WHITE)
		else:
			_bar(ci, Rect2(r.position.x, 66, w, 6), bs.seal_t / (9.0 + bs.lock_max * 2.6), Color("ffe27a"))
	elif not G.director.trial_b.is_empty():
		_t(ci, Vector2(S.x / 2, 38), "Hold the beacon", 26, UI.GOLD, UI.display)
		for i in 3:
			ci.draw_circle(Vector2(S.x / 2 - 24 + i * 24, 58), 7, UI.GOLD if i < G.director.trial_b.wave else Color(UI.INK, 0.8))
	elif not G.director.event.is_empty():
		var ev: Dictionary = G.director.event
		_t(ci, Vector2(S.x / 2, 38), ev.text, 24, ev.col)
		var extra := ""
		if ev.k == "starfall":
			extra = "%d of 8   " % ev.got
		elif ev.k == "race":
			extra = "%d of %d   " % [ev.i, ev.path.size()]
		elif ev.has("note"):
			extra = ev.note + "   "
		_t(ci, Vector2(S.x / 2, 66), "%s%d s" % [extra, ceili(ev.t)], 22, UI.BAD if ev.t < 6.0 else UI.TEXT)
	elif G.director.rift_on:
		_t(ci, Vector2(S.x / 2, 38), "Floor %d" % G.director.floor_n, 27, Color("ff5d8f"), UI.display)
		if G.director.room.get("t", 0.0) > 0.0:
			_t(ci, Vector2(S.x / 2, 66), "%s   %d s" % [Lore.ROOMS[G.director.room.k].name, ceili(G.director.room.t)], 22, UI.TEXT)
	elif P.tutorial < 3:
		var tx := G.director.tutorial_text()
		var w := UI.heavy.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 48
		ci.draw_style_box(UI.box(Color(UI.INK, 0.86), UI.GOLD, 12, 2), Rect2(S.x / 2 - w / 2, 112, w, 56))
		_t(ci, Vector2(S.x / 2, 149), tx, 27, UI.TEXT, null, true, 0)
		_paint_lesson(ci)
	else:
		var o2 := P.objective()
		_t(ci, Vector2(S.x / 2, 38), o2.text, 22, UI.GOLD)
		if o2.w != G.world.wid:
			_t(ci, Vector2(S.x / 2, 62), "Through the gate, in %s" % DB.WORLDS[o2.w].name, 19, UI.DIM)
		elif G.director.omen != "":
			_t(ci, Vector2(S.x / 2, 62), Lore.OMENS[G.director.omen].name, 21, Lore.OMENS[G.director.omen].col)
	if time_fx > 0.0:
		ci.draw_rect(Rect2(0, S.y - 5, S.x * time_fx / time_max, 5), Color("b9c4ff"))
		ci.draw_rect(Rect2(Vector2.ZERO, S), Color(0.45, 0.5, 1.0, 0.10))
	if hurt_a > 0.0 or pl.hp < P.max_hp() * 0.28:
		var a := maxf(hurt_a * 0.5, 0.16 + 0.08 * sin(G.now * 5.0) if pl.hp < P.max_hp() * 0.28 else 0.0)
		for i in 5:
			ci.draw_rect(Rect2(Vector2.ONE * i * 9, S - Vector2.ONE * i * 18), Color(0.9, 0.1, 0.12, a * (1.0 - i / 5.0)), false, 10.0)
	if _fps_show:
		_t(ci, Vector2(S.x / 2, S.y - 84), "%d fps  q%d  %.2f" % [int(G.main.fps), G.main.quality, G.main._scale_3d], 20, UI.GOOD)


func _paint_lesson(ci: Control) -> void:
	var k := fmod(Time.get_ticks_msec() / 1400.0, 1.0)
	if P.tutorial == 0:
		var c := Vector2(S.x * 0.17, S.y * 0.68)
		ci.draw_arc(c, 62, 0, TAU, 40, Color(1, 1, 1, 0.35), 4.0, true)
		ci.draw_circle(c + Vector2(cos(k * TAU), sin(k * TAU)) * 34, 24, Color(1, 1, 1, 0.6))
	elif P.tutorial == 1:
		var a := Vector2(S.x * 0.60, S.y * 0.66)
		var b := Vector2(S.x * 0.80, S.y * 0.42)
		ci.draw_line(a, a.lerp(b, k), Color(DB.SPELLS.ember.color, 1.0 - k * 0.6), 12.0, true)
		ci.draw_circle(a.lerp(b, k), 22, Color(1, 1, 1, 0.75))


func _news() -> bool:
	for id in P.spells:
		if int(P.spells[id].lv) < P.spell_cap() and P.essence >= DB.upgrade_cost(int(P.spells[id].lv)):
			return true
	return false


func _poi_dot(ci: Control, q: Dictionary, p: Vector2, r: float) -> void:
	match q.kind:
		"shrine":
			var got := P.spells.has(q.spell)
			ci.draw_circle(p, r + 2, UI.INK)
			ci.draw_circle(p, r, Color(DB.SPELLS[q.spell].color, 0.45 if got else 1.0))
		"waystone":
			ci.draw_circle(p, r + 2, UI.INK)
			ci.draw_circle(p, r, UI.GOLD if q.id in P.waystones else Color(0.6, 0.6, 0.55))
			ci.draw_circle(p, r * 0.45, UI.INK)
		"boss":
			var a := Color(0.5, 0.5, 0.5) if q.boss in P.bosses else UI.BAD
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.5), p + Vector2(r * 1.4, r), p + Vector2(-r * 1.4, r)]), UI.INK)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, r * 0.7), p + Vector2(-r, r * 0.7)]), a)
		"chest":
			if not q.id in P.chests:
				ci.draw_rect(Rect2(p - Vector2(r, r * 0.8), Vector2(r * 2, r * 1.6)), UI.INK)
				ci.draw_rect(Rect2(p - Vector2(r, r * 0.8) * 0.7, Vector2(r * 2, r * 1.6) * 0.7), Color("e0a04a"))
		"runes":
			if not q.id in P.runes:
				for i in 4:
					ci.draw_circle(p + Vector2.from_angle(i * PI / 2) * r * 0.8, r * 0.4, Color("8ff2ff"))
		"camp":
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, r * 0.7), p + Vector2(-r, r * 0.7)]), Color("c86a4a"))
		"beacon":
			var on := G.director.beacon_key(q) in P.beacons
			ci.draw_circle(p, r + 2, UI.INK)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.75, r * 0.7), p + Vector2(-r * 0.75, r * 0.7)]), UI.GOLD if on else Color(0.75, 0.55, 0.45))
		"nest":
			if not q.id in P.nests:
				ci.draw_circle(p, r + 1, UI.INK)
				ci.draw_circle(p, r * 0.75, Color("d8ffb0"))
		"smith", "keeper", "board", "gate", "skygate", "brewer", "tamer", "scribe", "outfitter":
			ci.draw_circle(p, r * 0.8, UI.INK)
			ci.draw_circle(p, r * 0.55, UI.TEXT)


func _paint_strip(ci: Control) -> void:
	for s in _strip():
		var id: String = s[0]
		var c: Vector2 = s[1]
		var r: float = minf(s[2] - 2.0, 26.0)
		var d: Dictionary = DB.SPELLS[id]
		var st := G.spells.ready_state(id)
		ci.draw_circle(c, r, Color(UI.INK, 0.8))
		var cd: float = G.spells.cds.get(id, 0.0)
		if cd > 0.0:
			var full: float = maxf(G.spells.cooldown(id), 0.01)
			ci.draw_arc(c, r - 2, -PI / 2, -PI / 2 + TAU * (1.0 - cd / full), 28, Color(d.color, 0.6), 3.0, true)
		elif st == "":
			ci.draw_arc(c, r - 1, 0, TAU, 28, d.color, 2.5, true)
		UI.sigil(ci, id, c, r * 0.52, d.color if st == "" else Color(0.55, 0.62, 0.64, 0.7), 3.0)
		if P.inked.has(id):
			ci.draw_circle(c + Vector2(r * 0.72, -r * 0.72), 5.0, DB.INKS[P.inked[id]].col)
		if st == "hush":
			ci.draw_line(c - Vector2(r, r) * 0.6, c + Vector2(r, r) * 0.6, UI.BAD, 4.0, true)
		elif id == "recall" and G.player.echo_t > 0.0:
			ci.draw_arc(c, r + 1.0 + sin(G.now * 8.0) * 2.0, 0, TAU, 28, Color.WHITE, 3.0, true)
		elif cd > 1.0:
			_t(ci, c + Vector2(0, 8), str(ceili(cd)), 23, Color.WHITE)
		# the other half of a duet lights up while there is still time
		for du in DB.DUETS:
			if DB.DUETS[du].b == id and DB.DUETS[du].a == G.spells._last_id and G.now - G.spells._last_t < 3.0 and st == "":
				ci.draw_arc(c, r + 4.0, -PI / 2, -PI / 2 + TAU * (1.0 - (G.now - G.spells._last_t) / 3.0), 30, DB.DUETS[du].color, 4.0, true)


func _paint_controls(ci: Control) -> void:
	if joy_id != -99:
		ci.draw_arc(joy_from, 70, 0, TAU, 44, Color(1, 1, 1, 0.3), 4.0, true)
		ci.draw_circle(joy_from + (joy_at - joy_from).limit_length(62), 30, Color(1, 1, 1, 0.4))
	else:
		var c := Vector2(S.x * 0.14, S.y - 122)
		ci.draw_arc(c, 58, 0, TAU, 40, Color(1, 1, 1, 0.13), 3.0, true)
		ci.draw_circle(c, 22, Color(1, 1, 1, 0.12))
	var d := _dash_c()
	var ok := G.player.dash_n > 0
	ci.draw_circle(d, 48, Color(UI.INK, 0.72))
	ci.draw_arc(d, 46, 0, TAU, 44, Color("b6f5c9") if ok else Color(1, 1, 1, 0.2), 4.0, true)
	if not ok:
		ci.draw_arc(d, 46, -PI / 2, -PI / 2 + TAU * (1.0 - G.player.dash_cd / P.dash_time()), 44, Color("b6f5c9"), 4.0, true)
	for i in 3:
		var x := d.x - 17 + i * 13
		ci.draw_polyline(PackedVector2Array([Vector2(x - 5, d.y - 13), Vector2(x + 7, d.y), Vector2(x - 5, d.y + 13)]), Color(Color("b6f5c9") if ok else Color(0.6, 0.65, 0.65), 0.45 + i * 0.27), 5.0, true)
	if P.dash_charges() > 1:
		_t(ci, d + Vector2(34, -28), str(G.player.dash_n), 24, UI.TEXT)
	if P.level >= 3:
		var u := _surge_c()
		var k := G.player.surge / 100.0
		var full := k >= 1.0
		var pulse := 1.0 + (sin(G.now * 7.0) * 0.06 if full else 0.0)
		ci.draw_circle(u, 38 * pulse, Color(UI.INK, 0.72) if not full else Color(UI.GOLD, 0.9))
		ci.draw_arc(u, 36 * pulse, -PI / 2, -PI / 2 + TAU * k, 40, UI.GOLD if not full else Color.WHITE, 5.0, true)
		var bolt := PackedVector2Array()
		for q in [Vector2(3, -20), Vector2(-12, 3), Vector2(-2, 3), Vector2(-4, 20), Vector2(12, -4), Vector2(2, -4)]:
			bolt.append(u + q * pulse)
		ci.draw_colored_polygon(bolt, UI.INK if full else Color(UI.GOLD, 0.35 + 0.4 * k))
	var held := int(P.potions.get(P.belt, 0))
	if held > 0:
		var u := _potion_c()
		var pc: Color = DB.POTIONS[P.belt].col
		ci.draw_circle(u, 32, Color(UI.INK, 0.72))
		ci.draw_circle(u + Vector2(0, 5), 13, pc)
		ci.draw_rect(Rect2(u.x - 5, u.y - 18, 10, 14), pc)
		ci.draw_rect(Rect2(u.x - 7, u.y - 21, 14, 5), Color("d9b98a"))
		ci.draw_circle(u + Vector2(-4, 1), 3.5, Color(1, 1, 1, 0.7))
		_t(ci, u + Vector2(24, 24), str(held), 21, UI.TEXT)
	if not G.director.action.is_empty():
		var r := _action_rect()
		ci.draw_style_box(UI.box(UI.GOLD, Color.WHITE, 14, 0), r)
		_t(ci, r.get_center() + Vector2(0, 9), G.director.action.text, 26, UI.INK, null, true, 0)


func _paint_stroke(ci: Control) -> void:
	if guide_t > 0.0:
		var c := Vector2(S.x * 0.68, S.y * 0.48)
		var a := minf(guide_t, 1.0)
		var d: Dictionary = DB.SPELLS[guide]
		UI.sigil(ci, guide, c, 110, Color(d.color, 0.2 * a), 26.0)
		UI.sigil(ci, guide, c, 110, Color(d.color, 0.9 * a), 5.0)
		var pts := Recognizer.resample(Recognizer.shape(guide), 60)
		ci.draw_circle(c + pts[int(fmod(guide_t * 0.7, 1.0) * -59) + 59] * 110, 12, Color(1, 1, 1, a))
		_t(ci, c + Vector2(0, -132), "%s: %s" % [d.name, d.draw.to_lower()], 26, Color(UI.TEXT, a))
	var s := G.main.stroke
	if s.size() > 1:
		var hot := G.main.stroke_beat
		var c := UI.GOLD if hot else Color("8fdcff")
		ci.draw_polyline(s, Color(c, 0.25), 24.0, true)
		ci.draw_polyline(s, Color(c, 0.7), 11.0, true)
		ci.draw_polyline(s, Color.WHITE, 5.0, true)
		ci.draw_circle(s[-1], 12, Color(1, 1, 1, 0.9))
	if fail_t < 0.4 and fail_pts.size() > 1:
		ci.draw_polyline(fail_pts, Color(0.75, 0.75, 0.8, 0.5 * (1.0 - fail_t / 0.4)), 6.0, true)
		if fail_text != "":
			_t(ci, Recognizer.bounds(fail_pts).get_center(), fail_text, 26, Color(UI.DIM, 1.0 - fail_t / 0.4))
	for g in ghosts:
		var k := clampf(g.t / 0.14, 0.0, 1.0)
		var o := clampf((g.t - 0.14) / 0.55, 0.0, 1.0)
		var pts := PackedVector2Array()
		var mid := Recognizer.bounds(g.to).get_center()
		for i in g.to.size():
			var q: Vector2 = g.from[i].lerp(g.to[i], k)
			pts.append(mid + (q - mid) * (1.0 + o * 0.35))
		ci.draw_polyline(pts, Color(g.col, 0.35 * (1.0 - o)), 26.0 * (1.0 + o), true)
		ci.draw_polyline(pts, Color(g.col.lightened(0.5), 1.0 - o), 7.0, true)
		var gc: Color = {"Perfect": Color("ffe27a"), "Great": Color("9ff0c0"), "Good": UI.TEXT, "Rough": UI.DIM, "Seal": Color("ffe27a")}[g.text]
		_t(ci, mid + Vector2(0, -Recognizer.bounds(g.to).size.y / 2 - 22 - o * 16), g.text, 40 if g.text == "Perfect" else 30, Color(gc, 1.0 - maxf(o - 0.5, 0.0) * 2.0), UI.display, true, 8)


func _paint_messages(ci: Control) -> void:
	if banner_t < 2.6 and P.tutorial >= 3:
		var a := clampf(banner_t * 5.0, 0, 1) * clampf((2.6 - banner_t) * 2.5, 0, 1)
		var y := S.y * 0.23 + (1.0 - clampf(banner_t * 4.0, 0, 1)) * 14.0
		_t(ci, Vector2(S.x / 2, y), banner_text, 44, Color(banner_col, a), UI.display, true, 12)
		if banner_sub != "":
			_t(ci, Vector2(S.x / 2, y + 36), banner_sub, 25, Color(UI.TEXT, a), null, true, 8)
	for i in toasts.size():
		var t: Array = toasts[i]
		var a := clampf((3.4 - t[2]) * 2.0, 0, 1) * clampf(t[2] * 6.0, 0, 1)
		_t(ci, Vector2(S.x / 2, S.y - (222 if P.deck.size() > 9 else 170) - (toasts.size() - 1 - i) * 32), t[0], 25, Color(t[1], a))
