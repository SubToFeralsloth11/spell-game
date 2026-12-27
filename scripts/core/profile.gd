extends Node
## The player's save: level, spells, relics, contracts, world progress. Everything persistent lives here.

signal leveled
signal contract_done(c: Dictionary)
signal reaction_found(id: String)

const PATH := "user://sigilwild.json"

var settings := {"sound": 0.8, "music": 0.7, "quality": "auto", "shake": true, "lefty": false}
var level := 1
var xp := 0
var gold := 0
var essence := 0
var spells := {"ember": {"lv": 1, "stars": 3}}
var boons := {}
var staves := {"oak": 1}
var staff := "oak"
var gear := {"robe": 0, "hat": 0, "boots": 0}
var relics: Array = []
var equipped: Array = []
var bosses: Array = []
var chests: Array = []
var runes: Array = []
var waystones: Array = []
var camps := {}
var reactions: Array = []
var contracts: Array = []
var contracts_done := 0
var pending_levels := 0
var stats := {"kills": 0, "perfects": 0, "parries": 0, "deaths": 0, "events": 0, "time": 0.0, "best_chain": 0, "rift_best": 0, "casts": 0}
var tutorial := 0
var home := Vector3(0, 0, 9)
var explored := PackedByteArray()
var started := false
var finished := false
var smith_hint := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test"):
			G.test_mode = true
	reset()
	if not G.test_mode:
		load_game()


func reset() -> void:
	level = 1
	xp = 0
	gold = 0
	essence = 0
	spells = {"ember": {"lv": 1, "stars": 3}}
	boons = {}
	staves = {"oak": 1}
	staff = "oak"
	gear = {"robe": 0, "hat": 0, "boots": 0}
	relics = []
	equipped = []
	bosses = []
	chests = []
	runes = []
	waystones = []
	camps = {}
	reactions = []
	contracts = []
	contracts_done = 0
	pending_levels = 0
	stats = {"kills": 0, "perfects": 0, "parries": 0, "deaths": 0, "events": 0, "time": 0.0, "best_chain": 0, "rift_best": 0, "casts": 0}
	tutorial = 0
	home = Vector3(0, 0, 9)
	explored = PackedByteArray()
	explored.resize(24 * 24)
	started = false
	finished = false
	smith_hint = false


const FIELDS := ["settings", "level", "xp", "gold", "essence", "spells", "boons", "staves", "staff", "gear", "relics", "equipped", "bosses", "chests", "runes", "waystones",
	"camps", "reactions", "contracts", "contracts_done", "pending_levels", "stats", "tutorial", "started", "finished", "smith_hint"]


func to_dict() -> Dictionary:
	var d := {"v": 1, "home": [home.x, home.z], "explored": Marshalls.raw_to_base64(explored)}
	for f in FIELDS:
		d[f] = get(f)
	return d


func from_dict(d: Dictionary) -> void:
	for f in FIELDS:
		if not d.has(f):
			continue
		var cur = get(f)
		if cur is Dictionary and f in ["settings", "stats"]:
			for k in d[f]:
				cur[k] = d[f][k]
		elif cur is int:
			set(f, int(d[f]))
		else:
			set(f, d[f])
	for id in spells:
		spells[id].lv = int(spells[id].lv)
		spells[id].stars = int(spells[id].stars)
	for id in boons:
		boons[id] = int(boons[id])
	for id in staves:
		staves[id] = int(staves[id])
	for id in gear:
		gear[id] = int(gear[id])
	for k in stats:
		if k != "time":
			stats[k] = int(stats[k])
	if d.has("home"):
		home = Vector3(d.home[0], 0, d.home[1])
	if d.has("explored"):
		var e := Marshalls.base64_to_raw(d.explored)
		if e.size() == 24 * 24:
			explored = e


## The whole save as text a player can paste on another device. Settings stay with the device.
func to_code() -> String:
	var d := to_dict()
	d.erase("settings")
	var body := Marshalls.raw_to_base64(JSON.stringify(d).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	body = body.replace("+", "-").replace("/", "_").replace("=", "")
	return "SW1.%s.%s" % [body.md5_text().left(8), body]


## The save inside a code, or {} if the code is damaged or not one of ours.
func read_code(code: String) -> Dictionary:
	var c := code
	for ws in [" ", "\n", "\r", "\t"]:
		c = c.replace(ws, "")
	var parts := c.split(".")
	if parts.size() != 3 or parts[0] != "SW1" or parts[2].md5_text().left(8) != parts[1]:
		return {}
	var b := parts[2].replace("-", "+").replace("_", "/")
	while b.length() % 4:
		b += "="
	var raw := Marshalls.base64_to_raw(b).decompress_dynamic(1 << 20, FileAccess.COMPRESSION_GZIP)
	var d = JSON.parse_string(raw.get_string_from_utf8())
	return d if d is Dictionary else {}


func use_save(d: Dictionary) -> void:
	var keep := settings
	reset()
	settings = keep
	from_dict(d)
	save_game()


func save_game() -> void:
	if G.test_mode:
		return
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))


