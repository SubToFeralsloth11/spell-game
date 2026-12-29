class_name DB
## All the static game data: spells, monsters, bosses, boons, relics, reactions, contracts.

const REGIONS := ["Cloverlea", "The Drowned Mire", "Frosthollow", "Sunscar", "Gloomwood", "The Rift",
	"Windmeadow", "Stormspire", "Glasswing Gardens", "Ashen Reach", "The Forgeworks", "The Glass Throne", "The Paper Fields", "The Moonlit Archive", "The Last Page"]
const REGION_LEVEL := [1, 5, 9, 14, 19, 26, 29, 34, 39, 45, 51, 57, 63, 69, 75]
const REGION_MUSIC := ["meadow", "mire", "frost", "desert", "gloom", "boss", "sky", "storm", "sky", "ember", "forge", "ember", "paper", "archive", "archive"]
const REGION_COLOR := [Color("8cc152"), Color("9fb35a"), Color("9fdcf5"), Color("f2b04f"), Color("b57be0"), Color("ff5d8f"),
	Color("f0e08a"), Color("b9a4ff"), Color("ffb3d1"), Color("ff8f5c"), Color("e0b060"), Color("c78bff"), Color("f4efdf"), Color("9db4ff"), Color("ffd166")]

## The four worlds. Each new one opens when the last one's ruler falls.
const WORLDS := [
	{"name": "The Home Island", "need": "", "col": Color("8cc152"), "desc": "Where it all began.", "from": 1},
	{"name": "Skyreach", "need": "unspoken", "col": Color("ffe39a"), "desc": "Islands adrift in a sea of cloud. Something up there hoards the wind.", "from": 29},
	{"name": "Cinderdeep", "need": "glass_empress", "col": Color("ff8f5c"), "desc": "Black rock, rivers of fire, and machines nobody switched off.", "from": 45},
	{"name": "The Unwritten", "need": "vharax", "col": Color("b9c8ff"), "desc": "One long line of ink, winding in to the last page.", "from": 63},
]
const BOSS_ORDER := ["bramblemaw", "mother_mire", "rimewyrm", "colossus", "hollow_king", "unspoken", "roc_queen", "thunderlord", "glass_empress", "cinderjaw", "engine_nine", "vharax", "fold_wyrm", "archivist", "author"]
const DECK := 20               # how many sigils can be readied at once

const SPELL_ORDER := ["ember", "frost", "gale", "stone", "serpent", "ward", "storm", "mend", "meteor", "time", "void", "star", "tide", "guardian", "dragon", "nova",
	"blink", "haste", "grapple", "leap", "recall", "flight", "blades", "prism", "mirror", "venom", "mines", "quake", "thunderbird", "worldtree", "phoenix", "blacksun"]
const GRAND := ["tide", "guardian", "dragon", "nova", "thunderbird", "worldtree", "phoenix", "blacksun"]
const MOVES := ["blink", "haste", "grapple", "leap", "recall", "flight"]
const SPELL_REGION := {"frost": 0, "gale": 0, "stone": 0, "serpent": 1, "ward": 1, "storm": 2, "mend": 2, "meteor": 3, "time": 3, "void": 4, "star": 4,
	"blink": 0, "haste": 1, "grapple": 2, "leap": 3, "recall": 4, "flight": 6, "blades": 6, "prism": 7, "mirror": 8, "venom": 9, "mines": 10, "quake": 11}
