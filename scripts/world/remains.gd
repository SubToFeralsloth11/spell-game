class_name Remains
extends Node3D
## What is left when something falls: small monsters tumble away, big ones come apart. All of it fades.

const MOST := 70               # pieces lying about at once

var bits: Array = []           # {n, v, w, t, life, mat, floor, keep}


## Knocks a whole body over backwards.
func tumble(rig: Rig, dir: Vector3, force := 6.0) -> void:
	if bits.size() >= MOST:
		rig.queue_free()
		return
	_take(rig, rig.mat, G.flat(dir).normalized() * force + Vector3(0, force * 0.9, 0), 0.75, rig)


## Every limb goes its own way.
func shatter(rig: Rig, from: Vector3, force := 7.0, life := 1.5, free := true) -> void:
	for id in rig.parts:
		throw(rig, id, from, force, life)
	if free:
		rig.queue_free()


## Tears one limb off, with whatever hangs from it.
func throw(rig: Rig, id: String, from: Vector3, force := 7.0, life := 1.5) -> void:
	var m = rig.parts.get(id)
	if not is_instance_valid(m) or m.get_parent() == self:
		return
	var out: Vector3 = m.global_position - from
	out.y = maxf(out.y, 0.0) * 0.4
	var v := out.normalized() * force * randf_range(0.6, 1.1) + Vector3(randf_range(-1, 1), force * randf_range(0.5, 1.1), randf_range(-1, 1))
	if bits.size() < MOST:
		_take(m, rig.mat, v, life, m)


func _take(n: Node3D, mat: ShaderMaterial, v: Vector3, life: float, keep: Node3D) -> void:
	mat.set_shader_parameter("flash", 0.0)
	n.reparent(self)
	bits.append({"n": keep, "v": v, "w": Vector3(randf_range(-7, 7), randf_range(-4, 4), randf_range(-7, 7)), "t": 0.0, "life": life * randf_range(0.85, 1.15), "mat": mat})


func update(dt: float) -> void:
	for i in range(bits.size() - 1, -1, -1):
		var b: Dictionary = bits[i]
		var n: Node3D = b.n
		b.t += dt
		b.v.y -= 22.0 * dt
		n.position += b.v * dt
		n.rotation += b.w * dt
		var gy := G.world.ground(n.position.x, n.position.z) + 0.15
		if n.position.y < gy and b.v.y < 0.0:
			n.position.y = gy
			b.v = Vector3(b.v.x * 0.5, -b.v.y * 0.35, b.v.z * 0.5)
			b.w *= 0.45
		if b.t > b.life * 0.55:
			b.mat.set_shader_parameter("fade", clampf((b.t / b.life - 0.55) / 0.45, 0.0, 1.0))
		if b.t >= b.life:
			n.queue_free()
			bits.remove_at(i)


func clear() -> void:
	for b in bits:
		b.n.queue_free()
	bits.clear()