func load_game() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if d is Dictionary:
		from_dict(d)


# ---------------------------------------------------------------- derived stats
func boon(id: String) -> int:
	return int(boons.get(id, 0))


func has_relic(id: String) -> bool:
	return id in equipped


func relic_slots() -> int:
	return mini(3 + bosses.size() / 2, 6)


func max_hp() -> float:
	return 100.0 + (level - 1) * 7.0 + boon("hp") * 22.0 + (30.0 if has_relic("mirecrown") else 0.0) + gear.robe * 14.0 + (40.0 if staff == "heartwood" else 0.0)


func max_mana() -> float:
	return 100.0 + boon("mana") * 15.0 + (30.0 if has_relic("inkpot") else 0.0) + gear.hat * 6.0


func mana_regen() -> float:
	return 9.0 * (1.0 + boon("mana") * 0.1 + gear.hat * 0.04)


func power() -> float:
	return (1.0 + (level - 1) * 0.085) * (1.0 + boon("power") * 0.1) * (1.3 if has_relic("hollowcrown") else 1.0) * (1.0 + (staff_lv() - 1) * 0.07) * (1.35 if staff == "voidthorn" else 1.0)


func speed() -> float:
	return 7.4 * (1.0 + boon("swift") * 0.07) * (1.12 if has_relic("feather") else 1.0) * (1.0 + gear.boots * 0.015)


func crit() -> float:
	return 0.05 + boon("crit") * 0.07 + (0.12 if has_relic("lens") else 0.0)


func cd_mult() -> float:
	return pow(0.92, boon("haste")) * (0.85 if has_relic("hourglass") else 1.0)


func max_chain() -> int:
	return 5 + boon("crescendo")


func dash_charges() -> int:
	return 1 + boon("dash")


func staff_lv() -> int:
	return int(staves[staff])


func dash_time() -> float:
	return 1.9 * (1.0 - gear.boots * 0.035)


func spell_lv(id: String) -> int:
	return int(spells[id].lv) if spells.has(id) else 0


func known() -> Array:
	var out := []
	for id in DB.SPELL_ORDER:
		if spells.has(id):
			out.append(id)
	return out


# ---------------------------------------------------------------- gains
func add_xp(n: int) -> void:
	xp += n
	while xp >= DB.xp_for(level) and level < 60:
		xp -= DB.xp_for(level)
		level += 1
		pending_levels += 1
		leveled.emit()


func add_gold(n: int) -> int:
	n = int(ceil(n * (1.0 + boon("greed") * 0.2) * (1.15 if has_relic("magnet") else 1.0)))
	gold += n
	return n


func add_essence(n: int) -> int:
	n = int(ceil(n * (1.0 + boon("greed") * 0.2)))
	essence += n
	return n


func learn(id: String, stars: int) -> void:
	if spells.has(id):
		spells[id].stars = maxi(int(spells[id].stars), stars)
	else:
		spells[id] = {"lv": 1, "stars": stars}
	save_game()


func give_relic(id: String) -> bool:
	if id in relics:
		return false
	relics.append(id)
	if equipped.size() < relic_slots():
		equipped.append(id)
	return true


## A random relic the player does not own yet, or "" when they have them all.
func roll_relic() -> String:
	var pool := []
	for id in DB.RELICS:
		if not id in relics and not _is_boss_relic(id):
			pool.append(id)
	return pool.pick_random() if pool.size() > 0 else ""


func _is_boss_relic(id: String) -> bool:
	for b in DB.BOSSES:
		if DB.BOSSES[b].relic == id:
			return true
	return false


func roll_boons(n := 3) -> Array:
	var pool := []
	for id in DB.BOONS:
		if boon(id) < DB.BOONS[id].max:
			if id == "chain" and not spells.has("storm") and level < 4:
				continue
			if id == "brittle" and not spells.has("frost"):
				continue
			pool.append(id)
	pool.shuffle()
	return pool.slice(0, n)


