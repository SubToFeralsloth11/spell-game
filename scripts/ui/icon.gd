class_name Icon
extends Control
## Small drawn picture for menus: a sigil, relic, staff or gear piece.

var kind := "sigil"
var id := ""
var col := Color.WHITE
var dim := false


static func make(k: String, i: String, c: Color, size := 64.0, d := false) -> Icon:
	var n := Icon.new()
	n.kind = k
	n.id = i
	n.col = c
	n.dim = d
	n.custom_minimum_size = Vector2(size, size)
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	var k := Color(0.42, 0.5, 0.52) if dim else col
	draw_circle(c, r, Color(k, 0.14))
	match kind:
		"sigil":
			UI.sigil(self, id, c, r * 0.58, k, maxf(r * 0.09, 2.5))
		"relic":
			UI.relic(self, id, c, r * 0.72)
		"staff":
			draw_line(c + Vector2(-r, r) * 0.55, c + Vector2(r, -r) * 0.3, Color("a87b4c"), r * 0.14, true)
			draw_circle(c + Vector2(r, -r) * 0.4, r * 0.27, k)
			draw_circle(c + Vector2(r, -r) * 0.4, r * 0.13, Color.WHITE)
		"robe":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-.22, -.6) * r, c + Vector2(.22, -.6) * r, c + Vector2(.55, .6) * r, c + Vector2(-.55, .6) * r]), k)
			draw_line(c + Vector2(-.33, 0) * r, c + Vector2(.33, 0) * r, UI.INK, r * 0.1)
		"hat":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-.36, .3) * r, c + Vector2(.05, -.7) * r, c + Vector2(.36, .3) * r]), k)
			draw_line(c + Vector2(-.7, .36) * r, c + Vector2(.7, .36) * r, k, r * 0.2, true)
		"boots":
			for s in [-0.38, 0.16]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(s, -.5) * r, c + Vector2(s + .26, -.5) * r, c + Vector2(s + .26, .15) * r, c + Vector2(s + .5, .45) * r, c + Vector2(s, .45) * r]), k)
		"potion", "ink":
			var neck := 0.16 if kind == "potion" else 0.24
			draw_rect(Rect2(c + Vector2(-neck, -0.62) * r, Vector2(neck * 2, 0.4) * r), k.lightened(0.3))
			draw_rect(Rect2(c + Vector2(-neck - 0.07, -0.72) * r, Vector2(neck * 2 + 0.14, 0.15) * r), Color("c9a27a") if not dim else k)
			if kind == "potion":
				draw_circle(c + Vector2(0, 0.18) * r, r * 0.46, k)
			else:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-.3, -.26) * r, c + Vector2(.3, -.26) * r, c + Vector2(.52, .6) * r, c + Vector2(-.52, .6) * r]), k)
			draw_circle(c + Vector2(-0.16, 0.05) * r, r * 0.11, Color(1, 1, 1, 0.7))
		"pet":
			_pet(c, r, k)
		"boon":
			var n := 3 + absi(hash(id)) % 6
			var ring := PackedVector2Array()
			for i in n + 1:
				ring.append(c + Vector2.from_angle(-PI / 2 + i * TAU / n) * r * 0.64)
			draw_polyline(ring, k, r * 0.09, true)
			for i in n:
				draw_line(c, ring[i], Color(k, 0.5), r * 0.05, true)
			draw_circle(c, r * 0.26, k)


## Familiars as small faces, each with its own ears, beak or horns.
func _pet(c: Vector2, r: float, k: Color) -> void:
	var tri := func(a: Vector2, b: Vector2, d: Vector2, col2: Color): draw_colored_polygon(PackedVector2Array([c + a * r, c + b * r, c + d * r]), col2)
	var dark := k.darkened(0.35)
	for s in [-1.0, 1.0]:
		match id:
			"fam_fox":
				tri.call(Vector2(s * .5, -.15), Vector2(s * .12, -.4), Vector2(s * .5, -.78), dark)
			"fam_owl":
				tri.call(Vector2(s * .46, -.2), Vector2(s * .1, -.42), Vector2(s * .44, -.66), dark)
			"fam_dragon":
				tri.call(Vector2(s * .34, -.3), Vector2(s * .1, -.42), Vector2(s * .36, -.8), Color("fff0b0") if not dim else dark)
				tri.call(Vector2(s * .4, .1), Vector2(s * .4, .4), Vector2(s * .92, -.12), dark)
			"fam_moth":
				draw_circle(c + Vector2(s * .52, -.1) * r, r * .36, dark)
				draw_circle(c + Vector2(s * .42, .36) * r, r * .24, dark)
				draw_line(c + Vector2(s * .1, -.35) * r, c + Vector2(s * .28, -.72) * r, k, r * .06, true)
			"fam_jelly":
				for i in 2:
					draw_line(c + Vector2(s * (.14 + i * .2), .2) * r, c + Vector2(s * (.18 + i * .26), .78) * r, dark, r * .08, true)
			"fam_crow":
				tri.call(Vector2(s * .3, .1), Vector2(s * .3, .45), Vector2(s * .85, .3), dark)
			"fam_turtle":
				draw_circle(c + Vector2(s * .46, .42) * r, r * .16, dark)
	if id == "fam_spark":
		for i in 8:
			var d := Vector2.from_angle(i * TAU / 8.0)
			draw_line(c + d * r * .4, c + d * r * (.82 if i % 2 == 0 else .62), dark, r * .1, true)
	draw_circle(c, r * .46, k)
	if id == "fam_turtle":
		draw_arc(c, r * .5, PI, TAU, 24, dark, r * .16, true)
	if dim:
		return
	for s in [-1.0, 1.0]:
		draw_circle(c + Vector2(s * .19, -.04) * r, r * .13, Color.WHITE)
		draw_circle(c + Vector2(s * .18, -.02) * r, r * .075, UI.INK)
	if id in ["fam_owl", "fam_crow"]:
		tri.call(Vector2(-.09, .08), Vector2(.09, .08), Vector2(0, .27), Color("ffb43a"))
	elif id == "fam_fox":
		draw_circle(c + Vector2(0, .16) * r, r * .06, UI.INK)