const SPELLS := {
	"ember": {"name": "Ember", "draw": "Quick swipe", "color": Color("ff8a3d"), "mana": 5, "cd": 0.0, "el": "fire",
		"desc": "Throws a firebolt where you swipe. Sets enemies alight.", "ups": ["", "Bolts fly further and pierce one enemy", "Splits into three bolts", "Burns last twice as long", "Bolts explode on impact"]},
	"frost": {"name": "Frost Fan", "draw": "Draw a V", "color": Color("8fe9ff"), "mana": 14, "cd": 1.6, "el": "ice",
		"desc": "A fan of ice shards. Four hits freeze an enemy solid.", "ups": ["", "Two more shards", "Shards bounce to a second enemy", "Freeze lasts longer", "Fires a second fan"]},
	"gale": {"name": "Gale", "draw": "Draw a circle", "color": Color("b6f5c9"), "mana": 20, "cd": 5.0, "el": "wind",
		"desc": "A whirlwind that drags enemies together. Fire makes it burn.", "ups": ["", "Wider pull", "Lasts longer", "Wanders toward enemies", "Bursts at the end, throwing enemies away"]},
	"stone": {"name": "Stone Fangs", "draw": "Draw a peak (upside-down V)", "color": Color("e0b27a"), "mana": 18, "cd": 3.0, "el": "earth",
		"desc": "Spikes rip through the ground in a line and stun. Shatters frozen enemies.", "ups": ["", "Longer line", "Longer stun", "Three lines in a fork", "Spikes erupt a second time"]},
	"serpent": {"name": "Serpent Spirits", "draw": "Draw an S", "color": Color("7ef0a4"), "mana": 22, "cd": 4.5, "el": "spirit",
		"desc": "Spirits that hunt enemies on their own.", "ups": ["", "One more spirit", "Spirits hit twice", "Two more spirits", "Spirits return some health"]},
	"ward": {"name": "Mirror Ward", "draw": "Draw a square", "color": Color("ffd98a"), "mana": 26, "cd": 11.0, "el": "light",
		"desc": "A dome that throws enemy shots back at them.", "ups": ["", "Lasts longer", "Slowly heals you inside", "Bigger dome", "Shatters outward when it ends"]},
	"storm": {"name": "Stormchain", "draw": "Draw a Z", "color": Color("ffe95c"), "mana": 24, "cd": 3.6, "el": "storm",
		"desc": "Lightning that leaps between enemies. Leaps further through chilled ones.", "ups": ["", "Two more leaps", "Shocks stun briefly", "Two more leaps", "Strikes again a moment later"]},
	"mend": {"name": "Mend", "draw": "Draw a heart", "color": Color("ff9dbb"), "mana": 34, "cd": 14.0, "el": "life",
		"desc": "Heals you, more for a cleaner heart.", "ups": ["", "Stronger healing", "Also heals over time", "Next hit is blocked", "Healing blooms hurt nearby enemies"]},
	"meteor": {"name": "Meteor", "draw": "Draw a triangle", "color": Color("ff5f3a"), "mana": 40, "cd": 9.0, "el": "fire",
		"desc": "Calls down a huge rock. Slow, but hits like a mountain.", "ups": ["", "Bigger crater", "Leaves burning ground", "Falls faster", "Two small meteors follow"]},
	"time": {"name": "Slow Hour", "draw": "Draw a sideways 8", "color": Color("b9c4ff"), "mana": 32, "cd": 15.0, "el": "time",
		"desc": "Everything but you nearly stops.", "ups": ["", "Lasts longer", "Mana returns faster while active", "Lasts longer", "Slowed enemies take more damage"]},
	"void": {"name": "Hungering Void", "draw": "Draw a spiral", "color": Color("c08bff"), "mana": 44, "cd": 12.0, "el": "void",
		"desc": "A black hole that swallows a crowd, then collapses.", "ups": ["", "Stronger pull", "Bigger collapse", "Lasts longer", "Swallows enemy shots"]},
	"star": {"name": "Starfall", "draw": "Draw a five-point star", "color": Color("fff0b0"), "mana": 55, "cd": 18.0, "el": "light",
		"desc": "The sky empties itself on everything you can see.", "ups": ["", "Five more stars", "Stars stun", "Five more stars", "Stars drop healing motes"]},
	"tide": {"name": "Leviathan Tide", "draw": "Draw a fish in one line", "color": Color("4fd0e8"), "mana": 48, "cd": 14.0, "el": "ice",
		"desc": "Grand spell. A wall of sea sweeps everything away and washes enemy shots out of the air.", "ups": ["", "Wider wave", "Chills twice as hard", "A second wave", "Carries enemies further and stuns"]},
	"guardian": {"name": "Stone Guardian", "draw": "Draw an hourglass", "color": Color("ffcf8a"), "mana": 55, "cd": 26.0, "el": "earth",
		"desc": "Grand spell. A golem fights at your side.", "ups": ["", "Stays longer", "Hits harder", "Slams stun", "Two guardians"]},
	"dragon": {"name": "Dragon's Breath", "draw": "Draw a crown (W)", "color": Color("ff6a2a"), "mana": 50, "cd": 16.0, "el": "fire",
		"desc": "Grand spell. Breathe a roaring cone of fire that follows your foes.", "ups": ["", "Longer reach", "Burns longer", "Wider cone", "White-hot: half again the damage"]},
	"nova": {"name": "Worldbreaker", "draw": "Draw a seven-point star", "color": Color("ffffff"), "mana": 80, "cd": 40.0, "el": "light",
		"desc": "Grand spell. The hardest sigil there is. Everything around you simply stops being.", "ups": ["", "Bigger blast", "Heals you for what it takes", "Charges faster", "Resets every other cooldown"]},
	"blink": {"name": "Blink", "draw": "Draw an arrowhead: >", "color": Color("9fe0ff"), "mana": 12, "cd": 3.0, "el": "wind", "pose": "thrust",
		"desc": "Vanish and reappear a good way ahead, hurting whatever you pass through.", "ups": ["", "Goes further", "Leaves a blast where you were", "Next spell hits 30% harder", "Can be cast twice in a row"]},
	"haste": {"name": "Quicksilver", "draw": "Draw an N", "color": Color("fff27a"), "mana": 20, "cd": 14.0, "el": "wind", "pose": "cross",
		"desc": "Run half again as fast, with spells recharging quicker. Your afterimages burn what they touch.", "ups": ["", "Lasts longer", "Spells recharge faster still", "Lasts longer", "Dashes refill twice as fast"]},
	"grapple": {"name": "Thornlash", "draw": "Draw an L", "color": Color("8fdc6a"), "mana": 14, "cd": 3.5, "el": "earth", "pose": "pull",
		"desc": "A vine hook. Drags small monsters to you, and drags you to big ones.", "ups": ["", "Reaches further", "Stuns what it hooks", "Hooks two more enemies", "You land with a slam"]},
	"leap": {"name": "Skyleap", "draw": "Draw three stairs", "color": Color("ffc98a"), "mana": 22, "cd": 6.0, "el": "earth", "pose": "slam",
		"desc": "Jump over everything, even open sea, and come down like a boulder.", "ups": ["", "Wider landing", "Jumps further", "Landing stuns", "The ground answers with spikes"]},
	"recall": {"name": "Echo Step", "draw": "Draw an arrowhead: <", "color": Color("b9a4ff"), "mana": 16, "cd": 9.0, "el": "time", "pose": "cross",
		"desc": "Leave an echo of yourself. Draw it again to snap back to it with the health you had.", "ups": ["", "The echo waits longer", "Snapping back explodes", "Restores mana too", "The echo casts Ember while it waits"]},
	"flight": {"name": "Phoenix Wings", "draw": "Draw a loop, like a cursive l", "color": Color("ffb05a"), "mana": 30, "cd": 16.0, "el": "fire", "pose": "raise",
		"desc": "Burning wings carry you over sea, rocks and monsters, dropping fire as you go.", "ups": ["", "Fly longer", "Fly faster", "Fly longer", "Land in a burst of flame"]},
	"blades": {"name": "Spirit Blades", "draw": "Draw a 3", "color": Color("7ff0e0"), "mana": 28, "cd": 11.0, "el": "spirit", "pose": "spin",
		"desc": "Swords circle you, cutting everything close and swatting shots away.", "ups": ["", "One more blade", "Lasts longer", "Two more blades", "They fly out when they finish"]},
	"prism": {"name": "Prism Ray", "draw": "Draw a corner: across, then down", "color": Color("ff9df0"), "mana": 34, "cd": 9.0, "el": "light", "pose": "thrust",
		"desc": "A ray of every colour that sweeps toward your enemies and passes straight through them.", "ups": ["", "Longer ray", "Lasts longer", "Splits into three rays", "Burns, chills and shocks at once"]},
	"mirror": {"name": "Mirror Self", "draw": "Draw a horseshoe with feet", "color": Color("c9d8ff"), "mana": 40, "cd": 20.0, "el": "light", "pose": "cross",
		"desc": "A second you, who throws a weaker copy of every spell you cast.", "ups": ["", "Stays longer", "Copies hit harder", "Monsters chase it instead", "Two copies"]},
	"venom": {"name": "Witchbrew", "draw": "Draw one wave: ~", "color": Color("b6e04a"), "mana": 24, "cd": 6.0, "el": "venom", "pose": "throw",
		"desc": "A flask that bursts into poison. Venom stacks up, and fire sets it off.", "ups": ["", "Bigger cloud", "Lasts longer", "Poisoned enemies hit softer", "Three flasks"]},
	"mines": {"name": "Rune Mines", "draw": "Draw a 9", "color": Color("d08bff"), "mana": 26, "cd": 8.0, "el": "void", "pose": "slam",
		"desc": "Scatters runes that blow up under the first thing to step near.", "ups": ["", "One more mine", "Bigger blasts", "Two more mines", "Blasts set each other off, hitting harder each time"]},
	"quake": {"name": "Heartquake", "draw": "Draw three sharp peaks", "color": Color("ff8f6b"), "mana": 44, "cd": 13.0, "el": "earth", "pose": "slam",
		"desc": "Three shockwaves, each wider than the last. Breaks big monsters' balance like nothing else.", "ups": ["", "Wider waves", "Waves stun", "A fourth wave", "The last wave hits twice as hard"]},
	"thunderbird": {"name": "Thunderbird", "draw": "Draw a three-leaf clover", "color": Color("ffe95c"), "mana": 60, "cd": 26.0, "el": "storm", "pose": "raise",
		"desc": "Grand spell. A bird made of storm circles overhead and strikes whatever it likes.", "ups": ["", "Stays longer", "Strikes faster", "Stays longer", "Every strike leaps to two more"]},
	"worldtree": {"name": "World Tree", "draw": "Draw a four-leaf clover", "color": Color("9dfc9a"), "mana": 64, "cd": 34.0, "el": "life", "pose": "raise",
		"desc": "Grand spell. A tree of light. It heals you, roots monsters, and its fruit falls on them.", "ups": ["", "Stands longer", "Heals more", "Wider roots", "Blocks every enemy shot under it"]},
	"phoenix": {"name": "Phoenix Rite", "draw": "Draw two mountain peaks: M", "color": Color("ff9a3d"), "mana": 70, "cd": 36.0, "el": "fire", "pose": "raise",
		"desc": "Grand spell. A firebird tears across the field. If you fall within 20 seconds, it gives you your life back.", "ups": ["", "Wider wings", "Heals you as it passes", "Flies back again", "Protects you for 40 seconds"]},
	"blacksun": {"name": "Black Sun", "draw": "Draw three loops, like a spring", "color": Color("ff6ad5"), "mana": 90, "cd": 45.0, "el": "void", "pose": "raise",
		"desc": "Grand spell. An eclipse hangs over the field, drinking the life of everything under it before it falls.", "ups": ["", "Bigger", "Drinks faster", "Feeds you half of what it drinks", "The fall hits half again as hard"]},
}

const REACTIONS := {
	"shatter": {"name": "Shatter", "hint": "Freeze something, then hit it with stone.", "color": Color("bff4ff")},
	"steam": {"name": "Steamburst", "hint": "Fire meets a chilled enemy.", "color": Color("ffffff")},
	"firestorm": {"name": "Firestorm", "hint": "Throw fire into a gale.", "color": Color("ff9a3d")},
	"overload": {"name": "Overload", "hint": "Lightning finds something burning.", "color": Color("ffb0f0")},
	"conduct": {"name": "Superconduct", "hint": "Lightning finds something chilled.", "color": Color("9ff0ff")},
	"eclipse": {"name": "Eclipse", "hint": "Drop a meteor or stars into the void.", "color": Color("d59bff")},
	"combust": {"name": "Combustion", "hint": "Set fire to a poisoned enemy.", "color": Color("c8ff5a")},
	"toxic": {"name": "Frostbite", "hint": "Poison something that is chilled.", "color": Color("9fffe0")},
	"plasma": {"name": "Static Bloom", "hint": "Lightning finds something poisoned.", "color": Color("eaff7a")},
}

