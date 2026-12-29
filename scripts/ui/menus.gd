class_name Menus
extends Control
## Every full-screen page: title, book, map, smith, shop, level-up, gate, Rift, results.

const NEWS := 2                # bump when there is a new page for returning players

var closable := true
var _root: Control
var _tab := "spells"
var _confirm_reset := false


func close_all() -> void:
	for c in get_children():
		c.queue_free()
	_root = null


func _page(dim := 0.72) -> Control:
	close_all()
	_root = Control.new()
	_root.set_anchors_preset(PRESET_FULL_RECT)
	_root.mouse_filter = MOUSE_FILTER_STOP
	add_child(_root)
	if dim > 0.0:
		var bg := ColorRect.new()
		bg.color = Color(0.04, 0.09, 0.12, dim)
		bg.set_anchors_preset(PRESET_FULL_RECT)
		bg.mouse_filter = MOUSE_FILTER_IGNORE
		_root.add_child(bg)
	return _root


func _center(w: float, h := 0.0) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(PRESET_FULL_RECT)
	cc.mouse_filter = MOUSE_FILTER_IGNORE
	_root.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE, 16, 2, 26, 20))
	p.custom_minimum_size = Vector2(w, h)
	cc.add_child(p)
	var v := UI.vbox(12)
	p.add_child(v)
	p.pivot_offset = Vector2(w, 200) / 2
	p.scale = Vector2.ONE * 0.94
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return v


func _title(v: Container, t: String, col := UI.TEXT, size := 40) -> void:
	var l := UI.label(t, size, col, UI.display)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)


func _para(v: Container, t: String, col := UI.DIM, size := 23) -> Label:
	var l := UI.label(t, size, col, null, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return l


func open(what: String) -> void:
	closable = true
	match what:
		"pause": book(_tab)
		"spells", "satchel", "contracts", "map", "settings": book(what)
		"level": level_up()
		"arcana": arcana()
		"news": news()
		"shop": shop()
		"smith": smith()
		"gate": gate()
		"brewer": brewer()
		"tamer": tamer()
		"scribe": scribe()
		"outfitter": outfitter()
		"worlds": worlds()
		"rift": rift()


# ---------------------------------------------------------------- title
func title() -> void:
	_page(0.0)
	var m := MarginContainer.new()
	m.set_anchors_preset(PRESET_FULL_RECT)
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 90)
	m.mouse_filter = MOUSE_FILTER_IGNORE
	_root.add_child(m)
	var h := UI.hbox()
	m.add_child(h)
	h.add_child(UI.spacer())
	var v := UI.vbox(14)
	v.size_flags_horizontal = SIZE_SHRINK_END
	v.custom_minimum_size.x = 440
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var l := UI.label("Sigilwild", 104, Color("fff1cf"), UI.display)
	l.add_theme_color_override("font_outline_color", Color(UI.INK, 0.8))
	l.add_theme_constant_override("outline_size", 18)
	v.add_child(l)
	var s := UI.label("Draw the sigil. Keep the beat.\nTake the island back.", 27, UI.TEXT)
	s.add_theme_color_override("font_outline_color", Color(UI.INK, 0.8))
	s.add_theme_constant_override("outline_size", 9)
	v.add_child(s)
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	v.add_child(gap)
	if P.started:
		v.add_child(UI.button("Continue, level %d" % P.level, func(): _go(false), true))
		var row := UI.hbox(14)
		v.add_child(row)
		for b in [UI.button("New game", func(): _new_confirm()), UI.button("Use save code", func(): load_code())]:
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			row.add_child(b)
	else:
		v.add_child(UI.button("Play", func(): _go(true), true))
		v.add_child(UI.button("Use save code", func(): load_code()))


# ---------------------------------------------------------------- save codes
## On the web these open a real HTML box, because phones only allow copy and paste there.
func copy_code() -> void:
	P.save_game()
	var code := P.to_code()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.swSave.show('%s')" % code, true)
		return
	DisplayServer.clipboard_set(code)
	G.hud.banner("Save code copied", "Paste it on your other device", UI.GOLD)


var _code_cb: JavaScriptObject


func load_code() -> void:
	if OS.has_feature("web"):
		_code_cb = JavaScriptBridge.create_callback(func(a: Array): _code_sent.call_deferred(str(a[0]), bool(a[1])))
		JavaScriptBridge.get_interface("swSave").ask(_code_cb)
		return
	var d := P.read_code(DisplayServer.clipboard_get())
	_page(0.6)
	var v := _center(560)
	_title(v, "Use save code")
	_para(v, "Copy a save code first, then come back here." if d.is_empty() else _code_info(d))
	if not d.is_empty():
		v.add_child(UI.button("Use this save", func(): _use(d), true))
	v.add_child(UI.button("Back", func(): title()))


func _code_info(d: Dictionary) -> String:
	var s := "Level %d wizard with %d spells." % [int(d.get("level", 1)), d.get("spells", {}).size()]
	return s + (" This replaces the level %d wizard on this device." % P.level if P.started else "")


func _code_sent(code: String, sure: bool) -> void:
	var d := P.read_code(code)
	if d.is_empty():
		JavaScriptBridge.eval("window.swSave.reply(false, 'That code is incomplete. Copy the whole thing and try again.')", true)
	elif not sure:
		JavaScriptBridge.eval("window.swSave.reply(true, '%s')" % _code_info(d), true)
	else:
		JavaScriptBridge.eval("window.swSave.close()", true)
		_use(d)


func _use(d: Dictionary) -> void:
	P.use_save(d)
	to_title()


func to_title() -> void:
	G.director.reset()
	G.spells.clear()
	G.main.show_home()
	G.main.state = "title"
	Sfx.music("title")
	title()


func _new_confirm() -> void:
	_page(0.6)
	var v := _center(520)
	_title(v, "Start over?")
	_para(v, "Your level %d wizard and everything they found will be gone." % P.level)
	var h := UI.hbox()
	v.add_child(h)
	for b in [UI.button("Keep my wizard", func(): title(), true), UI.button("Start over", func(): _go(true))]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(b)


func _go(fresh: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.swFull && window.swFull()", true)
	G.main.start(fresh)


# ---------------------------------------------------------------- the book
func book(tab: String) -> void:
	_tab = tab
	_page()
	var m := MarginContainer.new()
	m.set_anchors_preset(PRESET_FULL_RECT)
	for s in [["left", 36], ["right", 36], ["top", 18], ["bottom", 18]]:
		m.add_theme_constant_override("margin_" + s[0], s[1])
	m.mouse_filter = MOUSE_FILTER_IGNORE
	_root.add_child(m)
	var h := UI.hbox(14)
	m.add_child(h)
	var rail := UI.vbox(8)
	rail.size_flags_horizontal = SIZE_FILL
	rail.custom_minimum_size.x = 176
	h.add_child(rail)
	rail.add_child(UI.button("Back", func(): G.hud.resume(), true))
	for t in [["spells", "Spells"], ["satchel", "Satchel"], ["contracts", "Contracts"], ["map", "Map"], ["settings", "Settings"]]:
		var b := UI.button(t[1], func(): book(t[0]))
		if t[0] == tab:
			b.add_theme_stylebox_override("normal", UI.box(UI.PANEL, UI.GOLD, 10, 2, 16, 10))
			b.add_theme_color_override("font_color", UI.GOLD)
		rail.add_child(b)
	rail.add_child(UI.spacer())
	var purse := UI.vbox(2)
	purse.add_child(UI.label("%d gold" % P.gold, 23, UI.GOLD))
	purse.add_child(UI.label("%d essence" % P.essence, 23, UI.BLUE))
	rail.add_child(purse)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE, 14, 2, 18, 14))
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(p)
	call("_tab_" + tab, p)


