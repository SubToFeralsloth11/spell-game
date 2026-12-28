class_name World
extends Node3D
## The land underfoot: terrain, sea, grass, props, collisions, light and time of day. Four worlds share this one node.

const CHUNK := 32.0
const SOLID := {"oak": .5, "birch": .35, "pine": .45, "willow": .55, "gloomtree": .45, "cactus": .45, "palm": .35, "rock": 1.0, "redrock": 1.0, "snowrock": 1.0,
	"icecrystal": .7, "gloomcrystal": .7, "shroom": .4, "pillar": .6, "house": 2.3, "house2": 2.3, "lantern": .2, "tent": 1.5, "bones": .7,
	"skytree": .45, "blossom": .4, "cloudrock": .7, "stormrod": .4, "glassflower": .6, "skypillar": .6, "ashtree": .4, "lavarock": .8, "obsidian": .8, "gear": .8, "chimney": .7, "ribs": .7,
	"papertree": .4, "inkspire": .6, "quill": .4, "bookstack": .9, "lampstar": .25, "inkpot": .9}
const SWAY := ["oak", "birch", "pine", "willow", "gloomtree", "palm", "bush", "flower", "reeds", "skytree", "blossom", "papertree"]

## Sea colours, how much the sea is lit by the sun, and how much it glows.
const SEAS := [
	{"deep": Color(0.09, 0.32, 0.45), "shallow": Color(0.25, 0.62, 0.64), "foam": Color(0.92, 0.98, 0.96), "mode": 0},
	{"deep": Color("9fb9dc"), "shallow": Color("e6eefb"), "foam": Color("ffffff"), "mode": 1},
	{"deep": Color("8e1f08"), "shallow": Color("ff7a1c"), "foam": Color("ffd25a"), "mode": 2},
	{"deep": Color("08070f"), "shallow": Color("2a2740"), "foam": Color("8f86c9"), "mode": 0},
]

var wid := -1                  # which world is loaded, 0..3
var hub := Vector3.ZERO        # the safe place monsters keep away from
var n: int
var half: float
var cell: float
var pois: Array
var heights: PackedFloat32Array
var regions: PackedByteArray
var height_tex: ImageTexture
var color_tex: ImageTexture
var detail_tex: Texture2D
var sun: DirectionalLight3D
var env: Environment
var time := 0.32               # 0..1, 0.5 = noon
var night := 0.0
var shadows := true
var _types: Array
var _chunks := {}              # Vector2i -> {type: PackedFloat32Array}
var _solids := {}              # Vector2i (4 m cells) -> PackedVector3Array(x, z, r)
var _mms := {}
var _ground: MeshInstance3D
var _water: MeshInstance3D
var _water_mat: ShaderMaterial
var _grass: MultiMeshInstance3D
var _centre := Vector2i(9999, 9999)
var _wind := 0.0
var _fog := Color(0.6, 0.8, 0.85)
var _amb := Color.WHITE
var storm := 0.0               # boss mood, 0..1


func build(w := 0) -> void:
	_make_ground()
	_make_grass(2600)
	_make_light()
	detail_tex = load("res://assets/detail.png")
	load_world(w)


## Swaps the whole land out for another one.
func load_world(w: int) -> void:
	if w == wid:
		return
	wid = w
	var file := "res://data/world%s" % (str(w) if w > 0 else "")
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file + ".json"))
	n = int(meta.n)
	half = meta.half
	cell = meta.cell
	pois = meta.pois
	_types = meta.types
	for q: Dictionary in pois:
		q.region = int(q.region)
		q.erase("solid")
		if q.kind == "hub":
			hub = Vector3(q.x, 0, q.z)
	var b := ModelLib.unpack(file + ".bin")
	var nn := n * n
	heights = b.slice(0, nn * 4).to_float32_array()
	regions = b.slice(nn * 8, nn * 9)
	height_tex = ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, b.slice(0, nn * 4)))
	color_tex = ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, b.slice(nn * 4, nn * 8)))
	_chunks.clear()
	_solids.clear()
	_index_props(b.slice(nn * 9).to_float32_array())
	_make_props()
	for id in ["ground", "water", "grass"]:
		var m: ShaderMaterial = {"ground": _ground, "water": _water, "grass": _grass}[id].material_override
		m.set_shader_parameter("height_tex", height_tex)
		m.set_shader_parameter("detail_tex", detail_tex)
		if id != "water":
			m.set_shader_parameter("color_tex", color_tex)
	var sea: Dictionary = SEAS[w]
	for k in sea:
		_water_mat.set_shader_parameter(k, sea[k])
	_centre = Vector2i(9999, 9999)
	_wind = 0.0