## Duets: two spells drawn one after the other, within three seconds.
const DUETS := {
	"flashfire": {"a": "blink", "b": "ember", "name": "Flashfire", "desc": "Bolts burst out of you in every direction.", "color": Color("ffb06a")},
	"blizzard": {"a": "gale", "b": "frost", "name": "Blizzard", "desc": "The whirlwind fills with ice.", "color": Color("bfeeff")},
	"cataclysm": {"a": "stone", "b": "meteor", "name": "Cataclysm", "desc": "More rocks follow the first.", "color": Color("ff8a5a")},
	"thunderdrop": {"a": "storm", "b": "leap", "name": "Thunderdrop", "desc": "You land in a crown of lightning.", "color": Color("fff07a")},
	"razorwind": {"a": "haste", "b": "blades", "name": "Razorwind", "desc": "Twice the blades, twice the speed.", "color": Color("a0fff0")},
	"spring": {"a": "serpent", "b": "mend", "name": "Spirit Spring", "desc": "Healing calls more spirits to hunt.", "color": Color("b0ffc4")},
	"cage": {"a": "ward", "b": "storm", "name": "Storm Cage", "desc": "Lightning stuns everything around your ward.", "color": Color("ffe9a0")},
	"anchor": {"a": "grapple", "b": "stone", "name": "Anchor Drop", "desc": "A ring of spikes erupts around you.", "color": Color("e8c890")},
	"skyfall": {"a": "flight", "b": "meteor", "name": "Skyfall", "desc": "Meteors rain under your wings.", "color": Color("ff9a5a")},
	"permafrost": {"a": "quake", "b": "frost", "name": "Permafrost", "desc": "Everything near you freezes solid.", "color": Color("dff8ff")},
	"kaleidoscope": {"a": "ward", "b": "prism", "name": "Kaleidoscope", "desc": "The ray bounces off your ward in eight directions.", "color": Color("ffb0f4")},
	"minefield": {"a": "gale", "b": "mines", "name": "Minefield", "desc": "The wind scatters twice as many mines.", "color": Color("dfa8ff")},
	"undertow": {"a": "void", "b": "tide", "name": "Undertow", "desc": "The wave comes from both sides.", "color": Color("7fd0ff")},
	"twilight": {"a": "time", "b": "star", "name": "Stopped Sky", "desc": "Stars fall all at once.", "color": Color("fff4c8")},
}

# ai, anim, hp, dmg, speed, radius, height for bars, scale, xp, gold
const ENEMIES := {
	"slime": {"name": "Mosslime", "region": 0, "ai": "hop", "anim": "hop", "hp": 34, "dmg": 10, "spd": 4.2, "r": .6, "h": 1.5, "s": 1.0, "xp": 7, "gold": 3, "col": Color("6fcf4b")},
	"boar": {"name": "Thornboar", "region": 0, "ai": "charge", "anim": "quad", "hp": 62, "dmg": 18, "spd": 3.4, "r": .8, "h": 2.1, "s": 1.0, "xp": 13, "gold": 5, "col": Color("a8704a")},
	"spore": {"name": "Sporecap", "region": 0, "ai": "lob", "anim": "hop", "hp": 40, "dmg": 12, "spd": 1.2, "r": .6, "h": 1.9, "s": 1.05, "xp": 10, "gold": 4, "col": Color("d8436b")},
	"toad": {"name": "Bogtoad", "region": 1, "ai": "leap", "anim": "quad", "hp": 58, "dmg": 15, "spd": 3.0, "r": .8, "h": 1.8, "s": 1.05, "xp": 13, "gold": 5, "col": Color("8fb04a")},
	"wisp": {"name": "Mirewisp", "region": 1, "ai": "heal", "anim": "float", "hp": 34, "dmg": 11, "spd": 4.0, "r": .5, "h": 2.2, "s": 1.0, "xp": 14, "gold": 6, "col": Color("6ff0b4")},
	"hexer": {"name": "Hexer", "region": 1, "ai": "shaman", "anim": "biped", "hp": 52, "dmg": 16, "spd": 2.6, "r": .55, "h": 2.4, "s": 1.05, "xp": 18, "gold": 8, "col": Color("c06bff")},
	"wolf": {"name": "Rimewolf", "region": 2, "ai": "pack", "anim": "quad", "hp": 56, "dmg": 13, "spd": 6.6, "r": .65, "h": 1.9, "s": 1.05, "xp": 12, "gold": 5, "col": Color("a8f0ff")},
	"golem": {"name": "Glacier Golem", "region": 2, "ai": "slam", "anim": "biped", "hp": 150, "dmg": 26, "spd": 2.0, "r": 1.2, "h": 2.9, "s": 1.15, "xp": 32, "gold": 13, "col": Color("a9cbe0")},
	"shardling": {"name": "Shardling", "region": 2, "ai": "snipe", "anim": "float", "hp": 50, "dmg": 19, "spd": 3.4, "r": .5, "h": 2.3, "s": 1.05, "xp": 15, "gold": 6, "col": Color("9fe8ff")},
	"scarab": {"name": "Scarab", "region": 3, "ai": "burrow", "anim": "quad", "hp": 54, "dmg": 16, "spd": 5.4, "r": .65, "h": 1.4, "s": 1.05, "xp": 13, "gold": 6, "col": Color("4fb3d9")},
	"djinn": {"name": "Dune Djinn", "region": 3, "ai": "tornado", "anim": "float", "hp": 74, "dmg": 17, "spd": 3.8, "r": .6, "h": 2.8, "s": 1.05, "xp": 20, "gold": 9, "col": Color("f0c777")},
	"archer": {"name": "Bone Archer", "region": 3, "ai": "volley", "anim": "biped", "hp": 46, "dmg": 13, "spd": 3.4, "r": .5, "h": 2.2, "s": 1.05, "xp": 15, "gold": 7, "col": Color("ff8a3d")},
	"shade": {"name": "Shade", "region": 4, "ai": "stealth", "anim": "float", "hp": 88, "dmg": 22, "spd": 5.2, "r": .55, "h": 2.2, "s": 1.05, "xp": 18, "gold": 8, "col": Color("ff4f87")},
	"bat": {"name": "Duskbat", "region": 4, "ai": "swarm", "anim": "fly", "hp": 38, "dmg": 10, "spd": 7.4, "r": .45, "h": 2.0, "s": 1.0, "xp": 8, "gold": 3, "col": Color("b98ad6")},
	"treant": {"name": "Grudgewood", "region": 4, "ai": "root", "anim": "biped", "hp": 215, "dmg": 25, "spd": 1.8, "r": 1.1, "h": 3.7, "s": 1.0, "xp": 36, "gold": 15, "col": Color("ffb347")},
	"zephyr": {"name": "Zephyrling", "region": 6, "ai": "tornado", "anim": "float", "hp": 78, "dmg": 15, "spd": 4.4, "r": 0.55, "h": 2.2, "s": 1.0, "xp": 20, "gold": 9, "col": Color("b8ffe0")},
	"ram": {"name": "Cloudram", "region": 6, "ai": "charge", "anim": "quad", "hp": 120, "dmg": 21, "spd": 3.8, "r": 0.90, "h": 2.1, "s": 1.0, "xp": 24, "gold": 10, "col": Color("ffe6a0")},
	"kite": {"name": "Skykite", "region": 6, "ai": "bomber", "anim": "fly", "hp": 66, "dmg": 16, "spd": 6.0, "r": 0.70, "h": 2.4, "s": 1.0, "xp": 20, "gold": 9, "col": Color("ff9d6a")},
	"stormknight": {"name": "Storm Knight", "region": 7, "ai": "shield", "anim": "biped", "hp": 190, "dmg": 24, "spd": 2.7, "r": 0.95, "h": 2.7, "s": 1.0, "xp": 36, "gold": 16, "col": Color("b9a4ff")},
	"eel": {"name": "Volt Eel", "region": 7, "ai": "pack", "anim": "quad", "hp": 84, "dmg": 17, "spd": 7.0, "r": 0.70, "h": 1.7, "s": 1.0, "xp": 21, "gold": 9, "col": Color("ffe95c")},
	"coil": {"name": "Coil Totem", "region": 7, "ai": "turret", "anim": "hop", "hp": 150, "dmg": 17, "spd": 0.0, "r": 0.80, "h": 2.7, "s": 1.0, "xp": 28, "gold": 13, "col": Color("ffd05a")},
	"glassmoth": {"name": "Glasswing Moth", "region": 8, "ai": "swarm", "anim": "fly", "hp": 60, "dmg": 14, "spd": 8.0, "r": 0.50, "h": 2.1, "s": 1.0, "xp": 15, "gold": 7, "col": Color("ff9dd0")},
	"mantis": {"name": "Mirror Mantis", "region": 8, "ai": "duel", "anim": "quad", "hp": 150, "dmg": 21, "spd": 5.6, "r": 0.80, "h": 2.4, "s": 1.0, "xp": 34, "gold": 15, "col": Color("b8fff4")},
	"razorbloom": {"name": "Razorbloom", "region": 8, "ai": "miner", "anim": "hop", "hp": 110, "dmg": 20, "spd": 2.4, "r": 0.70, "h": 1.9, "s": 1.0, "xp": 26, "gold": 12, "col": Color("ff6f9f")},
	"cinder": {"name": "Cinderling", "region": 9, "ai": "kamikaze", "anim": "biped", "hp": 48, "dmg": 30, "spd": 6.4, "r": 0.50, "h": 1.5, "s": 1.0, "xp": 16, "gold": 8, "col": Color("ff8a3d")},
	"ashhound": {"name": "Ash Hound", "region": 9, "ai": "pack", "anim": "quad", "hp": 96, "dmg": 18, "spd": 7.4, "r": 0.70, "h": 1.9, "s": 1.0, "xp": 22, "gold": 10, "col": Color("ff7a3a")},
	"salamander": {"name": "Lava Salamander", "region": 9, "ai": "breath", "anim": "quad", "hp": 165, "dmg": 19, "spd": 3.2, "r": 0.95, "h": 1.8, "s": 1.0, "xp": 32, "gold": 15, "col": Color("ff9a3d")},
	"automaton": {"name": "Automaton", "region": 10, "ai": "slam", "anim": "biped", "hp": 270, "dmg": 29, "spd": 2.5, "r": 1.15, "h": 3.1, "s": 1.0, "xp": 46, "gold": 22, "col": Color("ffc45a")},
	"sawling": {"name": "Sawling", "region": 10, "ai": "bounce", "anim": "hop", "hp": 110, "dmg": 22, "spd": 3.6, "r": 0.70, "h": 1.6, "s": 1.0, "xp": 26, "gold": 13, "col": Color("e8c070")},
	"gunner": {"name": "Rivet Gunner", "region": 10, "ai": "gatling", "anim": "biped", "hp": 120, "dmg": 13, "spd": 3.0, "r": 0.60, "h": 2.4, "s": 1.0, "xp": 30, "gold": 15, "col": Color("ffd27a")},
	"magus": {"name": "Obsidian Magus", "region": 11, "ai": "shaman", "anim": "float", "hp": 130, "dmg": 23, "spd": 3.2, "r": 0.60, "h": 2.8, "s": 1.0, "xp": 36, "gold": 17, "col": Color("c78bff")},
	"revenant": {"name": "Chained Revenant", "region": 11, "ai": "hook", "anim": "biped", "hp": 185, "dmg": 25, "spd": 3.4, "r": 0.75, "h": 2.7, "s": 1.0, "xp": 40, "gold": 19, "col": Color("ff7a4a")},
	"drake": {"name": "Ember Drake", "region": 11, "ai": "strafe", "anim": "fly", "hp": 150, "dmg": 22, "spd": 6.2, "r": 0.90, "h": 2.6, "s": 1.0, "xp": 40, "gold": 19, "col": Color("ff8f4a")},
	"crane": {"name": "Paper Crane", "region": 12, "ai": "swarm", "anim": "fly", "hp": 82, "dmg": 16, "spd": 8.4, "r": 0.55, "h": 2.1, "s": 1.0, "xp": 20, "gold": 10, "col": Color("ffffff")},
	"scribble": {"name": "Scribble", "region": 12, "ai": "leap", "anim": "quad", "hp": 140, "dmg": 21, "spd": 4.4, "r": 0.85, "h": 1.8, "s": 1.0, "xp": 30, "gold": 15, "col": Color("8a86a8")},
	"inkling": {"name": "Inkling", "region": 12, "ai": "hop", "anim": "hop", "hp": 110, "dmg": 18, "spd": 5.2, "r": 0.65, "h": 1.4, "s": 1.0, "xp": 24, "gold": 12, "col": Color("7a78c0")},
	"tome": {"name": "Biting Tome", "region": 13, "ai": "volley", "anim": "fly", "hp": 125, "dmg": 18, "spd": 4.6, "r": 0.60, "h": 2.1, "s": 1.0, "xp": 32, "gold": 16, "col": Color("b9a0ff")},
	"librarian": {"name": "The Hushed", "region": 13, "ai": "silence", "anim": "float", "hp": 165, "dmg": 22, "spd": 3.4, "r": 0.60, "h": 2.8, "s": 1.0, "xp": 42, "gold": 20, "col": Color("9db4ff")},
	"sentinel": {"name": "Star Sentinel", "region": 13, "ai": "beam", "anim": "biped", "hp": 260, "dmg": 25, "spd": 2.6, "r": 1.00, "h": 3.1, "s": 1.0, "xp": 54, "gold": 26, "col": Color("cfe0ff")},
	"quillhand": {"name": "The Editor's Hand", "region": 14, "ai": "cross", "anim": "float", "hp": 200, "dmg": 25, "spd": 4.6, "r": 0.90, "h": 2.6, "s": 1.0, "xp": 50, "gold": 25, "col": Color("ffd166")},
	"doppel": {"name": "Your Shadow", "region": 14, "ai": "mage", "anim": "biped", "hp": 190, "dmg": 23, "spd": 5.4, "r": 0.55, "h": 2.3, "s": 1.0, "xp": 56, "gold": 30, "col": Color("ff4f6a")},
	"blank": {"name": "The Blank", "region": 14, "ai": "shock", "anim": "biped", "hp": 340, "dmg": 31, "spd": 2.6, "r": 1.20, "h": 3.2, "s": 1.0, "xp": 70, "gold": 34, "col": Color("ffffff")},
	"imp": {"name": "Gilded Imp", "region": -1, "ai": "flee", "anim": "biped", "hp": 60, "dmg": 0, "spd": 7.0, "r": .5, "h": 1.9, "s": 1.0, "xp": 30, "gold": 60, "col": Color("ffd34d")},
}

