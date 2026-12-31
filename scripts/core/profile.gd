extends Node
## The player's save: level, spells, relics, contracts, world progress. Everything persistent lives here.

signal leveled
signal contract_done(c: Dictionary)
signal reaction_found(id: String)
signal deed_finished(region: int, kind: String)

const PATH := "user://sigilwild.json"

var settings := {"sound": 0.8, "music": 0.7, "quality": "auto", "shake": true, "lefty": false, "cutscenes": true}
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
var stats := {"kills": 0, "perfects": 0, "parries": 0, "deaths": 0, "events": 0, "time": 0.0, "best_chain": 0, "rift_best": 0, "casts": 0, "dodges": 0, "breaks": 0, "surges": 0}
var tutorial := 0
const START := Vector3(0, 0, 12)   # in the village, just in front of its waystone
var home := START
var explored := PackedByteArray()
var started := false
var finished := false
var smith_hint := false
var world := 0                 # which land the wizard is standing in
var deck: Array = ["ember"]    # sigils readied for casting, in hand order
var beacons: Array = []
var duets: Array = []
var pets := {}                 # familiar id -> level
var pet := ""
var nests: Array = []
var inks := {}                 # bottles owned
var inked := {}                # spell -> ink
var potions := {}
var belt := ""
var herbs := 0
var outfits: Array = ["apprentice"]
var outfit := "apprentice"
var maps := {}                 # explored cells of the other worlds
var arcana: Array = []
var forms := {}                # spell -> the form it is cast in
var deeds := {}                # region -> {deed: count}
var nightmares := {}           # boss -> hardest nightmare beaten
var nemesis := {}              # the monster that last got the better of you
var rival := 0                 # times Vesper has been beaten
var news := 0                  # last "what's new" page read
var seen: Array = []           # cutscenes that only play in full once
var run := {}                  # Rift blessings, gone when you leave
var arcana_wait := 0.0         # seconds before the next arcana is offered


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
	stats = {"kills": 0, "perfects": 0, "parries": 0, "deaths": 0, "events": 0, "time": 0.0, "best_chain": 0, "rift_best": 0, "casts": 0, "dodges": 0, "breaks": 0, "surges": 0}
	tutorial = 0
	home = START
	explored = PackedByteArray()
	explored.resize(24 * 24)
	started = false
	finished = false
	smith_hint = false
	world = 0
	deck = ["ember"]
	beacons = []
	duets = []
	pets = {}
	pet = ""
	nests = []
	inks = {}
	inked = {}
	potions = {}
	belt = ""
	herbs = 0
	outfits = ["apprentice"]
	outfit = "apprentice"
	maps = {}
	arcana = []
	forms = {}
	deeds = {}
	nightmares = {}
	nemesis = {}
	rival = 0
	news = 0
	seen = []
	run = {}
	arcana_wait = 0.0


const FIELDS := ["settings", "level", "xp", "gold", "essence", "spells", "boons", "staves", "staff", "gear", "relics", "equipped", "bosses", "chests", "runes", "waystones",
	"camps", "reactions", "contracts", "contracts_done", "pending_levels", "stats", "tutorial", "started", "finished", "smith_hint",
	"world", "beacons", "duets", "pets", "pet", "nests", "inks", "inked", "potions", "belt", "herbs", "outfits", "outfit",
	"arcana", "forms", "deeds", "nightmares", "nemesis", "rival", "news", "seen"]


func to_dict() -> Dictionary:
	stow_map()
	var d := {"v": 2, "home": [home.x, home.z], "explored": maps["0"], "deck": deck, "maps": maps}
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
	for dict in [pets, inks, potions, nightmares]:
		for id in dict:
			dict[id] = int(dict[id])
	deck = []
	for id in d.get("deck", spells.keys()):
		if spells.has(id):
			ready_spell(id)
	if d.has("home"):
		home = Vector3(d.home[0], 0, d.home[1])
		if home == Vector3(0, 0, 9):   # older saves could wake inside the waystone
			home = START
	maps = d.get("maps", {})
	if d.has("explored"):
		maps["0"] = d.explored
	fetch_map()