func _tab_spells(p: Control) -> void:
	var v := UI.vbox(10)
	p.add_child(UI.scroll(v))
	var cap := P.spell_cap()
	if P.spells.size() > DB.DECK or P.deck.size() < P.spells.size():
		v.add_child(UI.label("%d of %d sigils in hand. Only sigils in hand can be drawn." % [P.deck.size(), DB.DECK], 22, UI.GOLD, null, true))
	for id in DB.SPELL_ORDER:
		var s: Dictionary = DB.SPELLS[id]
		var got := P.spells.has(id)
		var held = id in P.deck
		var c := UI.card(UI.CARD, s.color.darkened(0.3), 2 if held else 0)
		v.add_child(c)
		var h := UI.hbox(16)
		c.add_child(h)
		h.add_child(Icon.make("sigil", id, s.color, 76, not got))
		var t := UI.vbox(2)
		h.add_child(t)
		var lv := int(P.spells[id].lv) if got else 0
		t.add_child(UI.label(s.name + ("   level %d" % lv if got else ""), 27, s.color if got else UI.DIM, UI.display))
		if got:
			t.add_child(UI.label("%s. %s" % [s.draw, s.desc], 21, UI.TEXT, null, true))
			if P.inked.has(id):
				var ink: Dictionary = DB.INKS[P.inked[id]]
				t.add_child(UI.label("%s: %s" % [ink.name, ink.desc], 20, ink.col, null, true))
			if Lore.FORMS.has(id):
				_forms(t, id)
			var side := UI.vbox(6)
			side.size_flags_horizontal = SIZE_SHRINK_END
			side.alignment = BoxContainer.ALIGNMENT_CENTER
			h.add_child(side)
			if lv < cap:
				t.add_child(UI.label("Next: %s" % (s.ups[lv] if lv < 5 else "16% more power"), 20, UI.GOOD, null, true))
				var cost := DB.upgrade_cost(lv)
				var b := UI.button("%d essence" % cost, func():
					P.essence -= cost
					P.spells[id].lv = lv + 1
					Sfx.play("level")
					P.save_game()
					_refresh_keep("spells"), P.essence >= cost, 168)
				b.disabled = P.essence < cost
				side.add_child(b)
			else:
				side.add_child(UI.label("Mastered", 23, UI.GOLD))
			if id != "ember" and P.spells.size() > 4:
				var d := UI.button("Put away" if held else "Take in hand", func():
					if held:
						P.rest_spell(id)
					elif not P.ready_spell(id):
						Sfx.play("fizzle")
						return
					P.save_game()
					_refresh_keep("spells"), false, 168)
				d.disabled = not held and P.deck.size() >= DB.DECK
				side.add_child(d)
		else:
			var where := ""
			if id in DB.GRAND:
				for b in DB.BOSSES:
					if DB.BOSSES[b].get("teaches", "") == id:
						where = "Grand spell. Defeat %s, then pass the Master Trial" % DB.BOSSES[b].name
			else:
				where = "Learn it at a shrine in %s" % DB.REGIONS[DB.SPELL_REGION[id]]
			t.add_child(UI.label(where, 21, UI.DIM, null, true))
	v.add_child(UI.label("Duets, %d of %d found" % [P.duets.size(), DB.DUETS.size()], 30, UI.TEXT, UI.display))
	v.add_child(UI.label("Some spells answer each other. Draw the second within three seconds of the first.", 21, UI.DIM, null, true))
	for d in DB.DUETS:
		var u: Dictionary = DB.DUETS[d]
		var known = d in P.duets
		var pair := "%s, then %s" % [DB.SPELLS[u.a].name, DB.SPELLS[u.b].name if known or P.spells.has(u.a) else "???"]
		v.add_child(UI.label("%s: %s%s" % [u.name if known else "???", pair, ". " + u.desc if known else ""], 21, u.color if known else UI.DIM, null, true))
	v.add_child(UI.label("Reactions", 30, UI.TEXT, UI.display))
	for r in DB.REACTIONS:
		var d: Dictionary = DB.REACTIONS[r]
		var known = r in P.reactions
		v.add_child(UI.label("%s: %s" % [d.name if known else "???", d.hint], 21, d.color if known else UI.DIM, null, true))


## The other ways a spell can be cast.
func _forms(t: Container, id: String) -> void:
	var col: Color = DB.SPELLS[id].color
	if int(P.spells[id].lv) < Lore.FORM_LEVEL:
		t.add_child(UI.label("Two other forms open at level %d" % Lore.FORM_LEVEL, 20, UI.DIM, null, true))
		return
	var now: String = P.forms.get(id, "")
	t.add_child(UI.label(Lore.FORMS[id][now].desc if now != "" else "Cast it another way:", 20, UI.GOLD, null, true))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	t.add_child(row)
	for f in [""] + Lore.FORMS[id].keys():
		var b := UI.button(Lore.FORMS[id][f].name if f != "" else "Plain", func():
			if f == "":
				P.forms.erase(id)
			else:
				P.forms[id] = f
			P.save_game()
			_refresh_keep("spells"))
		if f == now:
			b.add_theme_stylebox_override("normal", UI.box(UI.PANEL, col, 10, 2, 16, 10))
			b.add_theme_color_override("font_color", col)
		row.add_child(b)


func _refresh_keep(tab: String) -> void:
	var y := 0
	for s in _root.find_children("*", "ScrollContainer", true, false):
		y = s.scroll_vertical
	book(tab)
	await get_tree().process_frame
	if _root:
		for s in _root.find_children("*", "ScrollContainer", true, false):
			s.scroll_vertical = y


