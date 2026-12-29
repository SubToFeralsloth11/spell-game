extends Node
## Shared references and the game clock. `dt` already includes slow motion.

var main: Main
var world: World
var fx: Fx
var player: Player
var spells: Spells
var director: Director
var hud: Hud
var cinema: Cinema
var now := 0.0
var dt := 0.0
var test_mode := false


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


static func dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func dir_to(a: Vector3, b: Vector3) -> Vector3:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	return d.normalized() if d.length_squared() > 0.0001 else Vector3(0, 0, 1)


static func fmt(n: int) -> String:
	if n >= 10000:
		return "%.1fk" % (n / 1000.0)
	return str(n)