## Which cells have been seen is kept per world, packed as text.
func stow_map() -> void:
	maps[str(world)] = Marshalls.raw_to_base64(explored)
	if not maps.has("0"):
		var blank := PackedByteArray()
		blank.resize(24 * 24)
		maps["0"] = Marshalls.raw_to_base64(blank)


func fetch_map() -> void:
	explored = PackedByteArray()
	if maps.has(str(world)):
		explored = Marshalls.base64_to_raw(maps[str(world)])
	if explored.size() != 24 * 24:
		explored = PackedByteArray()
		explored.resize(24 * 24)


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
	return mini(3 + bosses.size() / 2, 9)


## True the first time it is asked about something, and never again.
func first_time(what: String) -> bool:
	if what in seen:
		return false
	seen.append(what)
	return true


func has_arcana(id: String) -> bool:
	return id in arcana


## How many of a Rift blessing you hold on this trip.
func run_n(id: String) -> int:
	return int(run.get(id, 0))


func arcana_due() -> bool:
	return arcana.size() < mini(level / Lore.ARCANA_EVERY, Lore.ARCANA_MAX)


func roll_arcana(n := 3) -> Array:
	var pool := Lore.ARCANA.keys().filter(func(k): return not k in arcana and not Lore.ARCANA[k].get("bars", "") in arcana and (k != "pack" or pets.size() > 0))
	pool.shuffle()
	return pool.slice(0, n)


func roll_blessings(n := 3) -> Array:
	var pool := Lore.BLESSINGS.keys().filter(func(k): return run_n(k) < Lore.BLESSINGS[k].get("max", 9))
	pool.shuffle()
	return pool.slice(0, n)


func max_hp() -> float:
	var n: float = 100.0 + (level - 1) * 7.0 + boon("hp") * 22.0 + (30.0 if has_relic("mirecrown") else 0.0) + gear.robe * 14.0 + (40.0 if staff == "heartwood" else 0.0) + (80.0 if has_relic("obsidian_scale") else 0.0) + perk("hp")
	return n * (1.5 if has_arcana("giant") else (0.8 if has_arcana("sprite") else 1.0)) * (1.0 + run_n("hp") * 0.3) * pow(0.85, run_n("toll"))


func max_mana() -> float:
	return 100.0 + boon("mana") * 15.0 + (30.0 if has_relic("inkpot") else 0.0) + gear.hat * 6.0 + perk("mana")


func mana_regen() -> float:
	return 9.0 * (1.0 + boon("mana") * 0.1 + gear.hat * 0.04) * (1.25 if has_relic("clockheart") else 1.0) * (1.0 + run_n("mana") * 0.6)


func power() -> float:
	return (1.0 + (level - 1) * 0.085) * (1.0 + boon("power") * 0.1) * (1.3 if has_relic("hollowcrown") else 1.0) * (1.0 + (staff_lv() - 1) * 0.07) * (1.35 if staff == "voidthorn" else (1.25 if staff == "quillstaff" else 1.0)) * (1.35 if has_relic("final_page") else 1.0) * (1.0 + perk("power")) * (1.25 if has_arcana("giant") else 1.0) * (1.0 + (minf(gold / 40000.0, 0.3) if has_arcana("midas") else 0.0)) * (1.0 + run_n("power") * 0.25)


func speed() -> float:
	return 7.4 * (1.0 + boon("swift") * 0.07) * (1.12 if has_relic("feather") else 1.0) * (1.0 + gear.boots * 0.015) * (1.1 if staff == "windreed" else 1.0) * (1.0 + perk("speed")) * (1.25 if has_arcana("sprite") else (0.88 if has_arcana("giant") else 1.0))


func crit() -> float:
	return 0.05 + boon("crit") * 0.07 + (0.12 if has_relic("lens") else 0.0) + (0.08 if has_relic("glass_slipper") else 0.0) + perk("crit") + run_n("crit") * 0.15


func cd_mult() -> float:
	return pow(0.92, boon("haste")) * (0.85 if has_relic("hourglass") else 1.0) * (0.88 if has_relic("clockheart") else 1.0) * pow(0.82, run_n("cd"))