func _tab_satchel(p: Control) -> void:
	var v := UI.vbox(12)
	p.add_child(UI.scroll(v))
	var top := UI.hbox(14)
	v.add_child(top)
	var st: Dictionary = DB.STAVES[P.staff]
	top.add_child(Icon.make("staff", P.staff, st.col, 72))
	var tv := UI.vbox(2)
	top.add_child(tv)
	tv.add_child(UI.label("%s +%d" % [st.name, P.staff_lv() - 1], 27, st.col, UI.display))
	tv.add_child(UI.label(st.desc, 21, UI.TEXT, null, true))
	tv.add_child(UI.label("%s. Robe +%d   Hat +%d   Boots +%d.  Upgrade these at the smith in Lanternrest." % [DB.OUTFITS[P.outfit].name, P.gear.robe, P.gear.hat, P.gear.boots], 20, UI.DIM, null, true))
	if P.pet != "":
		var pd: Dictionary = DB.PETS[P.pet]
		var pr := UI.hbox(14)
		v.add_child(pr)
		pr.add_child(Icon.make("pet", P.pet, pd.col, 60))
		var pv := UI.vbox(0)
		pr.add_child(pv)
		pv.add_child(UI.label("%s, level %d" % [pd.name, P.pet_lv()], 24, pd.col))
		pv.add_child(UI.label(pd.desc, 20, UI.TEXT, null, true))
	if P.potions.values().any(func(n): return int(n) > 0):
		v.add_child(UI.label("Potions. Tap one to put it on your belt.", 22, UI.DIM, null, true))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 8)
		v.add_child(row)
		for id in DB.POTIONS:
			var n := int(P.potions.get(id, 0))
			if n > 0:
				var b := UI.button("%s x%d" % [DB.POTIONS[id].name, n], func():
					P.belt = id
					_refresh_keep("satchel"), P.belt == id)
				row.add_child(b)
	v.add_child(UI.label("Damage x%.2f    Crit %d%%    Speed %.1f    Mana %.1f per second" % [P.power(), int(P.crit() * 100), P.speed(), P.mana_regen()], 21, UI.GOLD, null, true))
	v.add_child(UI.label("Relics, %d of %d worn" % [P.equipped.size(), P.relic_slots()], 28, UI.TEXT, UI.display))
	if P.relics.is_empty():
		v.add_child(UI.label("None yet. Chests, rune circles, camps and bosses hold them.", 22, UI.DIM, null, true))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	g.mouse_filter = MOUSE_FILTER_PASS
	v.add_child(g)
	for id in P.relics:
		var d: Dictionary = DB.RELICS[id]
		var on = id in P.equipped
		var b := UI.button("", func():
			if id in P.equipped:
				P.equipped.erase(id)
			elif P.equipped.size() < P.relic_slots():
				P.equipped.append(id)
			else:
				Sfx.play("fizzle")
				return
			_refresh_keep("satchel"))
		b.custom_minimum_size = Vector2(0, 92)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		if on:
			b.add_theme_stylebox_override("normal", UI.box(UI.CARD, d.col, 10, 2))
		g.add_child(b)
		var h := UI.hbox(10)
		h.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
		h.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(h)
		h.add_child(Icon.make("relic", id, d.col, 56))
		var t := UI.vbox(0)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(t)
		t.add_child(UI.label(d.name + ("  (worn)" if on else ""), 22, d.col))
		t.add_child(UI.label(d.desc, 18, UI.TEXT, null, true))
	if not P.arcana.is_empty():
		v.add_child(UI.label("Arcana", 28, UI.TEXT, UI.display))
		for id in P.arcana:
			v.add_child(UI.label("%s: %s" % [Lore.ARCANA[id].name, Lore.ARCANA[id].desc], 21, Lore.ARCANA[id].col, null, true))
		var cost := 100 + P.level * 20
		var b := UI.button("Forget them all and choose again: %d essence" % cost, func():
			P.essence -= cost
			P.arcana.clear()
			P.arcana_wait = 0.0
			G.player.resize()
			P.save_game()
			G.hud.resume())
		b.disabled = P.essence < cost
		v.add_child(b)
	if not P.boons.is_empty():
		v.add_child(UI.label("Boons", 28, UI.TEXT, UI.display))
		for id in P.boons:
			var d: Dictionary = DB.BOONS[id]
			v.add_child(UI.label("%s%s: %s" % [d.name, " x%d" % P.boon(id) if P.boon(id) > 1 else "", d.desc], 21, d.col, null, true))


func _tab_contracts(p: Control) -> void:
	var v := UI.vbox(12)
	p.add_child(UI.scroll(v))
	var reg := G.director.region
	if reg >= 0 and reg != 5:
		v.add_child(UI.label("Deeds in %s, %d of %d" % [DB.REGIONS[reg], mini(P.deeds_done(reg), P.deeds_need(reg)), P.deeds_need(reg)], 28, DB.REGION_COLOR[reg], UI.display))
		v.add_child(UI.label("Do any %d kinds here before its ruler can be woken." % P.deeds_need(reg), 22, UI.DIM, null, true))
		for k in Lore.DEEDS:
			var done := P.deed_done(reg, k)
			v.add_child(UI.label("%s   %s" % [Lore.DEEDS[k].t, "Done" if done else "%d of %d" % [P.deed_count(reg, k), Lore.DEEDS[k].n]], 22, UI.GOOD if done else UI.TEXT, null, true))
	v.add_child(UI.label("Contracts", 28, UI.TEXT, UI.display))
	v.add_child(UI.label("Contracts pay out the moment you finish them. A new one takes its place.", 22, UI.DIM, null, true))
	if P.contracts.is_empty():
		v.add_child(UI.label("Finish the first lesson to get your first contracts.", 23))
	for c in P.contracts:
		var k := UI.card()
		v.add_child(k)
		var b := UI.vbox(6)
		k.add_child(b)
		b.add_child(UI.label(c.text, 26, UI.TEXT, UI.heavy))
		var bar := ProgressBar.new()
		bar.max_value = int(c.n)
		bar.value = int(c.p)
		bar.show_percentage = false
		bar.custom_minimum_size.y = 12
		bar.add_theme_stylebox_override("background", UI.box(UI.INK, UI.INK, 5, 0, 0, 0))
		bar.add_theme_stylebox_override("fill", UI.box(UI.GOLD, UI.GOLD, 5, 0, 0, 0))
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(bar)
		b.add_child(UI.label("%d of %d.  Pays %d gold and %d essence" % [int(c.p), int(c.n), int(c.gold), int(c.essence)], 21, UI.DIM))
	var s: Dictionary = P.stats
	v.add_child(UI.label("So far", 28, UI.TEXT, UI.display))
	v.add_child(UI.label("%d perfect dodges, %d breaks, %d surges, %d of %d familiars, %d of %d relics, %d of %d rulers defeated." % [s.dodges, s.breaks, s.surges, P.pets.size(), DB.PETS.size(), P.relics.size(), DB.RELICS.size(), P.bosses.size(), DB.BOSSES.size()], 22, UI.DIM, null, true))
	v.add_child(UI.label("%d contracts, %d monsters, %d perfect sigils, %d parries, best Resonance x%d, Rift floor %d, %d events, %d falls. %d h %d min." % [P.contracts_done, s.kills, s.perfects, s.parries, s.best_chain, s.rift_best, s.events, s.deaths, int(s.time) / 3600, int(s.time) / 60 % 60], 22, UI.DIM, null, true))