const BOSSES := {
	"bramblemaw": {"name": "Bramblemaw", "title": "The Garden That Bites", "region": 0, "lv": 5, "hp": 620, "dmg": 18, "spd": 3.4, "r": 1.9, "h": 4.2, "s": 1.0, "anim": "quad", "locks": 2, "col": Color("d8436b"), "relic": "thornheart",
		"moves": ["charge", "lob3", "summon", "cone"], "adds": ["slime", "spore"]},
	"mother_mire": {"name": "Mother Mire", "title": "She Who Was Never Dry", "region": 1, "lv": 9, "hp": 760, "dmg": 20, "spd": 2.6, "r": 2.2, "h": 4.4, "s": 1.05, "anim": "quad", "locks": 3, "col": Color("9fd36b"), "relic": "mirecrown", "teaches": "tide",
		"moves": ["leap", "pools", "tongue", "summon", "ring"], "adds": ["toad", "wisp"]},
	"rimewyrm": {"name": "Rimewyrm", "title": "Winter's Long Throat", "region": 2, "lv": 14, "hp": 880, "dmg": 22, "spd": 7.0, "r": 1.4, "h": 3.4, "s": 1.25, "anim": "worm", "locks": 3, "col": Color("9ff0ff"), "relic": "wyrmfang", "worm": ["wyrm_head", "wyrm_seg"], "teaches": "guardian",
		"moves": ["burrow", "fan", "icicles", "sweep"], "adds": ["shardling", "wolf"]},
	"colossus": {"name": "Sun Colossus", "title": "Noon Given Hands", "region": 3, "lv": 19, "hp": 1350, "dmg": 25, "spd": 2.4, "r": 2.0, "h": 6.2, "s": 1.0, "anim": "biped", "locks": 3, "col": Color("ffb347"), "relic": "sunstone", "teaches": "dragon",
		"moves": ["slam", "beams", "shockwave", "meteors", "summon"], "adds": ["scarab", "archer"]},
	"hollow_king": {"name": "The Hollow King", "title": "Crowned by What He Lost", "region": 4, "lv": 24, "hp": 1950, "dmg": 27, "spd": 4.4, "r": 1.3, "h": 5.8, "s": 1.0, "anim": "float", "locks": 4, "col": Color("b46bff"), "relic": "hollowcrown", "teaches": "nova",
		"moves": ["blink", "orbs", "cross", "summon", "ring"], "adds": ["shade", "bat"]},
	"unspoken": {"name": "The Unspoken", "title": "The Word Before Magic", "region": 5, "lv": 28, "hp": 2600, "dmg": 29, "spd": 2.8, "r": 2.0, "h": 6.2, "s": 1.0, "anim": "float", "locks": 5, "col": Color("ff3f7f"), "relic": "firstword", "phases": 5,
		"moves": ["beams", "spiral", "meteors", "cross", "blink", "summon", "shockwave", "icicles"], "adds": ["wolf", "scarab", "shade", "wisp"]},
	"roc_queen": {"name": "The Roc Queen", "title": "Every Feather a Blade", "region": 6, "lv": 33, "hp": 2300, "dmg": 27, "spd": 5.0, "r": 2.0, "h": 5.4, "s": 1.0, "anim": "fly", "locks": 4, "col": Color("ffd98a"), "relic": "stormplume",
		"moves": ["bombrun", "dashes", "wall", "fan", "summon"], "adds": ["kite", "zephyr"]},
	"thunderlord": {"name": "Vane, Lord of Thunder", "title": "The Weather With a Grudge", "region": 7, "lv": 38, "hp": 2650, "dmg": 28, "spd": 3.4, "r": 1.9, "h": 6.2, "s": 1.0, "anim": "biped", "locks": 4, "col": Color("b9a4ff"), "relic": "thunderheart", "teaches": "thunderbird",
		"moves": ["slam", "lanes", "shockwave", "cross", "dashes", "summon"], "adds": ["eel", "stormknight"]},
	"glass_empress": {"name": "The Glass Empress", "title": "Beauty That Cuts Both Ways", "region": 8, "lv": 44, "hp": 3000, "dmg": 29, "spd": 4.2, "r": 1.6, "h": 6.0, "s": 1.0, "anim": "float", "locks": 5, "col": Color("ffa8d8"), "relic": "glass_slipper", "teaches": "worldtree",
		"moves": ["mirrors", "blink", "wall", "beams", "ring", "summon"], "adds": ["glassmoth", "mantis"]},
	"cinderjaw": {"name": "Cinderjaw", "title": "Three Mouths, One Hunger", "region": 9, "lv": 50, "hp": 3100, "dmg": 30, "spd": 5.0, "r": 2.0, "h": 4.4, "s": 1.0, "anim": "quad", "locks": 5, "col": Color("ff7a3a"), "relic": "cinderfang",
		"moves": ["charge", "inferno", "cone", "meteors", "leap", "summon"], "adds": ["cinder", "ashhound"]},
	"engine_nine": {"name": "Engine No. 9", "title": "Still On Schedule", "region": 10, "lv": 56, "hp": 3500, "dmg": 31, "spd": 3.0, "r": 2.1, "h": 6.4, "s": 1.0, "anim": "biped", "locks": 5, "col": Color("ffc45a"), "relic": "clockheart",
		"moves": ["charge", "slam", "wall", "lanes", "spiral", "summon"], "adds": ["sawling", "gunner"]},
	"vharax": {"name": "Vharax", "title": "The Mountain That Flew", "region": 11, "lv": 62, "hp": 3900, "dmg": 32, "spd": 5.4, "r": 2.3, "h": 5.8, "s": 1.0, "anim": "fly", "locks": 6, "col": Color("ff6a3a"), "relic": "obsidian_scale", "teaches": "phoenix",
		"moves": ["bombrun", "inferno", "cone", "dashes", "meteors", "pull", "summon"], "adds": ["drake", "magus"]},
	"fold_wyrm": {"name": "The Folded Wyrm", "title": "A Thousand Creases Deep", "region": 12, "lv": 68, "hp": 3800, "dmg": 33, "spd": 7.6, "r": 1.4, "h": 3.4, "s": 1.25, "anim": "worm", "locks": 5, "col": Color("ff8a7a"), "relic": "paper_crane", "worm": ["fold_head", "fold_seg"],
		"moves": ["burrow", "fan", "wall", "sweep", "starfield"], "adds": ["crane", "inkling"]},
	"archivist": {"name": "The Archivist", "title": "Who Has Read You Already", "region": 13, "lv": 74, "hp": 4300, "dmg": 34, "spd": 3.6, "r": 1.7, "h": 6.2, "s": 1.0, "anim": "float", "locks": 6, "col": Color("9db4ff"), "relic": "library_card", "teaches": "blacksun",
		"moves": ["starfield", "mirrors", "lanes", "orbs", "spiral", "pull", "summon"], "adds": ["tome", "librarian"]},
	"author": {"name": "The Author", "title": "It Was Always Going To End Here", "region": 14, "lv": 80, "hp": 5200, "dmg": 35, "spd": 3.6, "r": 2.0, "h": 6.6, "s": 1.0, "anim": "float", "locks": 6, "col": Color("ffd166"), "relic": "final_page", "phases": 5,
		"moves": ["pull", "wall", "mirrors", "beams", "starfield", "lanes", "inferno", "cross", "spiral", "summon"], "adds": ["doppel", "quillhand", "inkling"]},
}