func max_chain() -> int:
	return 5 + boon("crescendo")


func dash_charges() -> int:
	return 1 + boon("dash") + (1 if has_relic("stormplume") else 0) + (2 if has_arcana("sprite") else 0) + run_n("dash")


func staff_lv() -> int:
	return int(staves[staff])


func dash_time() -> float:
	return 1.9 * maxf(1.0 - gear.boots * 0.035, 0.45)


func spell_lv(id: String) -> int:
	return int(spells[id].lv) + (1 if has_relic("library_card") else 0) if spells.has(id) else 0


## Beating the island's last boss lifts what spells, staves and clothes can grow to.
func spell_cap() -> int:
	return 10 if "unspoken" in bosses else 5


func staff_cap() -> int:
	return 21 if "unspoken" in bosses else 11


func gear_cap() -> int:
	return 20 if "unspoken" in bosses else 12


func perk(id: String) -> float:
	return DB.OUTFITS[outfit].perk.get(id, 0.0)


## Damage the player shrugs off, before anything hits their health.
func armour() -> float:
	return (1.0 - minf(gear.robe * 0.02, 0.4)) * (1.0 - boon("bark") * 0.04) * (0.88 if has_relic("ironbark") else 1.0) * (0.9 if has_relic("obsidian_scale") else 1.0)


func pet_lv() -> int:
	return int(pets.get(pet, 0))


func world_open(w: int) -> bool:
	return DB.WORLDS[w].need == "" or DB.WORLDS[w].need in bosses


## Puts a spell in hand if there is room. The hand keeps the book's order.
func ready_spell(id: String) -> bool:
	if id in deck or deck.size() >= DB.DECK:
		return id in deck
	deck.append(id)
	deck.sort_custom(func(a, b): return DB.SPELL_ORDER.find(a) < DB.SPELL_ORDER.find(b))
	return true


func rest_spell(id: String) -> void:
	if id != "ember":
		deck.erase(id)


func give_ink(id: String) -> void:
	inks[id] = int(inks.get(id, 0)) + 1


func give_potion(id: String, n := 1) -> void:
	potions[id] = mini(int(potions.get(id, 0)) + n, DB.POTION_MAX)
	if belt == "" or int(potions.get(belt, 0)) <= 0:
		belt = id


## Hatches a familiar. New ones first; once they are all home, one you have grows stronger.
func hatch() -> Dictionary:
	var fresh := DB.PETS.keys().filter(func(k): return not pets.has(k) and (k != "fam_dragon" or pets.size() >= 4))
	var id: String = fresh.pick_random() if fresh.size() > 0 else pets.keys().pick_random()
	pets[id] = int(pets.get(id, 0)) + 1
	if pet == "":
		pet = id
	return {"id": id, "new": fresh.size() > 0}


func lit_beacons(region: int) -> int:
	return beacons.filter(func(b): return b.begins_with("r%d_" % region)).size()

func known() -> Array:
	var out := []
	for id in DB.SPELL_ORDER:
		if spells.has(id):
			out.append(id)
	return out


# ---------------------------------------------------------------- gains
func add_xp(n: int) -> void:
	xp += n
	while xp >= DB.xp_for(level) and level < 100:
		xp -= DB.xp_for(level)
		level += 1
		pending_levels += 1
		leveled.emit()


func add_gold(n: int) -> int:
	n = int(ceil(n * (1.0 + boon("greed") * 0.2) * (1.15 if has_relic("magnet") else 1.0) * (1.15 if pet == "fam_crow" else 1.0) * (1 + run_n("gold"))))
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
		ready_spell(id)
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
		var dup: bool = c.k == "room" and not "bramblemaw" in bosses     # the Rift isn't open yet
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
			var opts := deck.filter(func(s): return not s in ["mend", "ward", "time", "guardian", "haste", "recall", "mirror"])
			c.arg = opts.pick_random()
			c.text = d.t % [n, DB.SPELLS[c.arg].name]
		_:
			c.text = d.t % n
	c.gold = int((25 + level * 6 + maxi(level - 25, 0) * 9) * (0.8 + hard * 0.7))
	c.essence = int((12 + level * 2 + maxi(level - 25, 0) * 4) * (0.8 + hard * 0.7))
	return c


