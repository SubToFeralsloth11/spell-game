# Sigilwild

Draw sigils to cast spells, start the next one on the beat, and take back a wild island. Then step through the gate into three more worlds. Made in Godot 4.7 for phones held sideways. It also plays with a mouse and keyboard.

**Play:** https://subtoferalsloth11.github.io/spell-game/

## How to play

| | Phone | Computer |
|---|---|---|
| Walk | Left thumb | WASD |
| Cast | Draw on the right side | Draw with the mouse |
| Parry | Tap as the white ring closes | F or right click |
| Dash | Arrow button | Space |
| Interact | Gold button | E |
| Surge | Lightning button, once full | R |
| Drink | Bottle button | Q |

- Cleaner sigils hit harder. Start the next sigil as the gold ring closes to build Resonance.
- Spells are earned at shrines, each with its own test of skill. Eight Grand Spells wait behind Master Trials in the arenas of beaten bosses.
- The smith in Lanternrest makes and upgrades staves and clothes.
- **Worlds:** the Home Island, Skyreach, Cinderdeep and The Unwritten. Each opens when the last one's ruler falls. Past the gate, light both beacons in a region to reach its ruler.
- **Spells:** 32 in all, 20 in hand at a time. Blink, Skyleap, Thornlash, Echo Step, Quicksilver and Phoenix Wings are for getting around. Hidden isles can only be reached with them.
- **Duets:** some spells answer each other. Draw the second within three seconds of the first.
- **Perfect dodge:** dash through the moment of a hit to slow time and power up your next spell.
- **Break:** batter elites, big monsters and rulers until the yellow bar fills, and they are stunned and wide open.
- **Surge:** clean sigils, parries, dodges and breaks fill it. While it lasts, every spell is free.
- **Arcana:** every five levels, choose one of three powers that change a rule. Twelve in all. The Satchel can clear them so you can choose again.
- **Spell forms:** from spell level 3, eleven spells can be cast two other ways. Swap them freely in the book.
- **Style:** mixing spells, parrying and dodging raise your rank from D to SS. Higher ranks hit harder, and a good fight pays out.
- **Deeds:** a ruler can only be woken once you've done a few different kinds of deed in its region. The Contracts page lists them.
- **Omens:** now and then the rules of the open world change for a few minutes.
- **Nemesis:** the monster that kills you gets a name, and comes back for you.
- **The Endless Rift:** pick a door each floor. Blessings stack until you leave. Floor 5 must be cleared before The Unspoken.
- **Nightmares:** beaten rulers can be fought again, five times, each worse than the last.
- **Cutscenes** play when a ruler arrives or falls, and for new staves, spells, outfits, familiars and worlds. Tap to skip one, or turn them all off in Settings.
- **Familiars** hatch from nests. **Inks** change how a spell works. **Potions** are brewed from herbs. **Outfits** change your look. All four have someone in Lanternrest who can help.

- **Moving devices:** Menu, Settings, Copy save code. On the other device choose Use save code on the title screen.
- **Install it:** use Add to Home Screen in your phone's browser. On iPhone the installed app keeps its own save, so bring yours over with a code.

## Building

- `tools/build_web.sh` exports to `build/web`. Add `--deploy` to publish to the `gh-pages` branch.
- `~/.agents/bin/gt test . --script res://tests/run_tests.gd` runs the tests.
- `web/logo.svg` is the logo. `tools/icons.gd` renders every icon size from it.
- `modelz build tools/models*.py` (one file at a time) rebuilds the models. `models_epic.py` holds the home island's monsters and rulers, and the staves. `python3 tools/world.py` bakes the island, `python3 tools/worlds.py` the other three worlds, and `python3 tools/audio.py` the sound.

Fonts: Almendra and Alegreya Sans, both under the SIL Open Font License.
