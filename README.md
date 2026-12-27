# Sigilwild

Draw sigils to cast spells, start the next one on the beat, and take back a wild island. Made in Godot 4.7 for phones held sideways. It also plays with a mouse and keyboard.

**Play:** https://subtoferalsloth11.github.io/spell-game/

## How to play

| | Phone | Computer |
|---|---|---|
| Walk | Left thumb | WASD |
| Cast | Draw on the right side | Draw with the mouse |
| Parry | Tap as the white ring closes | F or right click |
| Dash | Arrow button | Space |
| Interact | Gold button | E |

- Cleaner sigils hit harder. Start the next sigil as the gold ring closes to build Resonance.
- Spells are earned at shrines, each with its own test of skill. Four Grand Spells wait behind Master Trials in the arenas of beaten bosses.
- The smith in Lanternrest makes and upgrades staves and clothes.

## Building

- `tools/build_web.sh` exports to `build/web`. Add `--deploy` to publish to the `gh-pages` branch.
- `~/.agents/bin/gt test . --script res://tests/run_tests.gd` runs the tests.
- `modelz build tools/models.py`, `python3 tools/world.py` and `python3 tools/audio.py` rebuild the models, island and sound.

Fonts: Almendra and Alegreya Sans, both under the SIL Open Font License.