func _index_props(f: PackedFloat32Array) -> void:
	for i in range(0, f.size(), 5):
		var ty: String = _types[int(f[i])]
		var x := f[i + 1]
		var z := f[i + 2]
		var s := f[i + 4]
		var y := height(x, z) - 0.06
		var c := cos(f[i + 3]) * s
		var sn := sin(f[i + 3]) * s
		var key := Vector2i(floori(x / CHUNK), floori(z / CHUNK))
		if not _chunks.has(key):
			_chunks[key] = {}
		var d: Dictionary = _chunks[key]
		if not d.has(ty):
			d[ty] = PackedFloat32Array()
		d[ty].append_array(PackedFloat32Array([c, 0, sn, x, 0, s, 0, y, -sn, 0, c, z]))
		if SOLID.has(ty):
			add_solid(x, z, SOLID[ty] * s)


func add_solid(x: float, z: float, r: float) -> void:
	for cx in range(floori((x - r - 1.0) / 4.0), floori((x + r + 1.0) / 4.0) + 1):
		for cz in range(floori((z - r - 1.0) / 4.0), floori((z + r + 1.0) / 4.0) + 1):
			var k := Vector2i(cx, cz)
			if not _solids.has(k):
				_solids[k] = PackedVector3Array()
			_solids[k].append(Vector3(x, z, r))


func _make_ground() -> void:
	var w := 58
	var d := 50
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for z in d + 1:
		for x in w + 1:
			v.append(Vector3((x - w / 2) * cell, 0, (z - d / 2) * cell))
	for z in d:
		for x in w:
			var i := z * (w + 1) + x
			idx.append_array([i, i + 1, i + w + 1, i + 1, i + w + 2, i + w + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-w, -10, -d), Vector3(w * 2, 40, d * 2))
	_ground = MeshInstance3D.new()
	_ground.mesh = m
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground.material_override = _mat("ground")
	add_child(_ground)
	_water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(130, 110)
	_water.mesh = pm
	_water_mat = _mat("water")
	_water.material_override = _water_mat
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)


func _mat(id: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % id)
	return m


func _make_grass(count: int) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in 4:
		var a := i * 1.7
		var o := Vector3(cos(a * 2.3), 0, sin(a * 2.3)) * 0.16
		var side := Vector3(cos(a), 0, sin(a)) * 0.075
		var lean := Vector3(sin(a * 3.1), 0, cos(a * 1.9)) * 0.16
		var h := 0.42 + 0.14 * (i % 3)
		v.append_array([o - side, o + side, o + lean + Vector3(0, h, 0)])
		uv.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = count
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in count:
		var s := r.randf_range(0.75, 1.35)
		# origin.y holds this tuft's density threshold, not a height
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(r.randf() * 60.0, r.randf_range(0.12, 0.95), r.randf() * 48.0)))
	_grass = MultiMeshInstance3D.new()
	_grass.multimesh = mm
	_grass.material_override = _mat("grass")
	_grass.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
	_grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grass)