const AFFIXES := {
	"sealed": {"name": "Sealed", "col": Color("ffe27a"), "desc": "Draw the sigils above it to break its shield."},
	"swift": {"name": "Swift", "col": Color("8fe9ff"), "desc": "Moves and strikes faster."},
	"volatile": {"name": "Volatile", "col": Color("ff7a4d"), "desc": "Explodes when it dies."},
	"vampiric": {"name": "Vampiric", "col": Color("ff4f87"), "desc": "Heals when it hurts you."},
	"warded": {"name": "Warded", "col": Color("ffd98a"), "desc": "Only parries and reactions hurt it much."},
	"frenzied": {"name": "Frenzied", "col": Color("ff5f3a"), "desc": "Hits harder the more it is hurt."},
	"shielded": {"name": "Shielded", "col": Color("b9c4ff"), "desc": "A shield soaks damage, and comes back if you wait."},
	"stormy": {"name": "Stormy", "col": Color("ffe95c"), "desc": "Calls lightning down on you."},
}

# Boons: pick one of three at every level. max = how many times it can be taken.
const BOONS := {
	"power": {"name": "Louder Magic", "desc": "+10% spell damage", "max": 8, "col": Color("ff8a3d")},
	"hp": {"name": "Thick Robe", "desc": "+22 max health", "max": 6, "col": Color("ff9dbb")},
	"mana": {"name": "Deep Well", "desc": "+15 max mana, +10% mana regen", "max": 5, "col": Color("8fb6ff")},
	"crit": {"name": "Keen Ink", "desc": "+7% chance to crit", "max": 5, "col": Color("ffe95c")},
	"artist": {"name": "Artist's Hand", "desc": "Perfect sigils hit 20% harder", "max": 4, "col": Color("ffd98a")},
	"echo": {"name": "Long Echo", "desc": "The Resonance beat is easier to hit", "max": 3, "col": Color("b6f5c9")},
	"crescendo": {"name": "Crescendo", "desc": "+1 max Resonance", "max": 3, "col": Color("ffb43a")},
	"parry_nova": {"name": "Ringing Parry", "desc": "Parries release a shockwave", "max": 3, "col": Color("ffffff")},
	"parry_heal": {"name": "Second Breath", "desc": "Parries heal 5 health", "max": 3, "col": Color("ff9dbb")},
	"dash": {"name": "Spare Step", "desc": "+1 dash charge", "max": 2, "col": Color("b6f5c9")},
	"dash_fire": {"name": "Hot Heels", "desc": "Dashing leaves a trail of fire", "max": 2, "col": Color("ff8a3d")},
	"burn": {"name": "Slow Cooker", "desc": "Burning hurts 40% more", "max": 3, "col": Color("ff5f3a")},
	"wildfire": {"name": "Wildfire", "desc": "Burning enemies spread fire when they die", "max": 1, "col": Color("ff5f3a")},
	"brittle": {"name": "Brittle", "desc": "Frozen enemies take 30% more damage", "max": 3, "col": Color("8fe9ff")},
	"chain": {"name": "Forked Tongue", "desc": "Lightning leaps once more, and Ember sometimes sparks", "max": 3, "col": Color("ffe95c")},
	"react": {"name": "Alchemist", "desc": "Reactions deal 30% more", "max": 3, "col": Color("d59bff")},
	"leech": {"name": "Red Ink", "desc": "Heal 2% of damage dealt", "max": 3, "col": Color("ff4f87")},
	"swift": {"name": "Light Boots", "desc": "+7% move speed", "max": 3, "col": Color("b6f5c9")},
	"greed": {"name": "Deep Pockets", "desc": "+20% gold and essence", "max": 3, "col": Color("ffd34d")},
	"focus": {"name": "Stillness", "desc": "Time slows more while you draw", "max": 2, "col": Color("b9c4ff")},
	"laststand": {"name": "Last Page", "desc": "Under 30% health, spells hit 35% harder", "max": 2, "col": Color("ff5f3a")},
	"haste": {"name": "Quick Wrist", "desc": "Spell cooldowns 8% shorter", "max": 4, "col": Color("b9c4ff")},
	"wander": {"name": "Wanderlust", "desc": "Movement spells recharge 12% faster", "max": 3, "col": Color("9fe0ff")},
	"flow": {"name": "Slipstream", "desc": "Perfect dodges are easier, and slow time longer", "max": 3, "col": Color("b6f5ff")},
	"surge": {"name": "Overflow", "desc": "Surge fills 20% faster", "max": 3, "col": Color("ffd34d")},
	"breaker": {"name": "Heavy Hand", "desc": "Break big monsters 20% faster", "max": 3, "col": Color("ffcf8a")},
	"duet": {"name": "Second Verse", "desc": "Duets hit 25% harder", "max": 3, "col": Color("ffb0f4")},
	"venomous": {"name": "Bitter Brew", "desc": "Venom hurts 40% more", "max": 3, "col": Color("b6e04a")},
	"kinship": {"name": "Kinship", "desc": "Your familiar is 25% stronger", "max": 3, "col": Color("9dfc9a")},
	"pyre": {"name": "Pyromancer", "desc": "+12% fire damage", "max": 3, "col": Color("ff7a3a")},
	"glacier": {"name": "Cryomancer", "desc": "+12% ice damage", "max": 3, "col": Color("8fe9ff")},
	"tempest": {"name": "Stormcaller", "desc": "+12% storm damage", "max": 3, "col": Color("ffe95c")},
	"bark": {"name": "Barkskin", "desc": "Take 4% less damage", "max": 5, "col": Color("c9a77c")},
}