class MapView extends Control:
	func _draw() -> void:
		var r := Rect2((size.x - size.y) / 2.0, 0, size.y, size.y)
		draw_texture_rect(G.hud.map_tex, r, false)
		var c := r.size.x / 24.0
		for z in 24:
			for x in 24:
				if P.explored[z * 24 + x] == 0:
					draw_rect(Rect2(r.position + Vector2(x, z) * c, Vector2(c + 0.6, c + 0.6)), Color(0.06, 0.12, 0.15, 0.93))
		for q: Dictionary in G.world.pois:
			var cell := clampi(int((q.z + 384.0) / 32.0), 0, 23) * 24 + clampi(int((q.x + 384.0) / 32.0), 0, 23)
			if P.explored[cell] == 1 and q.kind != "arena":
				G.hud._poi_dot(self, q, r.position + (Vector2(q.x, q.z) + Vector2(384, 384)) / 768.0 * r.size.x, 6.0)
		var g := G.hud.goal()
		if g != Vector3.INF:
			var p := r.position + (Vector2(g.x, g.z) + Vector2(384, 384)) / 768.0 * r.size.x
			draw_arc(p, 13, 0, TAU, 28, UI.GOLD, 3.0, true)
		var pp := r.position + (Vector2(G.player.position.x, G.player.position.z) + Vector2(384, 384)) / 768.0 * r.size.x
		draw_circle(pp, 8, UI.INK)
		draw_circle(pp, 6, Color.WHITE)
		draw_rect(r, UI.LINE, false, 2.0)


func _tab_map(p: Control) -> void:
	var h := UI.hbox(14)
	p.add_child(h)
	var mv := MapView.new()
	mv.size_flags_horizontal = SIZE_EXPAND_FILL
	mv.size_flags_vertical = SIZE_EXPAND_FILL
	mv.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(mv)
	var v := UI.vbox(8)
	v.add_child(UI.label(DB.WORLDS[G.world.wid].name, 28, DB.WORLDS[G.world.wid].col, UI.display))
	var stuck := G.director.in_combat() or G.director.boss != null
	if stuck:
		v.add_child(UI.label("You can't travel in a fight.", 21, UI.BAD, null, true))
	for q: Dictionary in G.world.pois:
		if q.kind == "waystone" and q.id in P.waystones:
			var b := UI.button(q.name, func():
				G.hud.resume()
				if G.director.rift_on:
					G.director.reset()
				P.home = Vector3(q.x, 0, q.z + 3.0)
				G.main.warp(P.home))
			b.disabled = stuck
			v.add_child(b)
	for w in DB.WORLDS.size():
		if w != G.world.wid and P.world_open(w):
			var b := UI.button(DB.WORLDS[w].name, func():
				G.hud.resume()
				if G.director.rift_on:
					G.director.reset()
				G.main.travel(w))
			b.add_theme_color_override("font_color", DB.WORLDS[w].col)
			b.disabled = stuck
			v.add_child(b)
	v.add_child(UI.label("Red triangles are bosses, coloured dots are shrines, blue rings are rune circles, brown boxes are chests, green dots are nests, and orange flames are beacons.", 19, UI.DIM, null, true))
	var sc := UI.scroll(v)
	sc.size_flags_horizontal = SIZE_FILL
	sc.custom_minimum_size.x = 260
	h.add_child(sc)


func _tab_settings(p: Control) -> void:
	var v := UI.vbox(14)
	p.add_child(UI.scroll(v))
	for s in [["sound", "Sound"], ["music", "Music"]]:
		var h := UI.hbox()
		v.add_child(h)
		var l := UI.label(s[1], 25)
		l.custom_minimum_size.x = 150
		h.add_child(l)
		for k in [["Off", 0.0], ["Low", 0.35], ["Medium", 0.7], ["Loud", 1.0]]:
			var on: bool = absf(P.settings[s[0]] - k[1]) < 0.16
			var b := UI.button(k[0], func():
				P.settings[s[0]] = k[1]
				P.save_game()
				book("settings"), on, 118)
			h.add_child(b)
	var h2 := UI.hbox()
	v.add_child(h2)
	var l2 := UI.label("Graphics", 25)
	l2.custom_minimum_size.x = 150
	h2.add_child(l2)
	for q in ["auto", "low", "medium", "high"]:
		h2.add_child(UI.button(q.capitalize(), func():
			P.settings.quality = q
			G.main.apply_quality()
			P.save_game()
			book("settings"), P.settings.quality == q, 118))
	var h3 := UI.hbox()
	v.add_child(h3)
	var l3 := UI.label("Screen shake", 25)
	l3.custom_minimum_size.x = 150
	h3.add_child(l3)
	for o in [["On", true], ["Off", false]]:
		h3.add_child(UI.button(o[0], func():
			P.settings.shake = o[1]
			P.save_game()
			book("settings"), P.settings.shake == o[1], 118))
	var h4 := UI.hbox()
	v.add_child(h4)
	var l4 := UI.label("Cutscenes", 25)
	l4.custom_minimum_size.x = 150
	h4.add_child(l4)
	for o in [["On", true], ["Off", false]]:
		h4.add_child(UI.button(o[0], func():
			P.settings.cutscenes = o[1]
			P.save_game()
			book("settings"), P.settings.cutscenes == o[1], 118))
	if G.director.rift_on:
		v.add_child(UI.button("Leave the Rift", func():
			G.hud.resume()
			G.director.leave_rift()))
	v.add_child(UI.button("Save and return to title", func():
		P.save_game()
		to_title()))
	v.add_child(UI.button("Copy save code", func(): copy_code()))
	v.add_child(UI.label("Playing on another device? Copy your code, open the game there and choose Use save code on the title screen.", 21, UI.DIM, null, true))
	v.add_child(UI.label("Keyboard: WASD to walk, mouse to draw, F or right click to parry, Space to dash, R for Surge, Q to drink, E to interact, M for map.", 21, UI.DIM, null, true))