func _make_props() -> void:
	for ty in _mms:
		_mms[ty].queue_free()
	_mms.clear()
	for ty: String in _types:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ModelLib.mesh(ty)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/prop.gdshader")
		m.set_shader_parameter("sway", 1.0 if ty in SWAY else 0.0)
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
		if ty in ["flower", "reeds"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_mms[ty] = mi


func _refill(c: Vector2i) -> void:
	_centre = c
	var bufs := {}
	for ty in _types:
		bufs[ty] = PackedFloat32Array()
	for dz in range(-2, 2):
		for dx in range(-2, 3):
			var d = _chunks.get(c + Vector2i(dx, dz))
			if d:
				for ty in d:
					bufs[ty].append_array(d[ty])
	for ty in _types:
		var mm: MultiMesh = _mms[ty].multimesh
		var cnt: int = bufs[ty].size() / 12
		_mms[ty].visible = cnt > 0
		if cnt == 0:
			continue
		# Grow in steps so crossing a chunk border rarely reallocates.
		if mm.instance_count < cnt:
			mm.instance_count = (cnt / 32 + 1) * 32
		bufs[ty].resize(mm.instance_count * 12)
		mm.buffer = bufs[ty]
		mm.visible_instance_count = cnt


func _make_light() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 52.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.4
	sun.shadow_opacity = 0.72
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 27.0
	env.fog_depth_end = 58.0
	env.fog_density = 1.0
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func set_detail(q: int) -> void:
	shadows = q >= 2
	sun.shadow_enabled = shadows
	_grass.multimesh.visible_instance_count = [700, 1500, 2600, 2600][q]


# ---------------------------------------------------------------- queries
func height(x: float, z: float) -> float:
	var u := clampf((x + half) / cell, 0.0, n - 1.001)
	var v := clampf((z + half) / cell, 0.0, n - 1.001)
	var i := int(u)
	var j := int(v)
	var fx := u - i
	var fz := v - j
	var k := j * n + i
	return lerpf(lerpf(heights[k], heights[k + 1], fx), lerpf(heights[k + n], heights[k + n + 1], fx), fz)


func ground(x: float, z: float) -> float:
	return maxf(height(x, z), -0.5)


func region_at(p: Vector3) -> int:
	if wid == 0 and p.x < -260 and p.z < -260:
		return 5
	return regions[clampi(int(round((p.z + half) / cell)), 0, n - 1) * n + clampi(int(round((p.x + half) / cell)), 0, n - 1)]


## How far from the safe place at the middle of each world.
func from_hub(p: Vector3) -> float:
	return Vector2(p.x - hub.x, p.z - hub.z).length()


func walkable(x: float, z: float) -> bool:
	return height(x, z) > -0.85


## Moves a circle, sliding along water, trees and rocks.
func slide(from: Vector3, to: Vector3, r: float) -> Vector3:
	var p := to
	var cellv: PackedVector3Array = _solids.get(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0)), PackedVector3Array())
	for s in cellv:
		var dx := p.x - s.x
		var dz := p.z - s.y
		var m := s.z + r
		var d2 := dx * dx + dz * dz
		if d2 < m * m and d2 > 0.0001:
			var d := sqrt(d2)
			p.x = s.x + dx / d * m
			p.z = s.y + dz / d * m
	if not walkable(p.x, p.z):
		if walkable(p.x, from.z):
			p.z = from.z
		elif walkable(from.x, p.z):
			p.x = from.x
		else:
			p.x = from.x
			p.z = from.z
	p.y = ground(p.x, p.z)
	return p


func blocked(x: float, z: float) -> bool:
	if height(x, z) < 0.1:
		return true
	for s in _solids.get(Vector2i(floori(x / 4.0), floori(z / 4.0)), PackedVector3Array()):
		if Vector2(x - s.x, z - s.y).length() < s.z + 0.6:
			return true
	return false


func poi(kind: String, key := "") -> Dictionary:
	for q: Dictionary in pois:
		if q.kind == kind and (key == "" or q.get("spell", q.get("boss", "")) == key):
			return q
	return {}