func take_boon(id: String) -> void:
	boons[id] = boon(id) + 1
	pending_levels = maxi(pending_levels - 1, 0)
	save_game()


func found_reaction(id: String) -> void:
	progress("react", 1)
	if not id in reactions:
		reactions.append(id)
		reaction_found.emit(id)


# ---------------------------------------------------------------- contracts
func fill_contracts() -> void:
	var guard := 0
	while contracts.size() < 3 and guard < 60:
		guard += 1
		var c := _new_contract()
		var dup := false
		for o in contracts:
			if o.k == c.k:
				dup = true
		if not dup:
			contracts.append(c)


func _new_contract() -> Dictionary:
	var d: Dictionary = DB.CONTRACTS.pick_random()
	var hard := randf()
	var n := int(round(lerpf(d.n[0], d.n[1], hard)))
	var c := {"k": d.k, "n": n, "p": 0, "arg": "", "text": ""}
	match d.k:
		"kill_type":
			var opts := []
			for e in DB.ENEMIES:
				var r: int = DB.ENEMIES[e].region
				if r >= 0 and level + 3 >= DB.REGION_LEVEL[r] and level < DB.REGION_LEVEL[r] + 16:
					opts.append(e)
			if opts.is_empty():
				opts = ["treant"]
			c.arg = opts.pick_random()
			c.text = d.t % [n, DB.ENEMIES[c.arg].name]
		"kill_spell":
			var opts := known().filter(func(s): return not s in ["mend", "ward", "time", "guardian"])
			c.arg = opts.pick_random()
			c.text = d.t % [n, DB.SPELLS[c.arg].name]
		_:
			c.text = d.t % n
	c.gold = int((25 + level * 6) * (0.8 + hard * 0.7))
	c.essence = int((12 + level * 2) * (0.8 + hard * 0.7))
	return c


func progress(kind: String, amount: int, arg := "") -> void:
	for c in contracts.duplicate():
		if c.k != kind or (c.arg != "" and c.arg != arg):
			continue
		c.p = maxi(int(c.p), amount) if kind == "chain" else int(c.p) + amount
		if int(c.p) >= int(c.n):
			contracts.erase(c)
			contracts_done += 1
			add_gold(int(c.gold))
			add_essence(int(c.essence))
			contract_done.emit(c)
			fill_contracts()


func break_streak() -> void:
	for c in contracts:
		if c.k == "nohit":
			c.p = 0


## The one line that always tells the player what to do next.
func objective() -> Dictionary:
	if not spells.has("frost"):
		return {"text": "Learn Frost Fan at the village shrine", "kind": "shrine", "key": "frost"}
	for s in ["gale", "stone"]:
		if not spells.has(s):
			return {"text": "Learn %s at its shrine" % DB.SPELLS[s].name, "kind": "shrine", "key": s}
	if not "bramblemaw" in bosses:
		return {"text": "Defeat Bramblemaw (level 5)", "kind": "boss", "key": "bramblemaw"}
	for b in ["mother_mire", "rimewyrm", "colossus", "hollow_king"]:
		if not b in bosses:
			var reg: int = DB.BOSSES[b].region
			for s in DB.SPELL_ORDER:
				if DB.TRIALS.has(s) and not spells.has(s) and _spell_region(s) == reg:
					return {"text": "Learn %s in %s" % [DB.SPELLS[s].name, DB.REGIONS[reg]], "kind": "shrine", "key": s}
			return {"text": "Defeat %s (level %d)" % [DB.BOSSES[b].name, DB.BOSSES[b].lv], "kind": "boss", "key": b}
	for s in DB.GRAND:
		if not spells.has(s):
			for b in DB.BOSSES:
				if DB.BOSSES[b].get("teaches", "") == s:
					return {"text": "Take the Master Trial for %s" % DB.SPELLS[s].name, "kind": "boss", "key": b}
	if not "unspoken" in bosses:
		return {"text": "Enter the gate and face The Unspoken", "kind": "gate", "key": ""}
	return {"text": "Go deeper into the Endless Rift", "kind": "gate", "key": ""}


func _spell_region(id: String) -> int:
	return {"frost": 0, "gale": 0, "stone": 0, "serpent": 1, "ward": 1, "storm": 2, "mend": 2, "meteor": 3, "time": 3, "void": 4, "star": 4}.get(id, 0)