# ---------------------------------------------------------------- deeds
## How many different kinds of deed a region asks for before its ruler can be woken.
func deeds_need(region: int) -> int:
	return 0 if region == 5 else (3 if region == 0 else (4 if region < 6 else 5))


func deed_count(region: int, kind: String) -> int:
	return int(deeds.get("r%d" % region, {}).get(kind, 0))


func deed_done(region: int, kind: String) -> bool:
	return deed_count(region, kind) >= Lore.DEEDS[kind].n


func deeds_done(region: int) -> int:
	return Lore.DEEDS.keys().filter(func(k): return deed_done(region, k)).size()


func proven(region: int) -> bool:
	return deeds_done(region) >= deeds_need(region)


func add_deed(region: int, kind: String, amount: int) -> void:
	if region < 0 or region == 5 or not Lore.DEEDS.has(kind) or deed_done(region, kind):
		return
	var key := "r%d" % region
	if not deeds.has(key):
		deeds[key] = {}
	var before := proven(region)
	deeds[key][kind] = deed_count(region, kind) + amount
	if deed_done(region, kind) and not before:
		deed_finished.emit(region, kind)


func progress(kind: String, amount: int, arg := "") -> void:
	if G.director and not G.director.rift_on:
		add_deed(G.director.region, kind, amount)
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


## The one line that always tells the player what to do next, and which world it is in.
func objective() -> Dictionary:
	if not spells.has("frost"):
		return {"text": "Learn Frost Fan at the village shrine", "kind": "shrine", "key": "frost", "w": 0}
	for s in ["gale", "stone", "blink"]:
		if not spells.has(s):
			return _learn(s)
	for b in DB.BOSS_ORDER:
		if b in bosses:
			continue
		var reg: int = DB.BOSSES[b].region
		for s in DB.SPELL_ORDER:
			if DB.SPELL_REGION.get(s, -1) == reg and not spells.has(s):
				return _learn(s)
		if b == "unspoken":
			for g in ["tide", "guardian", "dragon", "nova"]:
				if not spells.has(g):
					return _master(g)
			if int(stats.rift_best) < Lore.RIFT_GATE:
				return {"text": "Clear floor %d of the Rift. Your best is %d" % [Lore.RIFT_GATE, stats.rift_best], "kind": "gate", "key": "", "w": 0}
			return {"text": "Enter the gate and face The Unspoken", "kind": "gate", "key": "", "w": 0}
		var w := DB.world_of(reg)
		if not proven(reg):
			return {"text": "Prove yourself in %s: %d of %d deeds" % [DB.REGIONS[reg], deeds_done(reg), deeds_need(reg)], "kind": "deed", "key": reg, "w": w}
		if DB.has_beacons(b) and lit_beacons(reg) < 2:
			return {"text": "Light the beacons of %s, %d of 2" % [DB.REGIONS[reg], lit_beacons(reg)], "kind": "beacon", "key": reg, "w": w}
		return {"text": "Defeat %s (level %d)" % [DB.BOSSES[b].name, DB.BOSSES[b].lv], "kind": "boss", "key": b, "w": w}
	for s in DB.SPELL_ORDER:
		if not spells.has(s):
			return _master(s) if s in DB.GRAND else _learn(s)
	return {"text": "Go deeper into the Endless Rift", "kind": "gate", "key": "", "w": 0}


func _learn(s: String) -> Dictionary:
	var reg: int = DB.SPELL_REGION[s]
	return {"text": "Learn %s in %s" % [DB.SPELLS[s].name, DB.REGIONS[reg]], "kind": "shrine", "key": s, "w": DB.world_of(reg)}


func _master(s: String) -> Dictionary:
	for b in DB.BOSSES:
		if DB.BOSSES[b].get("teaches", "") == s:
			return {"text": "Take the Master Trial for %s" % DB.SPELLS[s].name, "kind": "boss", "key": b, "w": DB.world_of(DB.BOSSES[b].region)}
	return {}