const RELICS := {
	"copper_quill": {"name": "Copper Quill", "desc": "Ember costs no mana.", "col": Color("e0884a"), "n": 3},
	"snowglobe": {"name": "Cracked Snowglobe", "desc": "Freezing an enemy also chills everything next to it.", "col": Color("9fe8ff"), "n": 6},
	"metronome": {"name": "Tiny Metronome", "desc": "Resonance fades one step at a time instead of all at once.", "col": Color("ffb43a"), "n": 4},
	"bell": {"name": "Silent Bell", "desc": "Parrying also resets your dash.", "col": Color("f3e6c8"), "n": 5},
	"magnet": {"name": "Lodestone", "desc": "Pickups fly to you from far away. +15% gold.", "col": Color("d2472f"), "n": 4},
	"candle": {"name": "Grave Candle", "desc": "Once per fight, survive a killing blow with 1 health.", "col": Color("ffcf5a"), "n": 3},
	"feather": {"name": "Storm Feather", "desc": "+12% move speed. Dash goes further.", "col": Color("b6f5c9"), "n": 3},
	"tuningfork": {"name": "Tuning Fork", "desc": "Every third Resonant cast costs nothing.", "col": Color("b9c4ff"), "n": 5},
	"inkpot": {"name": "Bottomless Inkpot", "desc": "+30 max mana. Kills restore 4 mana.", "col": Color("5a7fd0"), "n": 6},
	"lens": {"name": "Hunter's Lens", "desc": "+12% crit chance. Crits deal more.", "col": Color("ffe95c"), "n": 8},
	"mortar": {"name": "Mortar and Pestle", "desc": "Reactions hit 50% harder and restore 6 mana.", "col": Color("d59bff"), "n": 5},
	"mask": {"name": "Fox Mask", "desc": "After a dash, your next spell hits 40% harder.", "col": Color("ff8a3d"), "n": 3},
	"hourglass": {"name": "Sand Hourglass", "desc": "All cooldowns 15% shorter.", "col": Color("f2cf8f"), "n": 4},
	"thornheart": {"name": "Thornheart", "desc": "Enemies that hit you take heavy damage.", "col": Color("d8436b"), "n": 7},
	"mirecrown": {"name": "Mire Crown", "desc": "Heal 1 health for each enemy you defeat. +30 max health.", "col": Color("9fd36b"), "n": 5},
	"wyrmfang": {"name": "Wyrmfang", "desc": "Chilled enemies take 25% more damage from everything.", "col": Color("9ff0ff"), "n": 3},
	"sunstone": {"name": "Sunstone", "desc": "Fire spells hit 30% harder.", "col": Color("ffb347"), "n": 8},
	"hollowcrown": {"name": "Hollow Crown", "desc": "+30% damage, but you take 15% more.", "col": Color("b46bff"), "n": 6},
	"firstword": {"name": "The First Word", "desc": "Perfect sigils cast twice.", "col": Color("ff3f7f"), "n": 9},
	"compass": {"name": "Wandering Compass", "desc": "Movement spells recharge 40% faster.", "col": Color("9fe0ff"), "n": 4},
	"dewdrop": {"name": "Morning Dewdrop", "desc": "Perfect dodges heal 8% of your health.", "col": Color("a0ffe0"), "n": 6},
	"drum": {"name": "War Drum", "desc": "Surge fills 40% faster.", "col": Color("ffb43a"), "n": 5},
	"hammer": {"name": "Cracked Hammer", "desc": "Break big monsters 40% faster.", "col": Color("cfa56a"), "n": 4},
	"twin_nib": {"name": "Twin Nib", "desc": "Duets hit 50% harder.", "col": Color("ffb0f4"), "n": 3},
	"honey": {"name": "Royal Jelly", "desc": "Potions work half again as well.", "col": Color("ffcf4a"), "n": 6},
	"whistle": {"name": "Bone Whistle", "desc": "Your familiar acts 40% more often.", "col": Color("f3e6c8"), "n": 3},
	"anklet": {"name": "Feather Anklet", "desc": "+25% damage for 3 seconds after a movement spell.", "col": Color("d8f0ff"), "n": 5},
	"viper": {"name": "Viper Fang", "desc": "Venom deals 50% more.", "col": Color("b6e04a"), "n": 3},
	"prism_shard": {"name": "Prism Shard", "desc": "Perfect sigils give back a quarter of their mana.", "col": Color("ff9df0"), "n": 7},
	"ironbark": {"name": "Ironbark Charm", "desc": "Take 12% less damage.", "col": Color("9a8a6a"), "n": 8},
	"third_echo": {"name": "Third Echo", "desc": "Every eighth cast is free and happens twice.", "col": Color("b9a4ff"), "n": 8},
	"stormplume": {"name": "Stormplume", "desc": "+1 dash charge.", "col": Color("ffd98a"), "n": 3},
	"thunderheart": {"name": "Thunderheart", "desc": "Storm spells hit 35% harder.", "col": Color("b9a4ff"), "n": 7},
	"glass_slipper": {"name": "Glass Slipper", "desc": "Crits deal 40% more. +8% crit chance.", "col": Color("ffa8d8"), "n": 5},
	"cinderfang": {"name": "Cinderfang", "desc": "Burning enemies take 20% more damage from everything.", "col": Color("ff7a3a"), "n": 3},
	"clockheart": {"name": "Clockheart", "desc": "Cooldowns 12% shorter. +25% mana regen.", "col": Color("ffc45a"), "n": 8},
	"obsidian_scale": {"name": "Obsidian Scale", "desc": "+80 max health. Take 10% less damage.", "col": Color("8a6aa8"), "n": 6},
	"paper_crane": {"name": "Paper Crane", "desc": "Once per fight, a killing blow heals you to half instead.", "col": Color("ffb8ac"), "n": 4},
	"library_card": {"name": "Library Card", "desc": "Every spell acts as if it were one level higher.", "col": Color("9db4ff"), "n": 4},
	"final_page": {"name": "The Final Page", "desc": "+35% damage. Surge lasts twice as long.", "col": Color("ffd166"), "n": 9},
}

