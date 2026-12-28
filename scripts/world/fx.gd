class_name Fx
extends Node3D
## Particles (one draw call), ground telegraphs, glowing shots and floating numbers.

const MAX := 2200
const ORBS := 96
enum { GLOW, STREAK, RING, SHARD, STAR, SMOKE, LEAF }

var density := 1.0
var numbers: Array = []       # read by the HUD overlay
var shake := 0.0
var _mm: MultiMesh
var _i := 0
var _orbs: MultiMesh
var _orb_n := 0
var _orb_prev := 0
var _tele: Array[MeshInstance3D] = []
var _tele_mesh: ArrayMesh
var _tele_shader: Shader


func _ready() -> void:
	_mm = _make(MAX)
	_orbs = _make(ORBS)
	_tele_shader = load("res://shaders/telegraph.gdshader")
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	pm.subdivide_width = 14
	pm.subdivide_depth = 14
	_tele_mesh = ArrayMesh.new()
	_tele_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pm.get_mesh_arrays())
	_tele_mesh.custom_aabb = AABB(Vector3(-1, -30, -1), Vector3(2, 60, 2))
	for i in 60:
		var t := MeshInstance3D.new()
		t.mesh = _tele_mesh
		t.visible = false
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = _tele_shader
		m.set_shader_parameter("height_tex", G.world.height_tex)
		t.material_override = m
		add_child(t)
		_tele.append(t)


## Ground marks drape over the terrain, so they need the new one when the world changes.
func new_ground() -> void:
	for t in _tele:
		t.visible = false
		t.material_override.set_shader_parameter("height_tex", G.world.height_tex)


func _make(n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-600, -50, -600), Vector3(1200, 200, 1200))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/particle.gdshader")
	m.render_priority = 5
	mi.material_override = m
	add_child(mi)
	return mm


## The one call everything else uses.
func p(kind: int, pos: Vector3, vel: Vector3, s0: float, s1: float, life: float, col: Color, grav := 0.0, drag := 0.0, add := 1.0, stretch := 3.0, delay := 0.0) -> void:
	_mm.set_instance_transform(_i, Transform3D(Basis(vel, Vector3(s0, s1, grav), Vector3(drag, life, G.now + delay)), pos))
	_mm.set_instance_color(_i, col)
	_mm.set_instance_custom_data(_i, Color(kind, randf_range(-3, 3) if kind >= SHARD else 0.0, add, stretch))
	_i = (_i + 1) % MAX


func burst(pos: Vector3, col: Color, n: int, spd := 6.0, size := 0.35, life := 0.5, kind := GLOW, grav := 6.0, add := 1.0) -> void:
	n = maxi(1, int(n * density))
	for i in n:
		var a := randf() * TAU
		var u := randf_range(-0.2, 1.0)
		var v := Vector3(cos(a) * sqrt(1.0 - u * u * 0.9), u, sin(a) * sqrt(1.0 - u * u * 0.9)) * spd * randf_range(0.35, 1.0)
		p(kind, pos, v, size * randf_range(0.6, 1.2), 0.0, life * randf_range(0.6, 1.1), col, grav, 1.6, add, 3.5)


func ring(pos: Vector3, col: Color, r0: float, r1: float, life := 0.4) -> void:
	p(RING, pos, Vector3.ZERO, r0 * 2.0, r1 * 2.0, life, col)


func impact(pos: Vector3, col: Color, size := 1.0) -> void:
	p(GLOW, pos, Vector3.ZERO, 2.4 * size, 0.6, 0.18, col)
	burst(pos, col, int(7 * size), 8.0 * size, 0.3, 0.35, STREAK, 4.0)


func explosion(pos: Vector3, col: Color, r: float) -> void:
	p(GLOW, pos + Vector3.UP * 0.4, Vector3.ZERO, r * 3.4, r * 1.2, 0.3, col)
	ring(pos + Vector3.UP * 0.5, col.lightened(0.4), r * 0.3, r * 1.25, 0.38)
	burst(pos + Vector3.UP * 0.3, col, 12 + int(r * 3), r * 3.6, 0.42, 0.55, STREAK, 9.0)
	burst(pos, col.darkened(0.55), 7, r * 1.3, r * 0.6, 0.9, SMOKE, -1.5, 0.0)


func beam(a: Vector3, b: Vector3, col: Color, width := 0.4, life := 0.18, jag := 0.0) -> void:
	var n := maxi(1, int(a.distance_to(b) / 1.8)) if jag > 0.0 else 1
	var prev := a
	for i in range(1, n + 1):
		var q := a.lerp(b, i / float(n))
		if i < n:
			q += Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * jag
		var d := q - prev
		p(STREAK, (prev + q) * 0.5, d, width, width * 0.4, life, col, 0.0, -1.0, 1.0, d.length() / width * 1.15)
		prev = q


func ribbon_dust(pos: Vector3) -> void:
	p(SMOKE, pos + Vector3(randf_range(-0.2, 0.2), 0.1, randf_range(-0.2, 0.2)), Vector3(0, 0.6, 0), 0.25, 0.7, 0.45, Color(0.9, 0.85, 0.75, 0.35), 0.0, 1.0, 0.0)


# ---------------------------------------------------------------- shots, redrawn every frame
func begin_orbs() -> void:
	_orb_n = 0


func orb(pos: Vector3, vel: Vector3, col: Color, size: float, kind := GLOW, stretch := 2.4) -> void:
	if _orb_n >= ORBS:
		return
	_orbs.set_instance_transform(_orb_n, Transform3D(Basis(vel, Vector3(size, size, 0), Vector3(-1.0, 100.0, G.now - 0.01)), pos))
	_orbs.set_instance_color(_orb_n, col)
	_orbs.set_instance_custom_data(_orb_n, Color(kind, 2.0 if kind >= SHARD else 0.0, 1.0, stretch))
	_orb_n += 1


func end_orbs() -> void:
	for i in range(_orb_n, _orb_prev):
		_orbs.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))
	_orb_prev = _orb_n


# ---------------------------------------------------------------- ground marks
func tele(shape: int, pos: Vector3, dir: Vector3, size: Vector2, col: Color, cone := 0.7) -> MeshInstance3D:
	for t in _tele:
		if not t.visible:
			t.visible = true
			var m: ShaderMaterial = t.material_override
			m.set_shader_parameter("shape", shape)
			m.set_shader_parameter("progress", 0.0)
			m.set_shader_parameter("color", col)
			m.set_shader_parameter("cone", cone)
			m.set_shader_parameter("inner", 0.0)
			t.scale = Vector3(size.x, 1, size.y)
			t.rotation = Vector3(0, atan2(dir.x, dir.z), 0)
			t.position = Vector3(pos.x, 0, pos.z)
			return t
	return null


func tele_set(t: MeshInstance3D, prog: float) -> void:
	if t:
		t.material_override.set_shader_parameter("progress", prog)


func tele_free(t: MeshInstance3D) -> void:
	if t:
		t.visible = false


func number(pos: Vector3, text: String, col: Color, size := 1.0) -> void:
	if numbers.size() > 26:
		numbers.pop_front()
	numbers.append({"pos": pos + Vector3(randf_range(-0.5, 0.5), 0, 0), "text": text, "col": col, "size": size, "t": 0.0, "vx": randf_range(-26, 26)})


func add_shake(a: float) -> void:
	if P.settings.shake:
		shake = minf(maxf(shake, a), 1.0)
