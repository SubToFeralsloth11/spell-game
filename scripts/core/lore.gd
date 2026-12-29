class_name Lore
## Data for the things that keep the game from repeating itself: arcana, spell forms, Rift blessings and rooms, omens, deeds.

const ARCANA_EVERY := 5        # levels between picks
const ARCANA_MAX := 12

## Arcana change a rule instead of a number. `bars` names one that can't be held at the same time.
const ARCANA := {
	"blood": {"name": "Blood Magic", "desc": "Out of mana? Spells take health instead.", "col": Color("ff4f6a")},
	"moons": {"name": "Ember Moons", "desc": "Three burning moons circle you and scorch what they touch.", "col": Color("ff8a3d")},
	"storm_step": {"name": "Storm Step", "desc": "Every dash strikes the three nearest enemies with lightning.", "col": Color("ffe95c")},
	"popcorn": {"name": "Chain Reaction", "desc": "Monsters explode when they die, and those blasts can set off more.", "col": Color("ff7a4d")},
	"twin": {"name": "Twin Tongue", "desc": "One spell in six casts itself again for free.", "col": Color("b9a4ff")},
	"giant": {"name": "Giant's Pact", "desc": "You become huge. +50% health, +25% damage, 12% slower.", "col": Color("cfa56a"), "bars": "sprite"},
	"sprite": {"name": "Sprite's Pact", "desc": "You become tiny. +25% speed, +2 dashes, 20% less health.", "col": Color("a0ffc4"), "bars": "giant"},
	"answer": {"name": "The Last Word", "desc": "Parrying throws your last spell back for free.", "col": Color("ffffff")},
	"gravity": {"name": "Heavy Heart", "desc": "Monsters near you move and strike a quarter slower.", "col": Color("8f9bd8")},
	"thirst": {"name": "Thirst", "desc": "Kills heal 6% of your health, but resting no longer heals you.", "col": Color("d8436b")},
	"midas": {"name": "Golden Tongue", "desc": "Gold in your purse is power: +1% damage for every 400, up to 30%.", "col": Color("ffd34d")},
	"wild": {"name": "Wild Magic", "desc": "One spell in five brings a random other spell along with it.", "col": Color("ff9df0")},
	"winter": {"name": "Winter's Shadow", "desc": "Monsters that stand near you slowly freeze.", "col": Color("8fe9ff")},
	"thief": {"name": "Hour Thief", "desc": "Every kill takes a second off all your cooldowns.", "col": Color("b9c4ff")},
	"crowd": {"name": "Show-off", "desc": "Style builds 60% faster, and each rank hits twice as much harder.", "col": Color("ffb43a")},
	"pack": {"name": "Pack Leader", "desc": "Your familiar grows huge and acts twice as often.", "col": Color("9dfc9a")},
	"shards": {"name": "Splinter Mind", "desc": "Critical hits throw three hunting sparks.", "col": Color("fff0b0")},
	"stoneskin": {"name": "Patient Stone", "desc": "Every 12 seconds you gain a shield that stops one hit.", "col": Color("b0a088")},
}

