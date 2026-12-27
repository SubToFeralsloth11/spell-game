class_name DB
## All the static game data: spells, monsters, bosses, boons, relics, reactions, contracts.

const REGIONS := ["Cloverlea", "The Drowned Mire", "Frosthollow", "Sunscar", "Gloomwood", "The Rift"]
const REGION_LEVEL := [1, 5, 9, 14, 19, 26]
const REGION_MUSIC := ["meadow", "mire", "frost", "desert", "gloom", "boss"]
const REGION_COLOR := [Color("8cc152"), Color("9fb35a"), Color("9fdcf5"), Color("f2b04f"), Color("b57be0"), Color("ff5d8f")]

const SPELL_ORDER := ["ember", "frost", "gale", "stone", "serpent", "ward", "storm", "mend", "meteor", "time", "void", "star", "tide", "guardian", "dragon", "nova"]
const GRAND := ["tide", "guardian", "dragon", "nova"]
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
}

const REACTIONS := {
	"shatter": {"name": "Shatter", "hint": "Freeze something, then hit it with stone.", "color": Color("bff4ff")},
	"steam": {"name": "Steamburst", "hint": "Fire meets a chilled enemy.", "color": Color("ffffff")},
	"firestorm": {"name": "Firestorm", "hint": "Throw fire into a gale.", "color": Color("ff9a3d")},
	"overload": {"name": "Overload", "hint": "Lightning finds something burning.", "color": Color("ffb0f0")},
	"conduct": {"name": "Superconduct", "hint": "Lightning finds something chilled.", "color": Color("9ff0ff")},
	"eclipse": {"name": "Eclipse", "hint": "Drop a meteor or stars into the void.", "color": Color("d59bff")},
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
	"imp": {"name": "Gilded Imp", "region": -1, "ai": "flee", "anim": "biped", "hp": 60, "dmg": 0, "spd": 7.0, "r": .5, "h": 1.9, "s": 1.0, "xp": 30, "gold": 60, "col": Color("ffd34d")},
}

const BOSSES := {
	"bramblemaw": {"name": "Bramblemaw", "title": "The Garden That Bites", "region": 0, "lv": 5, "hp": 620, "dmg": 18, "spd": 3.4, "r": 1.9, "h": 4.2, "s": 1.0, "anim": "quad", "locks": 2, "col": Color("d8436b"), "relic": "thornheart",
		"moves": ["charge", "lob3", "summon", "cone"], "adds": ["slime", "spore"]},
	"mother_mire": {"name": "Mother Mire", "title": "She Who Was Never Dry", "region": 1, "lv": 9, "hp": 760, "dmg": 20, "spd": 2.6, "r": 2.2, "h": 4.4, "s": 1.05, "anim": "quad", "locks": 3, "col": Color("9fd36b"), "relic": "mirecrown", "teaches": "tide",
		"moves": ["leap", "pools", "tongue", "summon", "ring"], "adds": ["toad", "wisp"]},
	"rimewyrm": {"name": "Rimewyrm", "title": "Winter's Long Throat", "region": 2, "lv": 14, "hp": 880, "dmg": 22, "spd": 7.0, "r": 1.4, "h": 3.4, "s": 1.25, "anim": "worm", "locks": 3, "col": Color("9ff0ff"), "relic": "wyrmfang", "teaches": "guardian",
		"moves": ["burrow", "fan", "icicles", "sweep"], "adds": ["shardling", "wolf"]},
	"colossus": {"name": "Sun Colossus", "title": "Noon Given Hands", "region": 3, "lv": 19, "hp": 1350, "dmg": 25, "spd": 2.4, "r": 2.0, "h": 6.2, "s": 1.0, "anim": "biped", "locks": 3, "col": Color("ffb347"), "relic": "sunstone", "teaches": "dragon",
		"moves": ["slam", "beams", "shockwave", "meteors", "summon"], "adds": ["scarab", "archer"]},
	"hollow_king": {"name": "The Hollow King", "title": "Crowned by What He Lost", "region": 4, "lv": 24, "hp": 1950, "dmg": 27, "spd": 4.4, "r": 1.3, "h": 5.8, "s": 1.0, "anim": "float", "locks": 4, "col": Color("b46bff"), "relic": "hollowcrown", "teaches": "nova",
		"moves": ["blink", "orbs", "cross", "summon", "ring"], "adds": ["shade", "bat"]},
	"unspoken": {"name": "The Unspoken", "title": "The Word Before Magic", "region": 5, "lv": 28, "hp": 2600, "dmg": 29, "spd": 2.8, "r": 2.0, "h": 6.2, "s": 1.0, "anim": "float", "locks": 5, "col": Color("ff3f7f"), "relic": "firstword",
		"moves": ["beams", "spiral", "meteors", "cross", "blink", "summon", "shockwave", "icicles"], "adds": ["wolf", "scarab", "shade", "wisp"]},
}

const AFFIXES := {
	"sealed": {"name": "Sealed", "col": Color("ffe27a"), "desc": "Draw the sigils above it to break its shield."},
	"swift": {"name": "Swift", "col": Color("8fe9ff"), "desc": "Moves and strikes faster."},
	"volatile": {"name": "Volatile", "col": Color("ff7a4d"), "desc": "Explodes when it dies."},
	"vampiric": {"name": "Vampiric", "col": Color("ff4f87"), "desc": "Heals when it hurts you."},
	"warded": {"name": "Warded", "col": Color("ffd98a"), "desc": "Only parries and reactions hurt it much."},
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
}


## Monster toughness by level, matched to how fast a player's own power compounds. Tuned with tests/balance.gd.
static func hp_mult(lv: int) -> float:
	var n := lv - 1.0
	return 1.0 + n * 0.24 + n * n * 0.011


static func dmg_mult(lv: int) -> float:
	return 1.0 + (lv - 1.0) * 0.085


static func upgrade_cost(lv: int) -> int:
	return [0, 40, 110, 240, 480][clampi(lv, 0, 4)]


static func staff_cost(lv: int) -> int:
	return int(45 * pow(lv, 1.55) + 35)


static func gear_cost(lv: int) -> int:
	return int(32 * pow(lv + 1, 1.5) + 18)


static func xp_for(lv: int) -> int:
	return int(34 + lv * 22 + pow(lv, 1.75) * 7)