# ---------------------------------------------------------------- per frame
func update(focus: Vector3, dt: float) -> void:
	var c := Vector2i(floori(focus.x / CHUNK + 0.5), floori(focus.z / CHUNK + 0.25))
	if c != _centre:
		_refill(c)
	_ground.position = Vector3(snappedf(focus.x, cell), 0, snappedf(focus.z, cell) - 14.0)
	_water.position = Vector3(focus.x, -0.03, focus.z - 14.0)
	_wind += dt
	RenderingServer.global_shader_parameter_set("wind_time", _wind)
	RenderingServer.global_shader_parameter_set("player_pos", focus)
	time = fmod(time + dt / 540.0, 1.0)
	_light(focus, dt)


func _light(focus: Vector3, dt: float) -> void:
	var day := clampf(sin((time - 0.22) * TAU / 1.12) * 2.2 + 0.4, 0.0, 1.0)
	night = 1.0 - day
	var reg := region_at(focus)
	var dusk := clampf(1.0 - absf(day - 0.5) * 2.0, 0.0, 1.0)
	var sc: Color = [Color("fff1cf"), Color("e9ecc0"), Color("eaf4ff"), Color("ffe6b0"), Color("d8bfff"), Color("c9a0ff"),
		Color("fff0c0"), Color("d3c4ff"), Color("ffe3ee"), Color("ffc59a"), Color("ffcf94"), Color("d9b4ff"), Color("fff6e6"), Color("b9c8ff"), Color("ffe2a8")][reg]
	var fc: Color = [Color("a9dbe0"), Color("93ab86"), Color("cfe8f5"), Color("f3d29a"), Color("5b4480"), Color("2a1c4a"),
		Color("cfe3f5"), Color("6d6596"), Color("e3d3ec"), Color("6e3a2c"), Color("7a4a30"), Color("3a2036"), Color("e4e0d4"), Color("26305c"), Color("17131f")][reg]
	var ac: Color = [Color("9fc3e0"), Color("8fae9a"), Color("a9c6ea"), Color("d0b39a"), Color("8d7bc4"), Color("6a5aa8"),
		Color("b5cbe8"), Color("8f86c8"), Color("c3b5dc"), Color("a5705e"), Color("a87e62"), Color("80609c"), Color("b8bccb"), Color("7d8cd0"), Color("8b7a9c")][reg]
	var lit: float = [1.0, .86, 1.0, 1.08, .74, .7, 1.06, .78, 1.0, .86, .92, .78, .98, .74, .8][reg]
	sc = sc.lerp(Color("ff9d5c"), dusk * 0.6).lerp(Color("7f9fe8"), night * 0.85)
	fc = fc.lerp(Color("f0a070"), dusk * 0.4).lerp(Color("16233f"), night * 0.85)
	ac = ac.lerp(Color("4a5f9a"), night * 0.7)
	if storm > 0.0:
		sc = sc.lerp(Color("ff7f8f"), storm * 0.35)
		fc = fc.lerp(Color("2b1530"), storm * 0.6)
	var k := clampf(dt * 0.8, 0.0, 1.0) if env.background_color.a > 0.0 and _wind > 0.5 else 1.0
	_fog = _fog.lerp(fc, k)
	_amb = _amb.lerp(ac, k)
	env.background_color = _fog
	env.fog_light_color = _fog
	env.ambient_light_color = _amb
	env.ambient_light_energy = lerpf(0.46, 0.42, night)
	sun.light_color = sun.light_color.lerp(sc, k)
	sun.light_energy = lerpf(sun.light_energy, lerpf(0.78, 0.42, night) * lit, k)
	sun.rotation_degrees = Vector3(-52, -38 + (time - 0.5) * 40.0, 0)
	var lm := sun.light_color * lerpf(1.0, 0.5, night)
	_water_mat.set_shader_parameter("light_mul", Vector3(lm.r, lm.g, lm.b))