## Two other ways to cast a spell. Open at spell level 3, free to change. `cost` and `cd` multiply the plain spell's.
const FORM_LEVEL := 3
const FORMS := {
	"ember": {
		"scatter": {"name": "Scattershot", "desc": "Seven short bolts in a wide fan."},
		"lance": {"name": "Sunlance", "desc": "One great spear that passes through everything.", "cost": 2.0, "cd_add": 0.9}},
	"frost": {
		"comet": {"name": "Frost Comet", "desc": "A single slow comet that bursts into cold."},
		"crown": {"name": "Winter Crown", "desc": "Shards fly out in every direction."}},
	"gale": {
		"twins": {"name": "Twin Cyclones", "desc": "Two whirlwinds that chase monsters."},
		"eye": {"name": "Eye of the Storm", "desc": "The whirlwind stays on you as you run."}},
	"stone": {
		"ring": {"name": "Ring of Fangs", "desc": "Spikes burst up all around you, throwing monsters back."},
		"fault": {"name": "Faultline", "desc": "Spikes erupt under the six nearest monsters."}},
	"serpent": {
		"great": {"name": "The Great Serpent", "desc": "One huge spirit that bites again and again."},
		"brood": {"name": "Brood", "desc": "A dozen tiny spirits, everywhere at once."}},
	"ward": {
		"march": {"name": "Walking Ward", "desc": "A smaller dome that moves with you."},
		"fort": {"name": "Fortress", "desc": "Twice the size, and it lasts longer.", "cd": 1.3}},
	"storm": {
		"skybolt": {"name": "Skybolt", "desc": "All the lightning at once, in one place."},
		"field": {"name": "Static Field", "desc": "You crackle for five seconds, shocking whatever comes close."}},
	"mend": {
		"spring": {"name": "Healing Spring", "desc": "Slower healing, but much more of it."},
		"bloom": {"name": "Blood Bloom", "desc": "Heals less, and hurts everything around you badly."}},
	"meteor": {
		"shower": {"name": "Meteor Shower", "desc": "Nine small rocks instead of one."},
		"moon": {"name": "Falling Moon", "desc": "Slower, and enormous.", "cost": 1.3, "cd": 1.4}},
	"void": {
		"pockets": {"name": "Pocket Holes", "desc": "Three small black holes."},
		"hunter": {"name": "Walking Hunger", "desc": "The black hole hunts monsters down."}},
	"star": {
		"morning": {"name": "Morning Star", "desc": "One star, as big as a house.", "cd": 0.8},
		"drizzle": {"name": "Star Drizzle", "desc": "Ten seconds of gentle, endless falling light."}},
}

## Blessings last for one trip into the Rift, and stack.
const BLESSINGS := {
	"power": {"name": "Roar", "desc": "+25% damage", "col": Color("ff8a3d")},
	"hp": {"name": "Second Heart", "desc": "+30% health, and heal it now", "col": Color("ff9dbb")},
	"cd": {"name": "Hurry", "desc": "Spells recharge 18% faster", "col": Color("b9c4ff")},
	"crit": {"name": "Cruelty", "desc": "+15% crit chance", "col": Color("ffe95c")},
	"mana": {"name": "Open Tap", "desc": "Mana returns 60% faster", "col": Color("7fb6ff")},
	"burn": {"name": "Everything Burns", "desc": "Every spell sets monsters alight", "col": Color("ff5f3a"), "max": 1},
	"chill": {"name": "Everything Freezes", "desc": "Every spell chills", "col": Color("8fe9ff"), "max": 1},
	"third": {"name": "Encore", "desc": "Every third spell repeats itself", "col": Color("b9a4ff"), "max": 1},
	"leech": {"name": "Hungry Ink", "desc": "Heal 2% of the damage you do", "col": Color("ff4f87"), "max": 3},
	"dash": {"name": "Restless", "desc": "+1 dash", "col": Color("b6f5c9"), "max": 2},
	"thorns": {"name": "Grudge", "desc": "Whatever hits you is blasted back", "col": Color("d8436b")},
	"surge": {"name": "Overflowing", "desc": "Surge fills twice as fast", "col": Color("ffd34d"), "max": 2},
	"sparks": {"name": "Loose Sparks", "desc": "Every spell also throws three hunting sparks", "col": Color("fff0b0"), "max": 3},
	"boom": {"name": "Unstable", "desc": "Monsters explode when they die", "col": Color("ff7a4d"), "max": 2},
	"gold": {"name": "Pay Day", "desc": "Twice the gold", "col": Color("ffd34d"), "max": 2},
}