# Each shrine teaches one spell through its own kind of test.
const TRIALS := {
	"frost": {"kind": "trace", "name": "Trial of the Steady Hand", "text": "Trace the glowing sigil three times. The last one is a race."},
	"gale": {"kind": "follow", "name": "Trial of the Wisp", "text": "Hold your finger on the wisp and stay with it as it flies."},
	"stone": {"kind": "pulse", "name": "Trial of the Heartbeat", "text": "Tap each stone as its ring closes."},
	"serpent": {"kind": "follow", "name": "Trial of the River", "text": "Stay with the wisp. This one changes its mind."},
	"ward": {"kind": "guard", "name": "Trial of the Shield", "text": "Drag to turn the shield. Block the sparks before they reach the seal."},
	"storm": {"kind": "pulse", "name": "Trial of Thunder", "text": "Tap each spark as its ring closes. It will not wait."},
	"mend": {"kind": "trace", "name": "Trial of the Quiet Heart", "text": "Trace the heart. The last one has to be quick."},
	"meteor": {"kind": "pulse", "name": "Trial of the Falling Sky", "text": "Tap the rings in time. Some come in pairs."},
	"time": {"kind": "guard", "name": "Trial of Lost Hours", "text": "Block the white sparks. Let the gold rings through."},
	"void": {"kind": "follow", "name": "Trial of the Deep", "text": "Follow the wisp into the spiral without losing it."},
	"star": {"kind": "trace", "name": "Trial of the Last Light", "text": "Five lines, one breath. Trace the star."},
	"tide": {"kind": "master", "name": "Master Trial of the Deep Sea", "text": "Three tests in a row: trace, follow, and pulse. No second chances between them."},
	"guardian": {"kind": "master", "name": "Master Trial of the Mountain", "text": "Three tests in a row: trace, follow, and pulse. No second chances between them."},
	"dragon": {"kind": "master", "name": "Master Trial of the Flame", "text": "Three tests in a row: trace, follow, and pulse. No second chances between them."},
	"nova": {"kind": "master", "name": "The Impossible Star", "text": "Seven points. Trace it, chase it, and keep its time."},
	"blink": {"kind": "pulse", "h": 0, "name": "Trial of the Open Door", "text": "Tap each ring as it closes. Be where it is going to be."},
	"haste": {"kind": "follow", "h": 1, "name": "Trial of the Hare", "text": "Stay with the wisp. It is in a hurry."},
	"grapple": {"kind": "trace", "h": 0, "name": "Trial of the Bramble", "text": "Trace the hook three times. The last one has to be quick."},
	"leap": {"kind": "pulse", "h": 1, "name": "Trial of the Stair", "text": "Tap every step in time. Don't look down."},
	"recall": {"kind": "guard", "h": 0, "name": "Trial of the Echo", "text": "Drag to turn the shield. Block the sparks before they reach the seal."},
	"flight": {"kind": "follow", "h": 1, "name": "Trial of the Updraft", "text": "Hold on to the wisp and let it carry you."},
	"blades": {"kind": "guard", "h": 0, "name": "Trial of the Duellist", "text": "Turn every blade aside with your shield."},
	"prism": {"kind": "trace", "h": 0, "name": "Trial of White Light", "text": "Trace the corner. The last one has to be quick."},
	"mirror": {"kind": "guard", "h": 1, "name": "Trial of the Other You", "text": "Block the white sparks. Let the gold rings through."},
	"venom": {"kind": "follow", "h": 2, "name": "Trial of the Cauldron", "text": "Stir with the wisp. Don't spill."},
	"mines": {"kind": "pulse", "h": 2, "name": "Trial of the Careful Step", "text": "Tap the rings in time. Some come in pairs."},
	"quake": {"kind": "pulse", "h": 2, "name": "Trial of the Great Heart", "text": "Keep its beat. Some come in pairs."},
	"thunderbird": {"kind": "master", "h": 2, "name": "Master Trial of the Storm", "text": "Three tests in a row: trace, follow, and pulse. No second chances between them."},
	"worldtree": {"kind": "master", "h": 2, "name": "Master Trial of the Root", "text": "Three tests in a row: trace, follow, and pulse. No second chances between them."},
	"phoenix": {"kind": "master", "h": 3, "name": "Master Trial of Ash", "text": "Three tests in a row: trace, follow, and pulse. No second chances between them."},
	"blacksun": {"kind": "master", "h": 3, "name": "The Eclipse Trial", "text": "Trace it, chase it, and keep its time, while the light goes out."},
}

const CONTRACTS := [
	{"k": "kill", "t": "Defeat %d monsters", "n": [12, 25]},
	{"k": "kill_type", "t": "Defeat %d of: %s", "n": [4, 8]},
	{"k": "kill_spell", "t": "Defeat %d monsters with %s", "n": [4, 9]},
	{"k": "perfect", "t": "Draw %d Perfect sigils", "n": [6, 14]},
	{"k": "chain", "t": "Reach Resonance x%d", "n": [3, 5]},
	{"k": "parry", "t": "Parry %d attacks", "n": [5, 12]},
	{"k": "react", "t": "Trigger %d reactions", "n": [4, 10]},
	{"k": "chest", "t": "Open %d chests", "n": [1, 3]},
	{"k": "event", "t": "Finish %d world events", "n": [1, 3]},
	{"k": "elite", "t": "Defeat %d elites", "n": [2, 4]},
	{"k": "nohit", "t": "Defeat %d monsters without being hit", "n": [8, 16]},
	{"k": "camp", "t": "Clear %d monster camps", "n": [1, 2]},
	{"k": "dodge", "t": "Land %d perfect dodges", "n": [3, 8]},
	{"k": "break", "t": "Break %d big monsters", "n": [2, 5]},
	{"k": "duet", "t": "Cast %d duets", "n": [3, 8]},
	{"k": "rank", "t": "Win %d fights at style rank A or better", "n": [2, 4]},
	{"k": "room", "t": "Clear %d floors of the Rift", "n": [3, 6]},
]

# Weapons. `need` is the boss that must fall before the smith will make it.
const STAVES := {
	"oak": {"name": "Apprentice Stick", "desc": "It was a branch this morning.", "cost": 0, "need": "", "col": Color("ffd166")},
	"emberwood": {"name": "Emberwood Brand", "desc": "Fire spells hit 25% harder. Ember bolts steer toward enemies.", "cost": 260, "need": "", "col": Color("ff7a2f")},
	"heartwood": {"name": "Heartwood Bough", "desc": "+40 max health. Mend heals 40% more. Health returns faster out of danger.", "cost": 420, "need": "bramblemaw", "col": Color("ff8fb1")},
	"rimeglass": {"name": "Rimeglass Spire", "desc": "Ice chills twice as fast. +20% damage to chilled enemies.", "cost": 700, "need": "bramblemaw", "col": Color("9feaff")},
	"stormfork": {"name": "Stormfork", "desc": "Every spell hit can throw a spark at another enemy.", "cost": 1000, "need": "mother_mire", "col": Color("ffe95c")},
	"baton": {"name": "Conductor's Baton", "desc": "Resonance adds 9% more per step, and the beat is easier to hit.", "cost": 1400, "need": "rimewyrm", "col": Color("ffb43a")},
	"voidthorn": {"name": "Voidthorn", "desc": "+35% spell damage. Every cast costs 2 health.", "cost": 2000, "need": "colossus", "col": Color("b46bff")},
	"firstword": {"name": "Staff of the First Word", "desc": "Grand spells recharge twice as fast and hit 40% harder.", "cost": 3200, "need": "hollow_king", "col": Color("ff3f7f")},
	"windreed": {"name": "Windreed", "desc": "Movement spells recharge twice as fast. +10% speed.", "cost": 4200, "need": "unspoken", "col": Color("b8ffe0")},
	"thundermaul": {"name": "Thundermaul", "desc": "Big monsters break 50% faster, and take 30% more while broken.", "cost": 5600, "need": "thunderlord", "col": Color("c9b4ff")},
	"prismrod": {"name": "Prism Rod", "desc": "Perfect sigils hit 30% harder. Light spells hit 25% harder.", "cost": 7200, "need": "glass_empress", "col": Color("ffa8e8")},
	"cinderbrand": {"name": "Cinderbrand", "desc": "+30% fire damage. Fire hits sometimes erupt.", "cost": 9000, "need": "cinderjaw", "col": Color("ff6a2a")},
	"gearstaff": {"name": "Regulator", "desc": "Every fifth cast is free and hits twice as hard.", "cost": 11000, "need": "engine_nine", "col": Color("ffc45a")},
	"quillstaff": {"name": "The Unfinished Quill", "desc": "+25% spell damage. Duets hit twice as hard.", "cost": 15000, "need": "archivist", "col": Color("ffd166")},
}
const GEAR := {
	"robe": {"name": "Robe", "desc": "+14 max health and 2% less damage taken per level"},
	"hat": {"name": "Hat", "desc": "+6 max mana and 4% faster mana per level"},
	"boots": {"name": "Boots", "desc": "+1.5% speed and faster dash recovery per level"},
}