# ---------------------------------------------------------------- rewards
func _choice(title_t: String, sub: String, opts: Array, pick: Callable) -> void:
	closable = false
	_page()
	var cc := CenterContainer.new()
	cc.set_anchors_preset(PRESET_FULL_RECT)
	cc.mouse_filter = MOUSE_FILTER_IGNORE
	_root.add_child(cc)
	var v := UI.vbox(16)
	cc.add_child(v)
	_title(v, title_t, UI.GOLD, 48)
	_para(v, sub, UI.TEXT, 24)
	var h := UI.hbox(16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	for i in opts.size():
		var o: Dictionary = opts[i]
		var b := UI.button("", func(): pick.call(o.id))
		b.custom_minimum_size = Vector2(268, 268)
		b.add_theme_stylebox_override("normal", UI.box(UI.PANEL, o.col.darkened(0.25), 16, 2))
		b.add_theme_stylebox_override("hover", UI.box(UI.CARD, o.col, 16, 3))
		h.add_child(b)
		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		for s in ["left", "right", "top", "bottom"]:
			m.add_theme_constant_override("margin_" + s, 16)
		m.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(m)
		var c := UI.vbox(8)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		m.add_child(c)
		var ic := Icon.make(o.icon, o.id, o.col, 72)
		ic.size_flags_horizontal = SIZE_SHRINK_CENTER
		c.add_child(ic)
		_title(c, o.name, o.col, 29)
		_para(c, o.desc, UI.TEXT, 21)
		b.modulate.a = 0.0
		create_tween().tween_property(b, "modulate:a", 1.0, 0.2).set_delay(0.08 * i)


func level_up() -> void:
	var opts := []
	for id in P.roll_boons():
		var d: Dictionary = DB.BOONS[id]
		opts.append({"id": id, "name": d.name, "desc": d.desc + (" (have %d)" % P.boon(id) if P.boon(id) > 0 else ""), "col": d.col, "icon": "boon"})
	if opts.is_empty():
		P.pending_levels = 0
		G.hud.resume()
		return
	_choice("Level %d" % (P.level - P.pending_levels + 1), "Choose one. It stays with you.", opts, func(id):
		P.take_boon(id)
		Sfx.play("level")
		G.player.mana = P.max_mana()
		G.hud.resume())


func arcana() -> void:
	var opts := []
	for id in P.roll_arcana():
		var d: Dictionary = Lore.ARCANA[id]
		opts.append({"id": id, "name": d.name, "desc": d.desc, "col": d.col, "icon": "boon"})
	_choice("Arcana", "This one changes the rules. %d of %d." % [P.arcana.size() + 1, Lore.ARCANA_MAX], opts, func(id):
		P.arcana.append(id)
		P.arcana_wait = 40.0
		if id == "pack" and G.director.pet:
			G.director.pet.rig.scale = Vector3.ONE * 2.5
		G.player.resize()
		G.player.refill()
		Sfx.play("learn")
		P.save_game()
		G.hud.resume())


func news() -> void:
	closable = false
	_page()
	var v := _center(860)
	_title(v, "The island has changed", UI.GOLD, 42)
	for l in ["Rulers now arrive, and fall, in style. New staves, spells and worlds get their moment too. Tap to skip, or turn cutscenes off in Settings.",
			"The home island's monsters, its rulers and every staff have been sculpted anew.",
			"Arcana: every 5 levels, pick a power that changes the rules. Yours are waiting.",
			"Spell forms: eleven spells can now be cast two other ways. Look in the book.",
			"The Rift has doors, new rooms, and blessings that stack until you leave.",
			"Omens change the whole world for a while. New events, a rival, and whatever kills you will be back.",
			"Mix your spells to raise your style rank. It adds damage and pays gold.",
			"New rulers wait until you've done deeds in their land. Beaten ones can be fought again as Nightmares."]:
		v.add_child(UI.label(l, 22, UI.TEXT, null, true))
	v.add_child(UI.button("Show me", func():
		P.news = NEWS
		P.save_game()
		G.hud.resume(), true))


func relic_card(id: String) -> void:
	closable = false
	_page()
	var d: Dictionary = DB.RELICS[id]
	var v := _center(500)
	_para(v, "You found a relic", UI.DIM)
	var ic := Icon.make("relic", id, d.col, 110)
	ic.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(ic)
	_title(v, d.name, d.col)
	_para(v, d.desc, UI.TEXT, 25)
	if not id in P.equipped:
		_para(v, "All your slots are full. Swap relics in the Satchel.")
	v.add_child(UI.button("Take it", func(): G.hud.resume(), true))
	Sfx.play("learn", -3.0)


func boss_card(id: String) -> void:
	closable = false
	_page()
	var d: Dictionary = DB.BOSSES[id]
	var r: Dictionary = DB.RELICS[d.relic]
	var v := _center(600)
	_title(v, "%s is defeated" % d.name if id != "unspoken" else "The word is silent", d.col, 42)
	if id == "author":
		_para(v, "The pen drops. For the first time, nobody knows what happens next.", UI.TEXT, 25)
	if id == "unspoken":
		P.finished = true
		_para(v, "The island breathes out. Every sigil you drew is still glowing somewhere.", UI.TEXT, 25)
	var h := UI.hbox(14)
	v.add_child(h)
	h.add_child(Icon.make("relic", d.relic, r.col, 78))
	var t := UI.vbox(2)
	h.add_child(t)
	t.add_child(UI.label(r.name, 27, r.col, UI.display))
	t.add_child(UI.label(r.desc, 22, UI.TEXT, null, true))
	var news := {"bramblemaw": "Your broom answers now. Keep walking out of danger and you'll ride it. The Endless Rift has opened at the village gate, and the smith has new staves.",
		"mother_mire": "Something in her pool still hums. Stand here for the Master Trial of Leviathan Tide.",
		"rimewyrm": "The ice remembers a shape. Stand here for the Master Trial of the Stone Guardian.",
		"colossus": "The sand is still hot. Stand here for the Master Trial of Dragon's Breath.",
		"hollow_king": "His crown points at a seven-point star. Stand here for the hardest trial of all.",
		"unspoken": "The Endless Rift goes as deep as you do. How far can you take it?"}
	news.merge({
		"roc_queen": "The wind is nobody's now. Stormspire's beacons are waiting across the bridge.",
		"thunderlord": "The clouds have a shape in them. Stand here for the Master Trial of the Thunderbird.",
		"glass_empress": "Beneath the broken glass, a root. Stand here for the Master Trial of the World Tree. And the gate now opens on Cinderdeep.",
		"cinderjaw": "Three mouths, all quiet. The Forgeworks are still running somewhere to the east.",
		"engine_nine": "Somebody finally pulled the brake. The Glass Throne is next.",
		"vharax": "One feather in all that ash is still warm. Stand here for the Master Trial of the Phoenix. And past the gate there is a white page.",
		"fold_wyrm": "It unfolds, and it was only ever paper. Keep following the line.",
		"archivist": "One book is out of place. Stand here for the Eclipse Trial.",
		"author": "Every world past the gate is yours. The Endless Rift remembers all of it."})
	news.unspoken = "It wasn't the only word. The gate hums with a new wind: Skyreach is open. Spells can now grow to level 10, and the smith can take your gear further."
	_para(v, news[id], UI.GOLD, 23)
	v.add_child(UI.button("Onward", func(): G.hud.resume(), true))


func death() -> void:
	closable = false
	_page(0.55)
	var v := _center(520)
	_title(v, "You fell", UI.BAD, 46)
	var rift := G.director.rift_on
	if rift:
		_para(v, "Floor %d. Your best is %d." % [G.director.floor_n, P.stats.rift_best], UI.TEXT, 25)
	else:
		_para(v, "You keep everything. " + ["Tap as the white ring closes to parry.", "Freeze it, then hit it with stone.", "Slow, clean sigils hit much harder than fast, rough ones.", "The smith can thicken your robe.", "Dash through attacks. Nothing can touch you mid-dash.", "Start your next sigil as the gold ring closes."].pick_random(), UI.TEXT, 24)
	v.add_child(UI.button("Get up", func():
		G.director.reset()
		G.spells.clear()
		if rift:
			P.home = Vector3(0, 0, -10)
		G.main.respawn(), true))


# ---------------------------------------------------------------- town
func smith() -> void:
	_page()
	var v0 := _center(1040, 520)
	var head := UI.hbox()
	v0.add_child(head)
	head.add_child(UI.label("Bram, the smith", 36, UI.TEXT, UI.display))
	head.add_child(UI.spacer())
	head.add_child(UI.label("%d gold" % P.gold, 26, UI.GOLD))
	head.add_child(UI.button("Back", func(): G.hud.resume(), true, 110))
	var h := UI.hbox(14)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	v0.add_child(h)
	var left := UI.vbox(10)
	h.add_child(UI.scroll(left))
	left.add_child(UI.label("Staves", 28, UI.TEXT, UI.display))
	for id in DB.STAVES:
		var d: Dictionary = DB.STAVES[id]
		var have := P.staves.has(id)
		var locked: bool = d.need != "" and not d.need in P.bosses
		var c := UI.card(UI.CARD, d.col if id == P.staff else UI.LINE, 2 if id == P.staff else 0)
		left.add_child(c)
		var r := UI.hbox(12)
		c.add_child(r)
		r.add_child(Icon.make("staff", id, d.col, 62, locked))
		var t := UI.vbox(0)
		r.add_child(t)
		t.add_child(UI.label(d.name + (" +%d" % (P.staves[id] - 1) if have else ""), 24, d.col if not locked else UI.DIM))
		t.add_child(UI.label(d.desc if not locked else "Defeat %s first" % DB.BOSSES[d.need].name, 19, UI.TEXT if not locked else UI.DIM, null, true))
		var b: Button
		if id == P.staff:
			var lv: int = P.staves[id]
			if lv >= P.staff_cap():
				r.add_child(UI.label("Finished", 22, UI.GOLD))
				continue
			var cost := DB.staff_cost(lv)
			b = UI.button("Upgrade\n%d" % cost, func(): _buy(cost, func(): P.staves[id] = lv + 1), P.gold >= cost, 124)
			b.disabled = P.gold < cost
		elif have:
			b = UI.button("Hold", func(): _buy(0, func(): P.staff = id), false, 124)
		elif not locked:
			b = UI.button("Buy\n%d" % d.cost, func():
				P.gold -= d.cost
				P.staves[id] = 1
				P.staff = id
				P.save_game()
				G.hud.resume()
				G.cinema.new_staff(id, func(): G.hud.open("smith")), P.gold >= d.cost, 124)
			b.disabled = P.gold < d.cost
		if b:
			b.add_theme_font_size_override("font_size", 20)
			b.size_flags_vertical = SIZE_SHRINK_CENTER
			r.add_child(b)
	var right := UI.vbox(10)
	var rs := UI.scroll(right)
	rs.size_flags_stretch_ratio = 0.72
	h.add_child(rs)
	right.add_child(UI.label("Clothes", 28, UI.TEXT, UI.display))
	for id in DB.GEAR:
		var d: Dictionary = DB.GEAR[id]
		var lv: int = P.gear[id]
		var c := UI.card()
		right.add_child(c)
		var r := UI.hbox(12)
		c.add_child(r)
		r.add_child(Icon.make(id, id, Color("8fb6ff"), 58))
		var t := UI.vbox(0)
		r.add_child(t)
		t.add_child(UI.label("%s +%d" % [d.name, lv], 24, Color("bcd0ff")))
		t.add_child(UI.label(d.desc, 18, UI.TEXT, null, true))
		if lv >= P.gear_cap():
			r.add_child(UI.label("Finished", 22, UI.GOLD))
			continue
		var cost := DB.gear_cost(lv)
		var b := UI.button(str(cost), func(): _buy(cost, func(): P.gear[id] = lv + 1), P.gold >= cost, 92)
		b.disabled = P.gold < cost
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		r.add_child(b)


func _buy(cost: int, f: Callable) -> void:
	if P.gold < cost:
		return
	P.gold -= cost
	f.call()
	Sfx.play("parry" if cost > 0 else "click", -4.0, 0.8)
	G.player.hold_staff()
	G.player.hp = minf(G.player.hp, P.max_hp())
	P.save_game()
	var ys := []
	for s in _root.find_children("*", "ScrollContainer", true, false):
		ys.append(s.scroll_vertical)
	smith()
	await get_tree().process_frame
	if _root:
		var i := 0
		for s in _root.find_children("*", "ScrollContainer", true, false):
			if i < ys.size():
				s.scroll_vertical = ys[i]
			i += 1


func shop() -> void:
	_page()
	var v := _center(640)
	var head := UI.hbox()
	v.add_child(head)
	head.add_child(UI.label("The pedlar", 36, Color("ffcf5a"), UI.display))
	head.add_child(UI.spacer())
	head.add_child(UI.label("%d gold" % P.gold, 26, UI.GOLD))
	if G.director.event.get("k", "") != "merchant":
		G.hud.resume()
		return
	for it in G.director.event.stock:
		var h := UI.hbox()
		v.add_child(h)
		var t := UI.vbox(0)
		var nm := ""
		var ds := ""
		match it.k:
			"relic":
				nm = DB.RELICS[it.id].name
				ds = DB.RELICS[it.id].desc
				h.add_child(Icon.make("relic", it.id, Color.WHITE, 54))
			"ink":
				nm = DB.INKS[it.id].name
				ds = DB.INKS[it.id].desc
				h.add_child(Icon.make("ink", it.id, DB.INKS[it.id].col, 54))
			"essence":
				nm = "Bottled essence"
				ds = "+%d essence" % it.n
			"heal":
				nm = "Hot soup"
				ds = "Full health"
			"boon":
				nm = "A strange lesson"
				ds = "Choose another boon"
		h.add_child(t)
		t.add_child(UI.label(nm, 25))
		t.add_child(UI.label(ds, 20, UI.DIM, null, true))
		var sold: bool = it.get("sold", false)
		var b := UI.button("Sold" if sold else str(it.cost), func():
			P.gold -= it.cost
			it.sold = true
			Sfx.play("coin")
			match it.k:
				"relic":
					P.give_relic(it.id)
					relic_card(it.id)
					return
				"ink": P.give_ink(it.id)
				"essence": P.add_essence(it.n)
				"heal": G.player.heal(P.max_hp())
				"boon": P.pending_levels += 1
			P.save_game()
			shop(), P.gold >= it.cost and not sold, 110)
		b.disabled = sold or P.gold < it.cost
		h.add_child(b)
	v.add_child(UI.button("Back", func(): G.hud.resume()))


func gate() -> void:
	_page()
	var v := _center(620)
	_title(v, "The gate", Color("c08bff"), 42)
	var seals := P.bosses.filter(func(b): return b != "unspoken").size()
	_para(v, "%d of 5 seals broken." % mini(seals, 5), UI.TEXT, 25)
	var b := UI.button("Enter the Endless Rift" + (", best floor %d" % P.stats.rift_best if P.stats.rift_best > 0 else ""), func():
		G.hud.resume()
		G.director.enter_rift(), true)
	b.disabled = not "bramblemaw" in P.bosses
	v.add_child(b)
	if b.disabled:
		_para(v, "The Rift opens once Bramblemaw falls.")
	var f := UI.button("Face The Unspoken (level 28)", func():
		G.hud.resume()
		G.director.enter_final(), true)
	f.disabled = seals < 5 or P.stats.rift_best < Lore.RIFT_GATE and not "unspoken" in P.bosses
	v.add_child(f)
	if f.disabled:
		_para(v, "The Unspoken waits behind all five seals, and floor %d of the Rift." % Lore.RIFT_GATE)
	for w in range(1, DB.WORLDS.size()):
		var d: Dictionary = DB.WORLDS[w]
		var open_ := P.world_open(w)
		var b2 := UI.button("Step into %s (level %d)" % [d.name, d.from] if open_ else "??? opens when %s falls" % DB.BOSSES[d.need].name, func():
			G.hud.resume()
			G.main.travel(w), open_)
		b2.disabled = not open_
		v.add_child(b2)
	v.add_child(UI.button("Back", func(): G.hud.resume()))


func worlds() -> void:
	_page()
	var v := _center(620)
	_title(v, "The gate", Color("c08bff"), 42)
	for w in DB.WORLDS.size():
		var d: Dictionary = DB.WORLDS[w]
		if w == G.world.wid:
			continue
		var open_ := P.world_open(w)
		var b := UI.button(d.name if open_ else "??? opens when %s falls" % DB.BOSSES[d.need].name, func():
			G.hud.resume()
			G.main.travel(w), open_)
		b.disabled = not open_
		v.add_child(b)
	v.add_child(UI.button("Back", func(): G.hud.resume()))


# ---------------------------------------------------------------- the new townsfolk
## A shop page: a title, what you carry, and a scrolling list.
func _stall(who: String, purse: String, col: Color) -> VBoxContainer:
	_page()
	var v0 := _center(900, 520)
	var head := UI.hbox()
	v0.add_child(head)
	head.add_child(UI.label(who, 36, col, UI.display))
	head.add_child(UI.spacer())
	head.add_child(UI.label(purse, 24, UI.GOLD))
	head.add_child(UI.button("Back", func(): G.hud.resume(), true, 110))
	var v := UI.vbox(10)
	v0.add_child(UI.scroll(v))
	return v


func _row(v: Container, icon: Icon, title_t: String, desc: String, col: Color, picked := false) -> HBoxContainer:
	var c := UI.card(UI.CARD, col if picked else UI.LINE, 2 if picked else 0)
	v.add_child(c)
	var r := UI.hbox(12)
	c.add_child(r)
	r.add_child(icon)
	var t := UI.vbox(0)
	r.add_child(t)
	t.add_child(UI.label(title_t, 25, col))
	t.add_child(UI.label(desc, 20, UI.TEXT, null, true))
	return r


func _reopen(f: Callable) -> void:
	var y := 0
	for s in _root.find_children("*", "ScrollContainer", true, false):
		y = s.scroll_vertical
	P.save_game()
	f.call()
	await get_tree().process_frame
	if _root:
		for s in _root.find_children("*", "ScrollContainer", true, false):
			s.scroll_vertical = y


func brewer() -> void:
	var v := _stall("Pip, the brewer", "%d gold   %d herbs" % [P.gold, P.herbs], Color("9dfc6a"))
	v.add_child(UI.label("Monsters and chests drop herbs. Drink with the bottle button, or Q.", 21, UI.DIM, null, true))
	for id in DB.POTIONS:
		var d: Dictionary = DB.POTIONS[id]
		var n := int(P.potions.get(id, 0))
		var gold := int(d.gold * (1.0 + P.level * 0.05))
		var r := _row(v, Icon.make("potion", id, d.col, 60), "%s, %d of %d" % [d.name, n, DB.POTION_MAX], d.desc, d.col, P.belt == id and n > 0)
		var ok: bool = P.gold >= gold and P.herbs >= d.herbs and n < DB.POTION_MAX
		if n > 0 and P.belt != id:
			r.add_child(UI.button("To belt", func():
				P.belt = id
				_reopen(brewer), false, 104))
		var b := UI.button("%d gold\n%d herbs" % [gold, d.herbs] if n < DB.POTION_MAX else "Full", func():
			P.gold -= gold
			P.herbs -= d.herbs
			P.give_potion(id)
			Sfx.play("pickup")
			_reopen(brewer), ok, 124)
		b.add_theme_font_size_override("font_size", 20)
		b.disabled = not ok
		r.add_child(b)


func tamer() -> void:
	var v := _stall("Wren, the tamer", "%d essence" % P.essence, Color("c8f08a"))
	if P.pets.is_empty():
		v.add_child(UI.label("No familiar yet. Look for nests: the green dots on your map. There is one in every region.", 23, UI.TEXT, null, true))
	for id in DB.PETS:
		var d: Dictionary = DB.PETS[id]
		if not P.pets.has(id):
			_row(v, Icon.make("pet", id, d.col, 64, true), "???", "Still in its egg somewhere.", UI.DIM)
			continue
		var lv: int = P.pets[id]
		var r := _row(v, Icon.make("pet", id, d.col, 64), "%s, level %d" % [d.name, lv], d.desc, d.col, P.pet == id)
		if P.pet != id:
			r.add_child(UI.button("Walk with", func():
				P.pet = id
				_reopen(tamer), false, 130))
		else:
			r.add_child(UI.button("Send home", func():
				P.pet = ""
				_reopen(tamer), false, 130))
		if lv < 10:
			var cost := 60 * lv * lv + 60
			var b := UI.button("Train\n%d" % cost, func():
				P.essence -= cost
				P.pets[id] = lv + 1
				Sfx.play("level")
				_reopen(tamer), P.essence >= cost, 104)
			b.add_theme_font_size_override("font_size", 20)
			b.disabled = P.essence < cost
			r.add_child(b)


var _ink := ""


func scribe() -> void:
	var v := _stall("Quill, the scribe", "%d gold" % P.gold, Color("c9b0ff"))
	var have := DB.INKS.keys().filter(func(k): return int(P.inks.get(k, 0)) > 0)
	if not _ink in have:
		_ink = have[0] if have.size() > 0 else ""
	v.add_child(UI.label("Ink changes how a spell works. Elites, chests and rulers drop bottles, and I sell a few." if have.is_empty() else "Pick an ink, then the spell to write in it. New ink replaces old.", 22, UI.DIM, null, true))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for id in DB.INKS:
		var d: Dictionary = DB.INKS[id]
		var n := int(P.inks.get(id, 0))
		var r := _row(g, Icon.make("ink", id, d.col, 50), "%s x%d" % [d.name, n], d.desc, d.col if n > 0 else UI.DIM, _ink == id)
		r.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
		if n > 0 and _ink != id:
			r.add_child(UI.button("Use", func():
				_ink = id
				_reopen(scribe), false, 80))
		elif n == 0:
			var cost := 180 + P.level * 16
			var b := UI.button(str(cost), func():
				P.gold -= cost
				P.give_ink(id)
				_ink = id
				_reopen(scribe), false, 80)
			b.disabled = P.gold < cost
			r.add_child(b)
	if _ink == "":
		return
	v.add_child(UI.label("Write in %s" % DB.INKS[_ink].name, 28, DB.INKS[_ink].col, UI.display))
	for id in P.known():
		var s: Dictionary = DB.SPELLS[id]
		var now: String = P.inked.get(id, "")
		var r := _row(v, Icon.make("sigil", id, s.color, 54), s.name, "In %s" % DB.INKS[now].name if now != "" else "Plain ink", s.color)
		if now != _ink:
			r.add_child(UI.button("Write", func():
				P.inks[_ink] -= 1
				P.inked[id] = _ink
				Sfx.play("learn", -4.0, 1.3)
				_reopen(scribe), true, 110))


func outfitter() -> void:
	var v := _stall("Sable, the outfitter", "%d gold" % P.gold, Color("ffc0d8"))
	for id in DB.OUTFITS:
		var d: Dictionary = DB.OUTFITS[id]
		var have = id in P.outfits
		var locked: bool = d.need != "" and not d.need in P.bosses
		var r := _row(v, Icon.make("robe", id, d.col, 60, locked), d.name, "Defeat %s first" % DB.BOSSES[d.need].name if locked and not have else d.desc, d.col if not locked else UI.DIM, P.outfit == id)
		if P.outfit == id:
			r.add_child(UI.label("Wearing", 22, UI.GOLD))
		elif have:
			r.add_child(UI.button("Wear", func(): _wear(id), false, 110))
		elif not locked:
			var b := UI.button(str(d.cost), func():
				P.gold -= d.cost
				P.outfits.append(id)
				P.outfit = id
				P.save_game()
				G.hud.resume()
				G.cinema.new_outfit(id, func(): G.hud.open("outfitter")), P.gold >= d.cost, 110)
			b.disabled = P.gold < d.cost
			r.add_child(b)


func _wear(id: String) -> void:
	P.outfit = id
	G.player.rig.dress(id)
	G.player.hp = minf(G.player.hp, P.max_hp())
	Sfx.play("open")
	_reopen(outfitter)


func pet_card(id: String, fresh: bool) -> void:
	closable = false
	_page()
	var d: Dictionary = DB.PETS[id]
	var v := _center(500)
	_para(v, "The egg cracks, and out comes" if fresh else "This one knows you already", UI.DIM)
	var ic := Icon.make("pet", id, d.col, 120)
	ic.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(ic)
	_title(v, d.name, d.col)
	_para(v, d.desc if fresh else "Your %s grew to level %d." % [d.name, P.pets[id]], UI.TEXT, 25)
	if P.pet != id and fresh:
		v.add_child(UI.button("Walk with me", func():
			P.pet = id
			P.save_game()
			G.hud.resume(), true))
		v.add_child(UI.button("Go and stay with Wren", func(): G.hud.resume()))
	else:
		v.add_child(UI.button("Come along", func(): G.hud.resume(), true))
	Sfx.play("learn", -3.0)


func rift() -> void:
	closable = false
	var next := G.director.floor_n + 1
	if G.director.bless > 0:
		var opts := []
		for id in P.roll_blessings():
			var d: Dictionary = Lore.BLESSINGS[id]
			opts.append({"id": id, "name": d.name, "desc": d.desc + (" (have %d)" % P.run_n(id) if P.run_n(id) > 0 else ""), "col": d.col, "icon": "boon"})
		_choice("Choose a blessing", "It lasts until you leave the Rift. They stack.", opts, _pick_bless)
	elif next == 1:
		_choice("The Endless Rift", "Pick a door. What you clear decides what you become.", _doors(next), _pick_door)
	else:
		_choice("Floor %d" % next, "Essence bonus so far: +%d%%.%s" % [int(G.director.rift_bonus * 100), "  Something big is waiting." if next % 5 == 0 else ""], _doors(next), _pick_door)


func _pick_bless(id: String) -> void:
	P.run[id] = P.run_n(id) + 1
	G.director.bless -= 1
	if id == "hp":
		G.player.heal(P.max_hp() * 0.3)
	Sfx.play("level")
	rift()


## Three doors and, once you are inside, the way home. At least one is a plain fight, and never two free rooms in a row.
func _doors(next: int) -> Array:
	var kinds := ["fight", "fight", "fight"]
	if next % 5 != 0 and next > 1:
		var pool := Lore.ROOMS.keys().filter(func(k): return not k in ["fight", "boss"] and not (Lore.ROOMS[k].get("free", false) and Lore.ROOMS[G.director.room.k].get("free", false)))
		pool.shuffle()
		for k in pool.filter(func(x): return Lore.ROOMS[x].get("free", false)).slice(1):
			pool.erase(k)
		kinds = ["fight"] + pool.slice(0, 2)
	var muts := DB.MUTATORS.keys()
	muts.shuffle()
	var out := []
	for i in 3:
		var r: Dictionary = Lore.ROOMS[kinds[i]]
		var d: Dictionary = DB.MUTATORS[muts[i]]
		if kinds[i] == "fight":
			out.append({"id": "fight:" + muts[i], "name": d.name, "desc": "Fight. %s. +%d%% essence" % [d.desc, int(d.bonus * 100)], "col": r.col if d.bonus > 0 else Color("8df59a"), "icon": "boon"})
		else:
			out.append({"id": kinds[i] + ":", "name": r.name, "desc": r.desc, "col": r.col, "icon": "boon"})
	if next > 1:
		out.append({"id": "leave", "name": "Go home", "desc": "Keep everything but the blessings.", "col": UI.GOLD, "icon": "boon"})
	return out


func _pick_door(id: String) -> void:
	G.hud.resume()
	if id == "leave":
		G.director.leave_rift()
	else:
		G.director.next_floor(id.get_slice(":", 1), id.get_slice(":", 0))


# ---------------------------------------------------------------- trials
func trial_intro(id: String) -> void:
	_page(0.0)
	var d: Dictionary = DB.TRIALS[id]
	var v := UI.vbox(8)
	v.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	v.offset_top = 22
	_root.add_child(v)
	_title(v, d.name, DB.SPELLS[id].color, 44)
	_para(v, d.text, UI.TEXT, 25)
	var h := UI.hbox(14)
	h.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	h.offset_top = -82
	h.offset_bottom = -22
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(h)
	h.add_child(UI.button("Leave", func(): G.hud.end_trial(), false, 150))
	h.add_child(UI.button("Begin", func():
		close_all()
		G.hud.trial_ui.begin(), true, 220))


func trial_end(id: String, ok: bool, stars: int, isnew: bool) -> void:
	_page(0.0)
	var s: Dictionary = DB.SPELLS[id]
	var v := _center(560)
	if ok:
		var ic := Icon.make("sigil", id, s.color, 116)
		ic.size_flags_horizontal = SIZE_SHRINK_CENTER
		v.add_child(ic)
		_title(v, ("You learned %s" if isnew else "%s, again") % s.name, s.color, 40)
		_para(v, "%s. %s" % [s.draw, s.desc], UI.TEXT, 24)
		_para(v, ["", "One star. It works, barely.", "Two stars. Good hands.", "Three stars. Flawless."][stars], UI.GOLD, 24)
		if stars > 1:
			var e := P.add_essence(10 * stars + P.level * 2)
			_para(v, "+%d essence" % e, UI.BLUE, 22)
		P.save_game()
		if not id in P.deck:
			_para(v, "Your hand is full. Put a sigil away in the book to make room for this one.", UI.TEXT, 22)
			v.add_child(UI.button("Open the book", func():
				G.hud.end_trial()
				G.hud.open("spells")))
		v.add_child(UI.button("Take it with you", func():
			G.hud.end_trial()
			if isnew:
				G.cinema.new_spell(id), true))
	else:
		_title(v, "The shrine goes quiet", UI.TEXT, 38)
		_para(v, "Nothing lost. It will wait as long as you need.")
		var h := UI.hbox()
		v.add_child(h)
		for b in [UI.button("Leave", func(): G.hud.end_trial()), UI.button("Try again", func():
			G.hud.trial_ui.queue_free()
			G.hud.trial(id), true)]:
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			h.add_child(b)
