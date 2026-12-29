class_name Rig
extends Node3D
## A model made of limb groups, animated in code. One shared shader, one material per actor.
## Poses move the inner `pose` node, so whoever owns the rig is free to place, turn and scale it.

static var shader: Shader

var pose := Node3D.new()
var parts := {}
var rest := {}
var mat: ShaderMaterial
var phase := 0.0
var attack := 0.0      # 1 -> 0 swing
var windup := 0.0      # 0..1 how far into a wind-up
var cast := 0.0
var born := 1.0        # 0..1, pops up to full size when something appears
var _swell := 0.0      # squash before a blow, stretch after it
var _flash := 0.0
var _fade := 0.0
var _last_flash := -1.0


## Limbs that hang from another limb instead of the body.
const PARENT := {"fore_l": "arm_l", "fore_r": "arm_r", "shin_l": "leg_l", "shin_r": "leg_r", "hat": "head", "cape2": "cape"}


static func make(model: String, shadows := true) -> Rig:
	var r := Rig.new()
	r.build(model, shadows)
	return r


## Fills this rig with a model, replacing whatever it wore before.
func build(model: String, shadows := true) -> void:
	if shader == null:
		shader = load("res://shaders/actor.gdshader")
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = shader
		add_child(pose)
		phase = randf() * TAU
	for c in pose.get_children():
		c.free()
	parts.clear()
	rest.clear()
	var groups := ModelLib.groups(model)
	for g in groups:
		var m := MeshInstance3D.new()
		m.mesh = g.mesh
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parts[g.name] = m
		rest[g.name] = g.pivot
	for id in parts:
		var up: String = PARENT.get(id, "")
		if parts.has(up):
			parts[up].add_child(parts[id])
			parts[id].position = rest[id] - rest[up]
		else:
			pose.add_child(parts[id])
			parts[id].position = rest[id]


func hit_flash(color := Color.WHITE, amount := 1.0) -> void:
	_flash = amount
	mat.set_shader_parameter("flash_color", color)


func set_tint(c: Color) -> void:
	mat.set_shader_parameter("tint", c)


func set_fade(f: float) -> void:
	if absf(f - _fade) > 0.02:
		_fade = f
		mat.set_shader_parameter("fade", f)


func animate(kind: String, dt: float, spd: float) -> void:
	_flash = maxf(_flash - dt * 7.0, 0.0)
	if _flash != _last_flash:
		mat.set_shader_parameter("flash", _flash)
		_last_flash = _flash
	attack = maxf(attack - dt * 3.6, 0.0)
	cast = maxf(cast - dt * 3.0, 0.0)
	phase += dt * (2.2 + spd * 1.35)
	var mv := clampf(spd / 3.0, 0.0, 1.0)
	var s := sin(phase)
	var swing := sin((1.0 - attack) * PI) if attack > 0.0 else 0.0
	pose.scale = Vector3.ONE
	match kind:
		"biped", "float":
			var hover := 0.0
			if kind == "float":
				hover = 0.18 + sin(phase * 0.9) * 0.12
			pose.position.y = hover + absf(s) * 0.09 * mv
			pose.rotation.x = mv * 0.12 + swing * 0.25 - windup * 0.22
			for sd in [["leg_l", 1.0], ["leg_r", -1.0]]:
				if parts.has(sd[0]):
					parts[sd[0]].rotation.x = s * sd[1] * 0.85 * mv
			for sd in [["arm_l", -1.0], ["arm_r", 1.0]]:
				if parts.has(sd[0]):
					parts[sd[0]].rotation.x = s * sd[1] * 0.5 * mv - windup * 2.4 - swing * 1.5 - (cast * 2.0 if sd[0] == "arm_r" else cast * 0.7) + (0.08 * sin(phase * 0.5) if mv < 0.1 else 0.0)
					parts[sd[0]].rotation.z = sd[1] * (0.08 + cast * 0.25)
			if parts.has("head"):
				parts["head"].rotation.x = -pose.rotation.x * 0.6 + sin(phase * 0.5) * 0.03
				parts["head"].rotation.z = s * 0.04 * mv
			if parts.has("tail"):
				parts["tail"].rotation.y += dt * 9.0
				parts["tail"].rotation.x = -mv * 0.4
			if parts.has("cape"):
				parts["cape"].rotation.x = mv * 0.75 + sin(phase * 1.3) * 0.08
		"quad", "worm":
			pose.position.y = absf(s) * 0.12 * mv
			pose.rotation.x = s * 0.06 * mv - windup * 0.16 + swing * 0.2
			for sd in [["leg_l", 1.0], ["leg_r", -1.0], ["leg_bl", -1.0], ["leg_br", 1.0]]:
				if parts.has(sd[0]):
					parts[sd[0]].rotation.x = sin(phase * 1.2) * sd[1] * 0.9 * mv
			if parts.has("head"):
				parts["head"].rotation.x = windup * -0.5 + swing * 0.7 + sin(phase * 0.5) * 0.06
			for sd in ["arm_l", "arm_r"]:
				if parts.has(sd):
					parts[sd].rotation.x = -windup * 1.3 + swing * 1.5 + sin(phase * 0.6) * 0.06
			if parts.has("jaw"):
				parts["jaw"].rotation.x = 0.12 + windup * 0.55 + swing * 0.3 + sin(phase * 0.7) * 0.06
			if parts.has("tail"):
				parts["tail"].rotation.y = sin(phase * 1.4) * 0.35
		"hop":
			var sq := sin(phase * 1.2) * 0.05 - windup * 0.28 + swing * 0.2
			pose.scale = Vector3(1.0 - sq * 0.7, 1.0 + sq, 1.0 - sq * 0.7)
			if parts.has("head"):
				parts["head"].rotation.z = sin(phase * 0.8) * 0.08
				parts["head"].rotation.x = -windup * 0.5 + swing * 0.8
		"fly":
			pose.position.y = 0.4 + sin(phase * 0.8) * 0.3
			var f := sin(phase * 2.6)
			parts["arm_l"].rotation.z = -f * 0.8
			parts["arm_r"].rotation.z = f * 0.8
			pose.rotation.x = mv * 0.25 - windup * 0.4 + swing * 0.3
			if parts.has("tail"):
				parts["tail"].rotation.x = sin(phase * 1.3) * 0.2 + mv * 0.15
			if parts.has("head"):
				parts["head"].rotation.x = -windup * 0.4 + swing * 0.7
			if parts.has("jaw"):
				parts["jaw"].rotation.x = 0.1 + windup * 0.5
	# Everything breathes, crouches into a wind-up and stretches out of it.
	_swell = lerpf(_swell, swing * 0.13 - windup * 0.09, minf(dt * 18.0, 1.0))
	var tall := 1.0 + _swell + sin(phase * 0.55) * 0.014
	if kind != "none":
		pose.scale *= Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall))
	if born < 1.0:
		born = minf(born + dt * 3.2, 1.0)
		pose.scale *= maxf(born * (1.0 + sin(born * PI) * 0.45), 0.02)
	if parts.has("ring"):
		parts["ring"].rotation.y += dt * (1.6 + windup * 9.0)
	if parts.has("ring2"):
		parts["ring2"].rotation.x += dt * 0.9
		parts["ring2"].rotation.y += dt * 0.5