## What can be behind a Rift door. bless = blessings earned. free = nothing to fight.
const ROOMS := {
	"fight": {"name": "Fight", "desc": "", "bless": 1, "col": Color("ff5d8f")},
	"hall": {"name": "Champions' Hall", "desc": "Every monster is elite. Two blessings", "bless": 2, "col": Color("ffb43a")},
	"hold": {"name": "Last Stand", "desc": "They keep coming. Survive 28 seconds. One blessing", "bless": 1, "col": Color("ff7a4d")},
	"hunt": {"name": "Imp Hunt", "desc": "Six Gilded Imps, 25 seconds. Catch four for a blessing", "bless": 1, "col": Color("ffd34d")},
	"altar": {"name": "Dark Altar", "desc": "No fight. Give up 15% of your health this trip for two blessings", "bless": 2, "free": true, "col": Color("c06bff")},
	"spring": {"name": "Quiet Spring", "desc": "No fight. Heal 60% of your health", "bless": 0, "free": true, "col": Color("8df59a")},
	"vault": {"name": "Vault", "desc": "No fight. Gold, essence, maybe a relic", "bless": 0, "free": true, "col": Color("ffe27a")},
	"boss": {"name": "Something big", "desc": "", "bless": 2, "col": Color("ff3f7f")},
}

## Omens change the rules of the open world for a while.
const OMENS := {
	"bloodmoon": {"name": "Blood Moon", "desc": "Twice the elites. Monsters hit harder and drop double gold", "col": Color("ff4f5a")},
	"feather": {"name": "Feather Wind", "desc": "You run faster and dashes come back twice as fast", "col": Color("b6f5c9")},
	"wildtide": {"name": "Wild Tide", "desc": "Your spells sometimes bring another one along", "col": Color("ff9df0")},
	"giants": {"name": "Day of Giants", "desc": "Fewer monsters, much bigger, worth twice the experience", "col": Color("cfa56a")},
	"swarm": {"name": "The Swarming", "desc": "Twice the monsters, half as tough", "col": Color("b6e04a")},
	"echoes": {"name": "Echoing Air", "desc": "One spell in four repeats itself", "col": Color("b9a4ff")},
	"starfall": {"name": "Loose Sky", "desc": "Stars fall on you and the monsters alike", "col": Color("fff0b0")},
	"deepwell": {"name": "Deep Well", "desc": "Mana floods back three times as fast", "col": Color("7fb6ff")},
}

## Deeds: before a ruler can be woken, a few different kinds must be done in its region.
const DEEDS := {
	"event": {"t": "Finish 2 world events", "n": 2},
	"camp": {"t": "Clear a monster camp", "n": 1},
	"runes": {"t": "Wake a rune circle", "n": 1},
	"chest": {"t": "Open 2 chests", "n": 2},
	"elite": {"t": "Defeat 4 elites", "n": 4},
	"rank": {"t": "Win 2 fights at style rank A or better", "n": 2},
	"duet": {"t": "Cast 5 duets", "n": 5},
	"break": {"t": "Break 4 big monsters", "n": 4},
}
const RIFT_GATE := 5           # Rift floor that must be cleared before the island's last boss

const RANKS := ["D", "C", "B", "A", "S", "SS"]
const RANK_COL := [Color("a9b8b6"), Color("8fe9ff"), Color("8df59a"), Color("ffd34d"), Color("ff8a3d"), Color("ff4f87")]

## Beaten rulers can be fought again, five times over, each worse than the last.
const NIGHTMARES := [
	{"muts": [], "t": "It remembers you"},
	{"muts": ["champions"], "t": "Its blows land a third harder"},
	{"muts": ["frenzy"], "t": "Everything moves 35% faster"},
	{"muts": ["glass"], "t": "Everyone deals double damage"},
	{"muts": ["champions", "frenzy"], "t": "Harder and faster. No mercy left"},
]
const NUMERALS := ["I", "II", "III", "IV", "V"]

const NEMESIS := ["Grix", "Old Marrow", "Skarn", "Mother Knuckle", "Vort", "The Grin", "Hask", "Little Doom", "Ruk", "Sorrowtooth"]
const RIVAL_LINES := ["\"You again? Try to keep up.\"", "\"I learned that one in a week.\"", "\"My sigils don't wobble.\"", "\"Draw, then. If you can.\"", "\"I have been practising.\"", "\"No more warm-ups.\""]