const MUTATORS := {
	"horde": {"name": "Horde", "desc": "Twice the monsters, half their health", "bonus": 0.3},
	"giants": {"name": "Giants", "desc": "Fewer monsters, all of them elite", "bonus": 0.5},
	"frenzy": {"name": "Frenzy", "desc": "Monsters move 35% faster", "bonus": 0.4},
	"drought": {"name": "Drought", "desc": "Mana returns half as fast", "bonus": 0.4},
	"starrain": {"name": "Bad Weather", "desc": "Meteors fall the whole time", "bonus": 0.4},
	"glass": {"name": "Glass", "desc": "Everyone deals double damage, you included", "bonus": 0.5},
	"sealed": {"name": "Sealed Orders", "desc": "Monsters arrive with sigil shields", "bonus": 0.5},
	"calm": {"name": "Calm", "desc": "Nothing special. Catch your breath", "bonus": 0.0},
	"minefield": {"name": "Loose Footing", "desc": "The floor keeps blowing up", "bonus": 0.4},
	"champions": {"name": "Champions", "desc": "Every monster hits a third harder, and drops twice the gold", "bonus": 0.4},
	"unbound": {"name": "Unbound", "desc": "Your Surge fills three times as fast", "bonus": 0.0},
}


## Familiars hatch from nests. `every` is seconds between tricks.
const PETS := {
	"fam_fox": {"name": "Cinder Kit", "desc": "Spits fire at whatever you are fighting.", "every": 1.6, "anim": "quad", "col": Color("ff8a3d")},
	"fam_owl": {"name": "Snowl", "desc": "Drops frost on nearby enemies, chilling them.", "every": 3.2, "anim": "fly", "col": Color("bfeeff")},
	"fam_jelly": {"name": "Sky Jelly", "desc": "Heals you a little, more when you are hurt.", "every": 5.0, "anim": "float", "col": Color("ff9dbb")},
	"fam_crow": {"name": "Magpie", "desc": "Fetches every pickup for you. +15% gold.", "every": 0.5, "anim": "fly", "col": Color("ffd34d")},
	"fam_turtle": {"name": "Rune Tortoise", "desc": "Puts a shield on you that stops one hit.", "every": 16.0, "anim": "quad", "col": Color("9dd86a")},
	"fam_spark": {"name": "Spark Mote", "desc": "Zaps up to three enemies at once.", "every": 2.6, "anim": "float", "col": Color("ffe95c")},
	"fam_moth": {"name": "Dream Moth", "desc": "Gives you mana, and helps Surge fill.", "every": 2.0, "anim": "fly", "col": Color("b9a4ff")},
	"fam_dragon": {"name": "Pocket Dragon", "desc": "Breathes a cone of real dragonfire.", "every": 4.2, "anim": "fly", "col": Color("ff6a3a")},
}

## Inks: write a spell in one and it changes. Each bottle inks one spell.
const INKS := {
	"heavy": {"name": "Iron Ink", "desc": "+40% damage, but recharges 25% slower", "col": Color("9aa0b0")},
	"quick": {"name": "Quicksilver Ink", "desc": "Recharges 35% faster", "col": Color("e8f4ff")},
	"blood": {"name": "Blood Ink", "desc": "Heals you for 4% of the damage it does", "col": Color("ff4f6a")},
	"echo": {"name": "Echo Ink", "desc": "Cast again a moment later at 40% strength", "col": Color("b9a4ff")},
	"frost": {"name": "Rime Ink", "desc": "Also chills everything it hits", "col": Color("8fe9ff")},
	"viper": {"name": "Viper Ink", "desc": "Also poisons everything it hits", "col": Color("b6e04a")},
	"ember": {"name": "Cinder Ink", "desc": "Also burns everything it hits", "col": Color("ff8a3d")},
	"gilded": {"name": "Gilded Ink", "desc": "Its kills drop double gold", "col": Color("ffd34d")},
	"thrift": {"name": "Water Ink", "desc": "Costs half the mana", "col": Color("7fb6ff")},
	"breaker": {"name": "Granite Ink", "desc": "Breaks big monsters twice as fast", "col": Color("cfa56a")},
}

## Potions, brewed from gold and herbs. One is ready on the belt at a time.
const POTIONS := {
	"red": {"name": "Crimson Draught", "desc": "Heals half your health at once.", "gold": 40, "herbs": 2, "dur": 0.0, "col": Color("ff5f6a")},
	"blue": {"name": "Blue Draught", "desc": "Fills your mana, and keeps it flowing for 10 seconds.", "gold": 35, "herbs": 2, "dur": 10.0, "col": Color("5f9aff")},
	"might": {"name": "Giant's Broth", "desc": "+35% damage for 25 seconds.", "gold": 80, "herbs": 4, "dur": 25.0, "col": Color("ff9a3d")},
	"stone": {"name": "Stoneskin Tonic", "desc": "Take 40% less damage for 25 seconds.", "gold": 80, "herbs": 4, "dur": 25.0, "col": Color("b0a088")},
	"swift": {"name": "Hare's Tea", "desc": "Move faster and recharge twice as fast for 20 seconds.", "gold": 90, "herbs": 5, "dur": 20.0, "col": Color("a0ffc4")},
	"star": {"name": "Starlight Philtre", "desc": "Fills your Surge.", "gold": 140, "herbs": 7, "dur": 0.0, "col": Color("ffe27a")},
}
const POTION_MAX := 5

## Outfits change how you look, with a small perk each.
const OUTFITS := {
	"apprentice": {"name": "Apprentice Robes", "desc": "Blue, patched, yours.", "cost": 0, "need": "", "col": Color("5f8fd0"), "perk": {}},
	"greenward": {"name": "Greenward", "desc": "+40 max health", "cost": 350, "need": "bramblemaw", "col": Color("7fc860"), "perk": {"hp": 40.0}},
	"frostweave": {"name": "Frostweave", "desc": "+30 max mana", "cost": 900, "need": "rimewyrm", "col": Color("a8e8ff"), "perk": {"mana": 30.0}},
	"sunpriest": {"name": "Sunpriest", "desc": "+8% spell damage", "cost": 1600, "need": "colossus", "col": Color("ffcf5a"), "perk": {"power": 0.08}},
	"nightshade": {"name": "Nightshade", "desc": "+8% crit chance", "cost": 2400, "need": "hollow_king", "col": Color("b46bff"), "perk": {"crit": 0.08}},
	"skydancer": {"name": "Skydancer", "desc": "+10% speed", "cost": 4000, "need": "roc_queen", "col": Color("ffe6a0"), "perk": {"speed": 0.10}},
	"emberlord": {"name": "Emberlord", "desc": "+15% spell damage", "cost": 8000, "need": "vharax", "col": Color("ff6a3a"), "perk": {"power": 0.15}},
	"starwright": {"name": "Starwright", "desc": "+12% spell damage, +60 health, +30 mana", "cost": 14000, "need": "archivist", "col": Color("9db4ff"), "perk": {"power": 0.12, "hp": 60.0, "mana": 30.0}},
}


static func world_of(region: int) -> int:
	return 0 if region < 6 else (region - 6) / 3 + 1


## Bosses past the home island sit behind beacons that must be lit first.
static func has_beacons(boss: String) -> bool:
	return BOSSES[boss].region > 5


## 0 on the home island, rising to 1 in Skyreach: new spells, inks and Surge need something to push against.
static func beyond(lv: int) -> float:
	return clampf((lv - 27) / 8.0, 0.0, 1.0)


## Monster toughness by level, matched to how fast a player's own power compounds. Tuned with tests/balance.gd.
static func hp_mult(lv: int) -> float:
	var n := lv - 1.0
	return (1.0 + n * 0.24 + n * n * 0.011) * (1.0 + beyond(lv) * 1.3)


static func dmg_mult(lv: int) -> float:
	return (1.0 + (lv - 1.0) * 0.085) * (1.0 + beyond(lv) * 0.95)


static func upgrade_cost(lv: int) -> int:
	return [0, 40, 110, 240, 480, 800, 1200, 1700, 2300, 3000][clampi(lv, 0, 9)]


static func staff_cost(lv: int) -> int:
	return int(45 * pow(lv, 1.55) + 35)


static func gear_cost(lv: int) -> int:
	return int(32 * pow(lv + 1, 1.5) + 18)


static func xp_for(lv: int) -> int:
	return int((34 + lv * 22 + pow(lv, 1.75) * 7) * (1.0 if lv < 4 else 1.35))
